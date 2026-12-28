use Olist_Analytics

-- 1. Customer data quality: order level IDs and unique customers.
select
    count(*) as TotalRows,
    count(distinct customer_id) as UniqueCustomerIDs,
    count(distinct customer_unique_id) as UniqueCustomers
from dbo.customers

-- 2. Delivery performance and average review score by customer state.
-- Include delivered orders with valid delivery dates.
-- Average reviews per order before joining to avoid duplicate orders.
with DeliveryData as (
    select
        o.order_id,
        o.customer_id,
        datediff(day, o.order_estimated_delivery_date,
            o.order_delivered_customer_date) as DaysLate
    from dbo.orders as o
    where o.order_status = 'delivered'
        and o.order_delivered_customer_date is not null
        and o.order_estimated_delivery_date is not null
),
ReviewsAvg as (
    select
        order_id,
        avg(1.0 * review_score) as AvgReviewScore
    from dbo.order_reviews
    group by order_id
)
select
    c.customer_state,
    count(*) as TotalOrders,
    sum(case when d.DaysLate > 0 then 1 else 0 end) as LateOrders,
    100.0 * sum(case when d.DaysLate > 0 then 1 else 0 end)
        / count(*) as LateRate,
    avg(rev.AvgReviewScore) as AvgReviewScore
from DeliveryData as d
inner join dbo.customers as c
    on d.customer_id = c.customer_id
left join ReviewsAvg as rev
    on d.order_id = rev.order_id
group by c.customer_state
order by TotalOrders desc, c.customer_state

-- 3. Compare review scores for on time and late orders within each state.
-- A left join retains delivered orders without reviews in TotalOrders.
with DeliveryData as (
    select
        o.order_id,
        o.customer_id,
        case
            when datediff(day, o.order_estimated_delivery_date,
                o.order_delivered_customer_date) > 0 then 'Late'
            else 'On Time'
        end as DeliveryStatus
    from dbo.orders as o
    where o.order_status = 'delivered'
        and o.order_delivered_customer_date is not null
        and o.order_estimated_delivery_date is not null
),
ReviewsAvg as (
    select
        order_id,
        avg(1.0 * review_score) as AvgReviewScore
    from dbo.order_reviews
    group by order_id
)
select
    c.customer_state,
    d.DeliveryStatus,
    count(*) as TotalOrders,
    count(rev.AvgReviewScore) as ReviewedOrders,
    avg(rev.AvgReviewScore) as AvgReviewScore
from DeliveryData as d
inner join dbo.customers as c
    on d.customer_id = c.customer_id
left join ReviewsAvg as rev
    on d.order_id = rev.order_id
group by c.customer_state, d.DeliveryStatus
order by c.customer_state, d.DeliveryStatus

-- 4. Delivery performance in the 10 highest volume cities in Rio de Janeiro (RJ).
-- Average delay is calculated only for late orders.
-- Review scores are calculated only for orders with non-null review averages.
with DeliveryData as (
    select
        o.order_id,
        o.customer_id,
        datediff(day, o.order_estimated_delivery_date,
            o.order_delivered_customer_date) as DaysLate
    from dbo.orders as o
    where o.order_status = 'delivered'
        and o.order_delivered_customer_date is not null
        and o.order_estimated_delivery_date is not null
),
ReviewsAvg as (
    select
        order_id,
        avg(1.0 * review_score) as AvgReviewScore
    from dbo.order_reviews
    group by order_id
)
select top 10
    c.customer_city,
    count(*) as TotalOrders,
    sum(case when d.DaysLate > 0 then 1 else 0 end) as LateOrders,
    sum(case when d.DaysLate <= 0 then 1 else 0 end) as OnTimeOrders,
    100.0 * sum(case when d.DaysLate > 0 then 1 else 0 end)
        / count(*) as LateRate,
    avg(case when d.DaysLate > 0 then 1.0 * d.DaysLate end) as AvgDaysLate,
    count(rev.AvgReviewScore) as ReviewedOrders,
    avg(rev.AvgReviewScore) as AvgReviewScore
from DeliveryData as d
inner join dbo.customers as c
    on d.customer_id = c.customer_id
left join ReviewsAvg as rev
    on d.order_id = rev.order_id
where c.customer_state = 'RJ'
group by c.customer_city
order by TotalOrders desc, c.customer_city
