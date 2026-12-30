# Logistics operations analysis

**Rudra Agrawal · MySQL 8 · Excel**  
5,000 synthetic orders across Bangalore, Delhi and Mumbai from 1 September to 30 October 2026.

Which operational issue should a delivery team investigate first? Driver availability is a strong starting point. It accounts for **191 of 619 cancellations**, while cancellation rates across the three cities differ by just **0.24 percentage points**.

![Cancellation counts by reason and average delivery times by city and period](operations.png)

## What the orders show

| Orders completed | Orders cancelled | Mean delivery time | Drivers | Customers |
|---:|---:|---:|---:|---:|
| 4,381 (87.62%) | 619 (12.38%) | 43.94 min | 150 | 1,705 |

- **Where to investigate cancellations.** Delhi had the highest cancellation rate (12.54%). Bangalore had the largest number of cancellations (239) because it handled more orders. Compare [city volumes](results/cities.csv) with [cancellation reasons](results/cancellations.csv) before prioritising a city.
- **When deliveries slow down.** Completed deliveries averaged [50.16 minutes during peak hours and 37.70 off peak](results/peak_hours.csv). In Bangalore, average trip distance was almost identical across periods (6.46 vs 6.47 km), yet peak deliveries took 12.56 minutes longer. Check [city and period averages](results/city_period.csv) and compare similar routes and vehicle types before adjusting delivery estimates.
- **Which vehicles generate more margin.** Two-wheelers had the highest [contribution margin percentage](results/margin.csv) in each city, ranging from 34.38% to 34.58%. Test allocating more small parcels to two-wheelers where capacity permits.

## Proposed pilot

Test advance driver scheduling in selected zones against comparable zones with unchanged scheduling. Track driver-unavailable cancellations per 100 orders, average delivery time and contribution margin per completed order. The data describes historical patterns. It cannot establish the impact of this pilot.

## Reproduce the analysis

1. In MySQL Workbench, connect to a MySQL 8 server with permission to create a database. Use a fresh environment where `logistics_analysis.orders` does not already exist.
2. Run [01_setup.sql](sql/01_setup.sql) once. It creates the table and inserts all 5,000 orders. Confirm the final count is 5,000. No CSV import is needed.
3. Run [02_analysis.sql](sql/02_analysis.sql) whenever you want to refresh the eight result sets. The queries use conditional aggregation, common table expressions, `DENSE_RANK()` and `LAG()`.
4. Compare the output with the [saved CSV results](results/). These previews were generated using SQLite with an ISO week function equivalent to MySQL's `YEARWEEK(date, 3)`. Rounding may differ slightly.

## Data and definitions

The [source workbook](data/source.xlsx) contains the orders, a 17-field dictionary and optional Excel exercises. For the exercise formulas, first convert Orders!A1:Q5001 to an Excel table named `tblOrders`. The [CSV](data/orders.csv) contains the same order records. Blank fields represent missing or inapplicable values. All records are simulated.

- [Completion and cancellation rates](results/overview.csv) use all orders. Delivery averages and [driver rankings](results/drivers.csv) use completed orders only. Drivers with the same completed volume share a rank.
- Contribution margin deducts driver payouts and fuel costs from order amounts on completed orders. It excludes other operating costs. The margin percentage divides aggregate margin by aggregate order amounts.
- [Weekly volume](results/weeks.csv) covers all orders. The first and last weeks are partial. Exclude comparisons involving either week when assessing growth.
