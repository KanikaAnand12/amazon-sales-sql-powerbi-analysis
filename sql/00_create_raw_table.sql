-- Creates the raw staging table (all columns as TEXT). The Kaggle CSV was imported into it with pgAdmin's Import/Export tool.
-- WARNING: running this deletes the raw table. Re-import the CSV afterwards.

DROP TABLE IF EXISTS raw_amazon_sales;

CREATE TABLE raw_amazon_sales (
    index_col TEXT,
    order_id TEXT,
    order_date TEXT,
    status TEXT,
    fulfilment TEXT,
    sales_channel TEXT,
    ship_service_level TEXT,
    style TEXT,
    sku TEXT,
    category TEXT,
    size TEXT,
    asin TEXT,
    courier_status TEXT,
    qty TEXT,
    currency TEXT,
    amount TEXT,
    ship_city TEXT,
    ship_state TEXT,
    ship_postal_code TEXT,
    ship_country TEXT,
    promotion_ids TEXT,
    b2b TEXT,
    fulfilled_by TEXT,
    unnamed_22 TEXT
);