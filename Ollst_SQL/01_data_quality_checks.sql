-- Olist E-Commerce Analytics
-- 01 | Data Quality Checks
-- Purpose: Check data completeness and table grain before analysis.

use Olist_Analytics

-- 1. Check the order and order-item table grain.
select
    count(*) as TotalRows,
    count(distinct order_id) as UniqueOrders
from dbo.orders

select
    count(*) as TotalRows,
    count(distinct order_id) as UniqueOrders
from dbo.order_items

-- 2. Identify orders without items and summarize them by status.
select
    o.order_status,
    count(*) as OrdersWithoutItems
from dbo.orders as o
left join dbo.order_items as oi
    on o.order_id = oi.order_id
where oi.order_id is null
group by o.order_status
order by OrdersWithoutItems desc

-- 3. Check review identifiers, order coverage and the score range.
select
    count(*) as TotalReviews,
    count(distinct review_id) as UniqueReviews,
    count(distinct order_id) as UniqueOrders,
    min(review_score) as MinScore,
    max(review_score) as MaxScore
from dbo.order_reviews

-- 4. Identify orders associated with more than one review record.
-- Reviews will be aggregated at the order level before analytical joins.
select
    order_id,
    count(*) as ReviewCount
from dbo.order_reviews
group by order_id
having count(*) > 1
order by ReviewCount desc

-- 5. Identify review IDs associated with multiple distinct orders.
select
    review_id,
    count(distinct order_id) as DistinctOrderCount
from dbo.order_reviews
group by review_id
having count(distinct order_id) > 1
order by DistinctOrderCount desc

-- 6. Check missing review fields.
-- Missing comment messages do not prevent numerical score analysis.
select
    count(*) as TotalReviews,
    count(*) - count(order_id) as MissingOrderID,
    count(*) - count(review_score) as MissingScore,
    count(*) - count(review_creation_date) as MissingCreationDate,
    count(*) - count(review_comment_message) as MissingComments
from dbo.order_reviews

-- 7. Check delivery date completeness for delivered orders.
-- Both dates are required to calculate delivery delays.
select
    count(*) as TotalDelivered,
    count(*) - count(order_delivered_customer_date) as MissingDeliveryDate,
    count(*) - count(order_estimated_delivery_date) as MissingEstimatedDate
from dbo.orders
where order_status = 'delivered'

-- 8. Check review coverage among delivered orders with valid delivery dates.
-- Count each order once, regardless of how many reviews it has.
select
    count(*) as ValidDeliveredOrders,
    sum(case when rev.order_id is null then 1 else 0 end) as OrdersWithoutReviews,
    count(rev.order_id) as ReviewedOrders
from dbo.orders as o
left join (
    select order_id
    from dbo.order_reviews
    group by order_id
) as rev
    on o.order_id = rev.order_id
where o.order_status = 'delivered'
    and o.order_delivered_customer_date is not null
    and o.order_estimated_delivery_date is not null
