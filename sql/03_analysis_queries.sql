-- 03_analysis_queries.sql
-- Net revenue realization and leakage audit: Amazon India orders (31 Mar to 29 Jun 2022)
-- Table: clean_amazon_sales (128,975 rows). Net realized revenue = Fulfilled / In-Transit orders only.

-- Q1: Gross-to-net bridge by order outcome
-- Why: sizes how much gross demand becomes net realized revenue and where it leaks
-- Result: 88.6% of gross demand (INR 69.7M of 78.6M) is Fulfilled / In-Transit; Cancelled 8.8%, Returned 1.8%, Pending 0.8% by value (cancelled is 14.3% of orders)

SELECT COUNT(DISTINCT order_id) AS orders_affected, order_outcome, 
SUM(qty) AS quantity_concerned, SUM(amount_inr) AS amount_concerned 
FROM clean_amazon_sales
GROUP BY order_outcome
ORDER BY SUM(amount_inr) DESC;

-- Q2: Category demand, units and order value
-- Why: shows which categories drive demand and compares order value on priced orders
-- Result: Set (INR 39.2M) and kurta (INR 21.3M) lead; four categories give about 98% of gross demand; Set has the highest priced AOV among large categories (INR 897)

SELECT
    category,
    SUM(qty) AS number_of_units,
    COUNT(DISTINCT order_id) AS number_of_orders,
    COUNT(DISTINCT CASE WHEN amount_inr IS NOT NULL AND amount_inr > 0 THEN order_id END) AS priced_orders,
    ROUND(SUM(amount_inr), 2) AS gross_demand,
    ROUND(
        SUM(amount_inr) / NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS gross_demand_per_order_inr,
    ROUND(
        SUM(amount_inr) / NULLIF(
            COUNT(DISTINCT CASE WHEN amount_inr IS NOT NULL AND amount_inr > 0 THEN order_id END),
            0
        ),
        2
    ) AS priced_aov_inr
FROM clean_amazon_sales
GROUP BY category
ORDER BY gross_demand DESC NULLS LAST;

-- Q3: Leakage by category (categories with 500+ orders)
-- Why: tests whether any category is driving the revenue loss
-- Result: category is not the main driver; cancelled share of orders ranges only from 12.1% (Top) to 14.6% (kurta), net realized 87.6% to 90.4% by value

SELECT
    category,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(amount_inr), 2) AS gross_demand_inr,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN order_outcome = 'Cancelled' THEN order_id END)
        / NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS cancelled_orders_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Fulfilled / In-Transit' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS net_realized_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Cancelled' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS cancelled_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Returned' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS returned_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Failed Delivery' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS failed_delivery_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Pending' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS pending_rev_pct
FROM clean_amazon_sales
GROUP BY category
HAVING COUNT(DISTINCT order_id) >= 500
ORDER BY gross_demand_inr DESC NULLS LAST;


-- Q4: Leakage by fulfilment method and service level
-- Why: tests whether the delivery method changes cancellations and returns
-- Result: Merchant orders cancel 17.5% vs 13.0% for Amazon-fulfilled (by orders); returns are recorded only for Merchant (5.7% of value)

SELECT
    fulfilment,
    ship_service_level,
    sales_channel,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(amount_inr), 2) AS gross_demand_inr,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN order_outcome = 'Cancelled' THEN order_id END)
        / NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS cancelled_orders_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Fulfilled / In-Transit' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS net_realized_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Cancelled' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS cancelled_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Returned' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS returned_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Failed Delivery' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS failed_delivery_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Pending' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS pending_rev_pct
FROM clean_amazon_sales
GROUP BY
    fulfilment,
    ship_service_level,
    sales_channel
ORDER BY gross_demand_inr DESC NULLS LAST;

-- Q5: Category by fulfilment cross-check
-- Why: checks whether the fulfilment gap holds inside each category or comes from category mix
-- Result: Merchant cancels 4 to 5 points more in every category; Western Dress looks worse overall because 44.6% of its orders are Merchant (kurta 28.4%)

