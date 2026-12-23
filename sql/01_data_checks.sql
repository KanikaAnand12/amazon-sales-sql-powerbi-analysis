-- 1. Row count of the raw table
SELECT COUNT(*) AS total_rows FROM raw_amazon_sales;

-- 2. Data quality summary: rows, unique orders and missing values
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_orders,
    COUNT(*) FILTER (WHERE amount IS NULL OR TRIM(amount) = '') AS missing_amount_rows,
    COUNT(*) FILTER (WHERE courier_status IS NULL OR TRIM(courier_status) = '') AS missing_courier_rows,
    COUNT(*) FILTER (WHERE ship_state IS NULL OR TRIM(ship_state) = '') AS missing_state_rows
FROM raw_amazon_sales;

-- 3. Order status distribution and missing amounts by status
SELECT
    status,
    COUNT(*) AS row_count,
    COUNT(*) FILTER (WHERE amount IS NULL OR TRIM(amount) = '') AS missing_amount_count
FROM raw_amazon_sales
GROUP BY status
ORDER BY row_count DESC;

-- 4. Missing dates in the raw table
SELECT COUNT(*) FILTER (WHERE order_date IS NULL OR TRIM(order_date) = '') AS missing_dates
FROM raw_amazon_sales;

-- 5. Date range (run on the CLEAN table, where order_date is a real date)
SELECT MIN(order_date) AS first_order, MAX(order_date) AS last_order
FROM clean_amazon_sales;

-- 6. Rows per order ID, to see whether order IDs repeat
SELECT order_id, COUNT(*) AS rows_per_order
FROM raw_amazon_sales
GROUP BY order_id
HAVING COUNT(*) > 1
ORDER BY rows_per_order DESC
LIMIT 20;