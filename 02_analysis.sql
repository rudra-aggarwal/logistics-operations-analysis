USE logistics_analysis;

/* QUERY 1: Overall business KPIs */
SELECT
    COUNT(*) AS total_orders,
    SUM(CASE WHEN order_status = 'Completed' THEN 1 ELSE 0 END) AS completed_orders,
    SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled_orders,
    ROUND(
        100.0 * SUM(CASE WHEN order_status = 'Completed' THEN 1 ELSE 0 END) / COUNT(*), 2
    ) AS completion_rate_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(*), 2
    ) AS cancellation_rate_pct,
    ROUND(AVG(CASE WHEN order_status = 'Completed' THEN delivery_minutes END), 2) AS avg_delivery_minutes
FROM orders;

/* QUERY 2: City performance — identify highest cancellation rate */
SELECT
    city,
    COUNT(*) AS total_orders,
    SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled_orders,
    ROUND(
        100.0 * SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(*), 2
    ) AS cancellation_rate_pct
FROM orders
GROUP BY city
ORDER BY cancellation_rate_pct DESC;

/* QUERY 3: Cancellation reasons — share of all cancellations */
SELECT
    cancellation_reason,
    COUNT(*) AS cancelled_orders,
    ROUND(
        100.0 * COUNT(*) /
        (SELECT COUNT(*) FROM orders WHERE order_status = 'Cancelled'), 2
    ) AS share_of_cancellations_pct
FROM orders
WHERE order_status = 'Cancelled'
GROUP BY cancellation_reason
ORDER BY cancelled_orders DESC;

/* QUERY 4: Peak vs non-peak delivery duration — calculate the difference */
WITH period_averages AS (
    SELECT
        time_period,
        COUNT(*) AS completed_orders,
        AVG(delivery_minutes) AS avg_delivery_minutes
    FROM orders
    WHERE order_status = 'Completed'
    GROUP BY time_period
)
SELECT
    MAX(CASE WHEN time_period = 'Peak' THEN completed_orders END) AS peak_completed_orders,
    MAX(CASE WHEN time_period = 'Non-Peak' THEN completed_orders END) AS non_peak_completed_orders,
    ROUND(MAX(CASE WHEN time_period = 'Peak' THEN avg_delivery_minutes END), 2) AS peak_avg_minutes,
    ROUND(MAX(CASE WHEN time_period = 'Non-Peak' THEN avg_delivery_minutes END), 2) AS non_peak_avg_minutes,
    ROUND(
        MAX(CASE WHEN time_period = 'Peak' THEN avg_delivery_minutes END) -
        MAX(CASE WHEN time_period = 'Non-Peak' THEN avg_delivery_minutes END), 2
    ) AS peak_delay_minutes
FROM period_averages;

/* QUERY 5: Rank drivers by completed orders
   DENSE_RANK gives equal ranks to ties without skipping the next rank. */
WITH driver_performance AS (
    SELECT
        driver_id,
        COUNT(*) AS completed_orders,
        ROUND(AVG(customer_rating), 2) AS avg_rating,
        ROUND(AVG(delivery_minutes), 2) AS avg_delivery_minutes
    FROM orders
    WHERE order_status = 'Completed'
    GROUP BY driver_id
)
SELECT
    driver_id,
    completed_orders,
    avg_rating,
    avg_delivery_minutes,
    DENSE_RANK() OVER (ORDER BY completed_orders DESC) AS driver_rank
FROM driver_performance
ORDER BY driver_rank, driver_id;

/* QUERY 6: Weekly order growth — LAG compares each week with the previous week */
WITH weekly_orders AS (
    SELECT
        YEARWEEK(order_date, 3) AS year_week,
        MIN(order_date) AS week_start_date,
        COUNT(*) AS total_orders
    FROM orders
    GROUP BY YEARWEEK(order_date, 3)
),
weekly_comparison AS (
    SELECT
        year_week,
        week_start_date,
        total_orders,
        LAG(total_orders) OVER (ORDER BY year_week) AS previous_week_orders
    FROM weekly_orders
)
SELECT
    year_week,
    week_start_date,
    total_orders,
    previous_week_orders,
    total_orders - previous_week_orders AS order_change,
    ROUND(
        100.0 * (total_orders - previous_week_orders) / NULLIF(previous_week_orders, 0), 2
    ) AS week_over_week_growth_pct
FROM weekly_comparison
ORDER BY year_week;

/* QUERY 7: Contribution margin by city and vehicle
   Simplified margin = order amount - driver payout - fuel cost.
   This query uses completed orders only. */
SELECT
    city,
    vehicle_type,
    COUNT(*) AS completed_orders,
    ROUND(SUM(order_amount), 2) AS total_revenue,
    ROUND(SUM(driver_payout), 2) AS total_driver_payout,
    ROUND(SUM(fuel_cost), 2) AS total_fuel_cost,
    ROUND(SUM(order_amount - driver_payout - fuel_cost), 2) AS contribution_margin,
    ROUND(
        100.0 * SUM(order_amount - driver_payout - fuel_cost) /
        NULLIF(SUM(order_amount), 0), 2
    ) AS contribution_margin_pct
FROM orders
WHERE order_status = 'Completed'
GROUP BY city, vehicle_type
ORDER BY contribution_margin DESC;

/* QUERY 8: City-wise peak performance */
SELECT
    city,
    time_period,
    COUNT(*) AS completed_orders,
    ROUND(AVG(delivery_minutes), 2) AS avg_delivery_minutes,
    ROUND(AVG(distance_km), 2) AS avg_distance_km,
    ROUND(AVG(customer_rating), 2) AS avg_customer_rating
FROM orders
WHERE order_status = 'Completed'
GROUP BY city, time_period
ORDER BY city, time_period;