SELECT
    category,
    fulfilment,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(
        100.0 * COUNT(DISTINCT order_id)
        / SUM(COUNT(DISTINCT order_id)) OVER (PARTITION BY category),
        2
    ) AS category_channel_mix_pct,
    ROUND(SUM(amount_inr), 2) AS gross_demand_inr,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN order_outcome = 'Cancelled' THEN order_id END)
        / NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS cancelled_orders_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Fulfilled / In-Transit' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS net_realized_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Cancelled' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS cancelled_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Returned' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS returned_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Failed Delivery' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS failed_delivery_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Pending' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS pending_rev_pct
FROM clean_amazon_sales
WHERE sales_channel = 'Amazon.in'
GROUP BY
    category,
    fulfilment
HAVING COUNT(DISTINCT order_id) >= 500
ORDER BY
    category,
    gross_demand_inr DESC NULLS LAST;


-- Q6: Leakage by state (states with 1,000+ orders)
-- Why: finds where cancellations and returns are highest
-- Result: cancelled share of orders runs from 11.9% (Goa) to 17.8% (Kerala); Kerala also has the highest Merchant share (35.4%); Assam has the highest return share (5.1% of value)

SELECT
    UPPER(TRIM(ship_state)) AS ship_state,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN fulfilment = 'Merchant' THEN order_id END)
        / NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS merchant_orders_pct,
    ROUND(SUM(amount_inr), 2) AS gross_demand_inr,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN order_outcome = 'Cancelled' THEN order_id END)
        / NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS cancelled_orders_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Fulfilled / In-Transit' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS net_realized_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Cancelled' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS cancelled_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Returned' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS returned_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Failed Delivery' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS failed_delivery_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Pending' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS pending_rev_pct
FROM clean_amazon_sales
WHERE sales_channel = 'Amazon.in'
  AND ship_state IS NOT NULL
GROUP BY UPPER(TRIM(ship_state))
HAVING COUNT(DISTINCT order_id) >= 1000
ORDER BY gross_demand_inr DESC NULLS LAST;

-- Q7: Month-over-month trend by fulfilment, April to June 2022 (CTE with LAG)
-- Why: shows whether demand and leakage are improving or worsening over time
-- Result: orders fell 14% in May and 4% in June for Amazon, and 15% and 23% for Merchant; cancellation rates stayed flat (about 13% and 17.5%); June net realized is lowered by Pending orders

WITH monthly_fulfilment AS (
    SELECT 
        DATE_TRUNC('month', order_date)::DATE AS order_month,
        fulfilment,
        COUNT(DISTINCT order_id) AS total_orders,
        ROUND(SUM(amount_inr), 2) AS gross_demand_inr,
        ROUND(
            SUM(CASE WHEN order_outcome = 'Fulfilled / In-Transit' THEN amount_inr ELSE 0 END), 
            2
        ) AS net_realized_rev_inr,
        ROUND(
            100.0 * COUNT(DISTINCT CASE WHEN order_outcome = 'Cancelled' THEN order_id END) 
            / NULLIF(COUNT(DISTINCT order_id), 0), 
            2
        ) AS cancelled_orders_pct,
        ROUND(
            100.0 * SUM(CASE WHEN order_outcome = 'Fulfilled / In-Transit' THEN amount_inr ELSE 0 END) 
            / NULLIF(SUM(amount_inr), 0), 
            2
        ) AS net_realized_rev_pct,
        ROUND(
            100.0 * SUM(CASE WHEN order_outcome = 'Cancelled' THEN amount_inr ELSE 0 END) 
            / NULLIF(SUM(amount_inr), 0), 
            2
        ) AS cancelled_rev_pct,
        ROUND(
            100.0 * SUM(CASE WHEN order_outcome = 'Returned' THEN amount_inr ELSE 0 END) 
            / NULLIF(SUM(amount_inr), 0), 
            2
        ) AS returned_rev_pct,
        ROUND(
            100.0 * SUM(CASE WHEN order_outcome = 'Pending' THEN amount_inr ELSE 0 END) 
            / NULLIF(SUM(amount_inr), 0), 
            2
        ) AS pending_rev_pct
    FROM clean_amazon_sales
    WHERE sales_channel = 'Amazon.in'
      AND order_date >= '2022-04-01'
    GROUP BY 
        1, 
        2
)
SELECT 
    TO_CHAR(order_month, 'YYYY-MM') AS month,
    fulfilment,
    total_orders,
    ROUND(
        100.0 * total_orders 
        / NULLIF(SUM(total_orders) OVER (PARTITION BY order_month), 0), 
        2
    ) AS fulfilment_order_share_pct,
    ROUND(
        100.0 * (total_orders - LAG(total_orders) OVER (PARTITION BY fulfilment ORDER BY order_month)) 
        / NULLIF(LAG(total_orders) OVER (PARTITION BY fulfilment ORDER BY order_month), 0), 
        2
    ) AS mom_orders_pct,
    gross_demand_inr,
    ROUND(
        100.0 * (gross_demand_inr - LAG(gross_demand_inr) OVER (PARTITION BY fulfilment ORDER BY order_month)) 
        / NULLIF(LAG(gross_demand_inr) OVER (PARTITION BY fulfilment ORDER BY order_month), 0), 
        2
    ) AS mom_gross_demand_pct,
    net_realized_rev_inr,
    cancelled_orders_pct,
    net_realized_rev_pct,
    cancelled_rev_pct,
    returned_rev_pct,
    pending_rev_pct
