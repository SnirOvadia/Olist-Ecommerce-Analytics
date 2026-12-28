use Olist_Analytics

-- Olist E-Commerce Analytics | Sales Analysis
-- Business question: How did sales change over time, and were the changes
-- driven mainly by order volume or average order value (AOV)?
--
-- Sales (product GMV) = sum of item prices for delivered orders.
-- Shipping charges are excluded. Sales are in Brazilian reais (BRL).
-- TotalOrders counts distinct delivered orders with at least one item.
-- AOV = product GMV / TotalOrders.
-- These measures do not represent Olist's net revenue or profit.

-- 1. Overall sales KPIs across the available data period
select
    count(distinct o.order_id) as TotalOrders,
    sum(oi.price) as TotalSales,
    sum(oi.price) / count(distinct o.order_id) as AOV
from dbo.orders as o
inner join dbo.order_items as oi
    on o.order_id = oi.order_id
where o.order_status = 'delivered'

-- 2. Monthly sales trends by order purchase date
-- Retain all available months, including the sparse 2016 data.
-- Focus trend interpretation on 2017-2018; do not treat 2016 as
-- a complete or representative year.
-- Compare January-August 2017 with January-August 2018 rather
-- than comparing a full year with an incomplete year.
select
    year(o.order_purchase_timestamp) as [Year],
    month(o.order_purchase_timestamp) as [Month],
    count(distinct o.order_id) as TotalOrders,
    sum(oi.price) as TotalSales,
    sum(oi.price) / count(distinct o.order_id) as AOV
from dbo.orders as o
inner join dbo.order_items as oi
    on o.order_id = oi.order_id
where o.order_status = 'delivered'
group by
    year(o.order_purchase_timestamp),
    month(o.order_purchase_timestamp)
order by [Year], [Month]
