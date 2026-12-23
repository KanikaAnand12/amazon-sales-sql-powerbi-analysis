DROP TABLE IF EXISTS clean_amazon_sales;

CREATE TABLE clean_amazon_sales AS
SELECT
    NULLIF(TRIM(index_col), '')::INT AS row_index,
    TRIM(order_id) AS order_id,
    TO_DATE(TRIM(order_date), 'MM-DD-YY') AS order_date,
    TRIM(status) AS raw_status,
    CASE
        WHEN TRIM(status) IN ('Shipped', 'Shipped - Delivered to Buyer', 'Shipped - Picked Up', 'Shipped - Out for Delivery', 'Shipping') THEN 'Fulfilled / In-Transit'
        WHEN TRIM(status) IN ('Shipped - Rejected by Buyer', 'Shipped - Lost in Transit', 'Shipped - Damaged') THEN 'Failed Delivery'
        WHEN TRIM(status) = 'Cancelled' THEN 'Cancelled'
        WHEN TRIM(status) LIKE 'Shipped - Return%' THEN 'Returned'
        WHEN TRIM(status) LIKE 'Pending%' THEN 'Pending'
        ELSE 'Other'
    END AS order_outcome,
    COALESCE(NULLIF(TRIM(fulfilment), ''), 'Unknown') AS fulfilment,
    COALESCE(NULLIF(TRIM(sales_channel), ''), 'Unknown') AS sales_channel,
    COALESCE(NULLIF(TRIM(ship_service_level), ''), 'Unknown') AS ship_service_level,
    NULLIF(TRIM(style), '') AS style,
    NULLIF(TRIM(sku), '') AS sku,
    COALESCE(NULLIF(TRIM(category), ''), 'Unknown') AS category,
    NULLIF(TRIM(size), '') AS size,
    NULLIF(TRIM(asin), '') AS asin,
    COALESCE(NULLIF(TRIM(courier_status), ''), 'No Courier Status') AS courier_status,
    COALESCE(NULLIF(TRIM(qty), '')::INT, 0) AS qty,
    COALESCE(NULLIF(TRIM(currency), ''), 'INR') AS currency,
    NULLIF(TRIM(amount), '')::NUMERIC(12, 2) AS amount_inr,
    INITCAP(LOWER(NULLIF(TRIM(ship_city), ''))) AS ship_city,
    CASE
        WHEN ship_state IS NULL 
             OR TRIM(ship_state) = '' 
             OR UPPER(TRIM(ship_state)) = 'APO' THEN 'UNKNOWN'
        WHEN UPPER(TRIM(ship_state)) IN ('ORISSA') THEN 'ODISHA'
        WHEN UPPER(TRIM(ship_state)) IN ('PONDICHERRY') THEN 'PUDUCHERRY'
        WHEN UPPER(TRIM(ship_state)) IN ('NEW DELHI') THEN 'DELHI'
        WHEN UPPER(TRIM(ship_state)) IN ('RJ', 'RAJSHTHAN', 'RAJSTHAN') THEN 'RAJASTHAN'
        WHEN UPPER(TRIM(ship_state)) IN ('NL') THEN 'NAGALAND'
        WHEN UPPER(TRIM(ship_state)) IN ('PB', 'PUNJAB/MOHALI/ZIRAKPUR') THEN 'PUNJAB'
        WHEN UPPER(TRIM(ship_state)) IN ('AR') THEN 'ARUNACHAL PRADESH'
        WHEN UPPER(TRIM(ship_state)) IN ('CHATTISGARH') THEN 'CHHATTISGARH'
        WHEN UPPER(TRIM(ship_state)) IN ('DADRA AND NAGAR') THEN 'DADRA AND NAGAR HAVELI AND DAMAN AND DIU'
        ELSE UPPER(TRIM(ship_state))
    END AS ship_state,
    NULLIF(TRIM(ship_postal_code), '') AS ship_postal_code,
    UPPER(COALESCE(NULLIF(TRIM(ship_country), ''), 'UNKNOWN')) AS ship_country,
    NULLIF(TRIM(promotion_ids), '') AS promotion_ids,
    (promotion_ids IS NOT NULL AND TRIM(promotion_ids) <> '') AS has_promotion,
    COALESCE(LOWER(TRIM(b2b)) = 'true', FALSE) AS is_b2b,
    COALESCE(NULLIF(TRIM(fulfilled_by), ''), 'Amazon / Unspecified') AS fulfilled_by
FROM raw_amazon_sales;