FROM monthly_fulfilment
ORDER BY 
    order_month ASC,
    fulfilment ASC;

-- Q8: B2B vs B2C comparison
-- Why: checks whether business buyers behave differently
-- Result: B2B is only 0.66% of orders and 0.75% of demand, so it is not material; it cancels less (8.3% vs 14.3%) but on a small sample.

SELECT 
    CASE 
        WHEN is_b2b = TRUE THEN 'B2B'
        WHEN is_b2b = FALSE THEN 'B2C'
        ELSE 'Unknown'
    END AS customer_type,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(
        100.0 * COUNT(DISTINCT order_id) 
        / NULLIF(SUM(COUNT(DISTINCT order_id)) OVER (), 0), 
        2
    ) AS order_share_pct,
    SUM(qty) AS total_units,
    ROUND(SUM(amount_inr), 2) AS gross_demand_inr,
    ROUND(
        100.0 * SUM(amount_inr) 
        / NULLIF(SUM(SUM(amount_inr)) OVER (), 0), 
        2
    ) AS demand_share_pct,
    ROUND(AVG(CASE WHEN amount_inr > 0 THEN amount_inr END), 2) AS priced_aov_inr,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN order_outcome = 'Cancelled' THEN order_id END) 
        / NULLIF(COUNT(DISTINCT order_id), 0), 
        2
    ) AS cancelled_orders_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Fulfilled / In-Transit' THEN amount_inr ELSE 0 END) 
        / NULLIF(SUM(amount_inr), 0), 
        2
    ) AS net_realized_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Cancelled' THEN amount_inr ELSE 0 END) 
        / NULLIF(SUM(amount_inr), 0), 
        2
    ) AS cancelled_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Returned' THEN amount_inr ELSE 0 END) 
        / NULLIF(SUM(amount_inr), 0), 
        2
    ) AS returned_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Failed Delivery' THEN amount_inr ELSE 0 END) 
        / NULLIF(SUM(amount_inr), 0), 
        2
    ) AS failed_delivery_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Pending' THEN amount_inr ELSE 0 END) 
        / NULLIF(SUM(amount_inr), 0), 
        2
    ) AS pending_rev_pct
FROM clean_amazon_sales
WHERE sales_channel = 'Amazon.in'
GROUP BY 
    1
ORDER BY 
    gross_demand_inr DESC;

-- Q9: Promotions on non-cancelled orders
-- Why: tests whether promotional orders differ in value or returns
-- Result: inconclusive; promotion IDs are blank on cancelled rows and returns are recorded only for Merchant; promotional orders average INR 681 vs 616, but the groups differ in fulfilment mix

SELECT
    CASE
        WHEN promotion_ids IS NOT NULL AND TRIM(promotion_ids) <> '' THEN 'Promotional'
        ELSE 'Non-Promotional'
    END AS promo_status,
    COUNT(DISTINCT order_id) AS non_cancelled_orders,
    SUM(qty) AS total_units,
    ROUND(SUM(amount_inr), 2) AS gross_demand_inr,
    ROUND(AVG(CASE WHEN amount_inr > 0 THEN amount_inr END), 2) AS priced_aov_inr,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Fulfilled / In-Transit' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS net_realized_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Returned' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS returned_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Failed Delivery' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS failed_delivery_rev_pct,
    ROUND(
        100.0 * SUM(CASE WHEN order_outcome = 'Pending' THEN amount_inr ELSE 0 END)
        / NULLIF(SUM(amount_inr), 0),
        2
    ) AS pending_rev_pct
