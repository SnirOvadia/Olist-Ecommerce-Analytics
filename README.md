# Olist E-Commerce Analytics

**SQL Server · Power BI · Power Query · DAX**

An end-to-end data analytics portfolio project exploring sales performance, delivery reliability and customer experience in a Brazilian e-commerce marketplace. The project uses anonymized historical data to identify business trends and prioritize operational improvements.

## Business questions

1. How did sales change over time, and was growth mainly driven by order volume or average order value (AOV)?
2. How are delivery delays associated with customer review scores?
3. Which customer states and cities should be prioritized for delivery improvements, considering both the number of late orders and the late-delivery rate?

## Key findings

| Metric | Result |
| --- | ---: |
| Total product sales | R$ 13.22M |
| Delivered orders | 96,478 |
| Average order value | R$ 137.04 |
| On-time delivery rate | 93.23% |
| Average review score | 4.16 / 5 |

*Figures above cover the full available dataset. Delivery metrics use orders with valid delivery dates; average review score uses reviewed orders within that population.*

- **Growth was volume-driven.** Between January–August 2017 and the same months of 2018, product sales increased by 141.1%, order volume by 139.9%, and AOV by only 0.5%.
- **Late deliveries were associated with lower ratings.** On-time orders averaged 4.29/5, compared with 2.27/5 for late orders. Ratings generally declined as delays increased, with an exception in the small 31+ day group.
- **Location matters.** São Paulo recorded the largest number of late orders (1,820), while Rio de Janeiro state recorded 1,495 late orders and a substantially higher late rate (12.11% vs. 4.49%). Within Rio de Janeiro state, the city of Rio accounted for 706 late orders.

**Recommendation:** Start by investigating delivery performance in Rio de Janeiro, where both the number and relative frequency of delays warrant attention. Also monitor São Paulo for its higher absolute volume of late orders. Examine carrier, seller and fulfillment factors before deciding where to invest in improvements.

## Power BI report

### Sales performance

Interactive date filtering, monthly sales and order trends, AOV, and year-over-year comparisons with equivalent periods. The default view covers January 2017 through August 2018.

![Sales performance report](screenshots/sales-performance.png)

### Delivery and customer experience

On-time delivery, late-order volume, average reviews by delay duration, and state-level comparisons. The page covers all order dates and can be filtered by customer state.

![Delivery and customer experience report](screenshots/delivery-customer-experience.png)

## Analytical approach

- **SQL Server / SSMS:** Checked table grain, duplicate identifiers and missing values; used CTEs, joins, conditional aggregation and date calculations to analyze sales, deliveries, reviews and geography.
- **Power Query:** Aggregated order items and review scores to one row per order, merged the results into the orders table, and derived purchase dates and delay groups.
- **Data modeling and DAX:** Created relationships with customer and calendar tables, and implemented 14 measures, including sales, AOV, delivery KPIs, review scores, regional ranking and YoY changes.
- **Validation:** Retained orders without reviews in delivery denominators, excluded missing delivery dates from delivery calculations, and reconciled report definitions with the SQL analysis.

## Project files

| File / folder | Description |
| --- | --- |
| `Olist_SQL/01_data_quality_checks.sql` | Data quality and granularity checks |
| `Olist_SQL/02_delivery_vs_reviews.sql` | Delivery performance and review analysis |
| `Olist_SQL/03_geographic_analysis.sql` | State and city-level comparisons |
| `Olist_SQL/04_sales_analysis.sql` | Sales KPIs and monthly trends |
| `Olist_Analytics_Final/Olist_Analytics_Final.pbix` | Interactive Power BI report |
| `screenshots/` | Report previews |

To explore the report, open the PBIX file in Power BI Desktop. To refresh the data or run the SQL scripts, import the original orders, order items, reviews and customers CSV files into a SQL Server database named `Olist_Analytics`, using the corresponding table names (`dbo.orders`, `dbo.order_items`, `dbo.order_reviews`, `dbo.customers`). Update the report's SQL Server connection to match your environment before refreshing.

## Data source and limitations

Source: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), published by Olist on Kaggle under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). The original dataset contains approximately 100,000 orders from 2016–2018.

Sales represent the value of items in delivered orders, excluding freight; they do not represent Olist's net revenue or profit. Sales comparisons use matching periods because 2016 is sparse and 2018 is incomplete. Review analysis is descriptive and does not establish that delivery delays caused lower ratings. Geographic prioritization is based on delivery performance, not regional sales revenue.
