-- Olist E-Commerce Analytics
-- 02 | Delivery Performance and Customer Reviews
-- Business question: How are delivery delays associated with review scores?
-- Scope: Delivered orders with both delivery dates available.
-- Delay is measured in calendar days; positive values indicate late delivery.

use Olist_Analytics

-- 1. Calculate delivery performance KPIs for all eligible delivered orders.
-- Orders without reviews are included in the delivery KPI denominator.
with DeliveryData as (
    select
        order_id,
        datediff(day, order_estimated_delivery_date,
            order_delivered_customer_date) as DaysLate
    from dbo.orders
    where order_status = 'delivered'
        and order_delivered_customer_date is not null
        and order_estimated_delivery_date is not null
)
select
    count(*) as TotalOrders,
    sum(case when DaysLate <= 0 then 1 else 0 end) as OnTimeOrders,
    sum(case when DaysLate > 0 then 1 else 0 end) as LateOrders,
    round(100.0 * sum(case when DaysLate <= 0 then 1 else 0 end)
        / count(*), 2) as OnTimeDeliveryRate
from DeliveryData

-- 2. Compare average order level review scores by delivery status.
-- Aggregate reviews per order to avoid counting an order multiple times.
with ReviewsAvg as (
    select
        order_id,
        avg(1.0 * review_score) as AvgReviewScore
    from dbo.order_reviews
    group by order_id
),
DeliveryData as (
    select
        o.order_id,
        rev.AvgReviewScore,
        case
            when cast(o.order_delivered_customer_date as date) >
                 cast(o.order_estimated_delivery_date as date)
            then 'Late'
            else 'On Time'
        end as DeliveryStatus
    from dbo.orders as o
    inner join ReviewsAvg as rev
        on o.order_id = rev.order_id
    where o.order_status = 'delivered'
        and o.order_delivered_customer_date is not null
        and o.order_estimated_delivery_date is not null
)
select
    DeliveryStatus,
    count(*) as ReviewedOrders,
    avg(AvgReviewScore) as AvgReviewScore
from DeliveryData
group by DeliveryStatus

-- 3. Summarize the duration of late deliveries (all eligible late orders).
select
    count(*) as LateOrders,
    min(datediff(day, order_estimated_delivery_date,
        order_delivered_customer_date)) as MinDaysLate,
    max(datediff(day, order_estimated_delivery_date,
        order_delivered_customer_date)) as MaxDaysLate,
    avg(1.0 * datediff(day, order_estimated_delivery_date,
        order_delivered_customer_date)) as AvgDaysLate
from dbo.orders
where order_status = 'delivered'
    and order_delivered_customer_date is not null
    and order_estimated_delivery_date is not null
    and cast(order_delivered_customer_date as date) >
        cast(order_estimated_delivery_date as date)

-- 4. Examine the distribution of delays before choosing delay buckets.
with DeliveryData as (
    select
        order_id,
        datediff(day, order_estimated_delivery_date,
            order_delivered_customer_date) as DaysLate
    from dbo.orders
    where order_status = 'delivered'
        and order_delivered_customer_date is not null
        and order_estimated_delivery_date is not null
)
select
    DaysLate,
    count(*) as TotalOrders
from DeliveryData
where DaysLate >= 1
group by DaysLate
order by DaysLate desc

-- 5. Compare review scores and low/high score rates by delay bucket.
-- Low score: order-level average <= 2; high score: average >= 4.
-- The denominator is reviewed orders in each bucket, not all orders.
with ReviewsAvg as (
    select
        order_id,
        avg(1.0 * review_score) as AvgReviewScore
    from dbo.order_reviews
    group by order_id
),
DeliveryData as (
    select
        o.order_id,
        rev.AvgReviewScore,
        datediff(day, o.order_estimated_delivery_date,
            o.order_delivered_customer_date) as DaysLate
    from dbo.orders as o
    inner join ReviewsAvg as rev
        on o.order_id = rev.order_id
    where o.order_status = 'delivered'
        and o.order_delivered_customer_date is not null
        and o.order_estimated_delivery_date is not null
),
DeliveryGroups as (
    select
        order_id,
        AvgReviewScore,
        DaysLate,
        case
            when DaysLate <= 0 then 'On Time'
            when DaysLate between 1 and 3 then 'Late 1-3 days'
            when DaysLate between 4 and 7 then 'Late 4-7 days'
            when DaysLate between 8 and 14 then 'Late 8-14 days'
            when DaysLate between 15 and 30 then 'Late 15-30 days'
            else 'Late 31+ days'
        end as DeliveryGroup
    from DeliveryData
)
select
    DeliveryGroup,
    count(*) as ReviewedOrders,
    avg(AvgReviewScore) as AvgReviewScore,
    sum(case when AvgReviewScore <= 2 then 1 else 0 end) as LowScoreOrders,
    sum(case when AvgReviewScore >= 4 then 1 else 0 end) as HighScoreOrders,
    100.0 * sum(case when AvgReviewScore <= 2 then 1 else 0 end)
        / count(*) as LowScoreRate,
    100.0 * sum(case when AvgReviewScore >= 4 then 1 else 0 end)
        / count(*) as HighScoreRate
from DeliveryGroups
group by DeliveryGroup
order by min(DaysLate)

-- 6. Investigate the higher average score in the 31+ day delay bucket.
-- Compare high and low score orders with a review answer timestamp
-- before the recorded delivery time. Each order is counted only once.
-- This is an exploratory association, not evidence of causation.
with ReviewsAvg as (
    select
        order_id,
        avg(1.0 * review_score) as AvgReviewScore
    from dbo.order_reviews
    group by order_id
),
RelevantOrders as (
    select
        o.order_id,
        case
            when rev.AvgReviewScore >= 4 then 'High Score'
            else 'Low Score'
        end as ReviewGroup,
        case
            when exists (
                select 1
                from dbo.order_reviews as r
                where r.order_id = o.order_id
                    and r.review_answer_timestamp <
                        o.order_delivered_customer_date
            ) then 1
            else 0
        end as HasReviewBeforeDelivery
    from dbo.orders as o
    inner join ReviewsAvg as rev
        on o.order_id = rev.order_id
    where o.order_status = 'delivered'
        and o.order_delivered_customer_date is not null
        and o.order_estimated_delivery_date is not null
        and datediff(day, o.order_estimated_delivery_date,
            o.order_delivered_customer_date) >= 31
        and (rev.AvgReviewScore <= 2 or rev.AvgReviewScore >= 4)
)
select
    ReviewGroup,
    count(*) as TotalOrders,
    sum(HasReviewBeforeDelivery) as OrdersWithReviewBeforeDelivery,
    100.0 * sum(HasReviewBeforeDelivery) / count(*) as ReviewBeforeDeliveryRate
from RelevantOrders
group by ReviewGroup
order by ReviewGroup