FROM clean_amazon_sales
WHERE sales_channel = 'Amazon.in'
  AND order_outcome <> 'Cancelled'
GROUP BY
    1
ORDER BY
    gross_demand_inr DESC;

-- Q10: State concentration of net realized revenue (Pareto with running total)
-- Why: shows how concentrated revenue is and which states matter most
-- Result: 11 states give 82.5% of net realized revenue and the top 5 give 56.4%; Maharashtra (17.2%) and Karnataka (13.6%) lead

WITH state_summary AS (
    SELECT
        CASE
            WHEN UPPER(TRIM(ship_state)) = 'APO'
                 OR ship_state IS NULL
                 OR TRIM(ship_state) = '' THEN 'UNKNOWN'
            WHEN UPPER(TRIM(ship_state)) = 'ORISSA' THEN 'ODISHA'
            WHEN UPPER(TRIM(ship_state)) = 'PONDICHERRY' THEN 'PUDUCHERRY'
            ELSE UPPER(TRIM(ship_state))
        END AS ship_state,
        COUNT(DISTINCT order_id) AS total_orders,
        ROUND(SUM(amount_inr), 2) AS gross_demand_inr,
        ROUND(
            SUM(CASE WHEN order_outcome = 'Fulfilled / In-Transit' THEN amount_inr ELSE 0 END),
            2
        ) AS net_realized_rev_inr,
        ROUND(AVG(CASE WHEN amount_inr > 0 THEN amount_inr END), 2) AS priced_aov_inr,
        ROUND(
            100.0 * COUNT(DISTINCT CASE WHEN order_outcome = 'Cancelled' THEN order_id END)
            / NULLIF(COUNT(DISTINCT order_id), 0),
            2
        ) AS cancelled_orders_pct,
        ROUND(
            100.0 * SUM(CASE WHEN order_outcome = 'Fulfilled / In-Transit' THEN amount_inr ELSE 0 END)
            / NULLIF(SUM(amount_inr), 0),
            2
        ) AS net_realized_rev_pct,
        ROUND(
            100.0 * SUM(CASE WHEN order_outcome = 'Cancelled' THEN amount_inr ELSE 0 END)
            / NULLIF(SUM(amount_inr), 0),
            2
        ) AS cancelled_rev_pct,
        ROUND(
            100.0 * SUM(CASE WHEN order_outcome = 'Returned' THEN amount_inr ELSE 0 END)
            / NULLIF(SUM(amount_inr), 0),
            2
        ) AS returned_rev_pct,
        ROUND(
            100.0 * SUM(CASE WHEN order_outcome = 'Failed Delivery' THEN amount_inr ELSE 0 END)
            / NULLIF(SUM(amount_inr), 0),
            2
        ) AS failed_delivery_rev_pct,
        ROUND(
            100.0 * SUM(CASE WHEN order_outcome = 'Pending' THEN amount_inr ELSE 0 END)
            / NULLIF(SUM(amount_inr), 0),
            2
        ) AS pending_rev_pct
    FROM clean_amazon_sales
    WHERE sales_channel = 'Amazon.in'
    GROUP BY
        1
)
SELECT
    ship_state,
    total_orders,
    gross_demand_inr,
    ROUND(
        100.0 * gross_demand_inr / NULLIF(SUM(gross_demand_inr) OVER (), 0),
        2
    ) AS gross_demand_share_pct,
    net_realized_rev_inr,
    ROUND(
        100.0 * net_realized_rev_inr / NULLIF(SUM(net_realized_rev_inr) OVER (), 0),
        2
    ) AS net_realized_share_pct,
    ROUND(
        100.0 * SUM(net_realized_rev_inr) OVER (
            ORDER BY net_realized_rev_inr DESC NULLS LAST, ship_state ASC
        ) / NULLIF(SUM(net_realized_rev_inr) OVER (), 0),
        2
    ) AS cumulative_net_realized_pct,
    priced_aov_inr,
    cancelled_orders_pct,
    net_realized_rev_pct,
    cancelled_rev_pct,
    returned_rev_pct,
    failed_delivery_rev_pct,
    pending_rev_pct
FROM state_summary
ORDER BY
    net_realized_rev_inr DESC NULLS LAST,
    ship_state ASC
LIMIT 15;
