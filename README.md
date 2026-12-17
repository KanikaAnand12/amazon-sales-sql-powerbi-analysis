# Amazon India Sales: Net Revenue Realization and Leakage Audit (SQL)

**Business question:** Why does gross demand on Amazon India orders fail to become net realized revenue, and where are the highest-value fixes?

An end-to-end SQL analysis in PostgreSQL: raw data ingestion, data cleaning with documented decisions, ten business queries, findings with recommendations, and a sized prize. 

---

## Key results (31 Mar to 29 Jun 2022)

- **Gross demand INR 78.6M; net realized INR 69.7M (88.6%).** Cancellations are 8.8% of value but **14.3% of orders**, because many cancelled rows carry no amount.
- **Fulfilment method is the main driver of leakage, not category.** Merchant-fulfilled orders cancel **17.5%** vs **13.0%** for Amazon-fulfilled (by orders), and the gap holds in every category.
- **Sized prize:** closing that gap is worth about **INR 1.1M** of gross demand over three months at full parity (about INR 0.55M at a 50% improvement), roughly 1.5% of net realized revenue.
- **Bigger issue: falling demand.** Monthly net realized revenue fell from about INR 25.7M (April) to INR 20.4M (June), more than ten times the monthly value of the cancellation fix.
- **Revenue is concentrated:** four categories give about 98% of gross demand; 11 states give 82.5% of net realized revenue.

---

## Dataset

- Kaggle: Amazon Sale Report ([dataset link](https://www.kaggle.com/datasets/thedevastator/unlock-profits-with-e-commerce-sales-data?resource=download)), 128,975 rows, 120,378 unique orders, 31 Mar to 29 Jun 2022.
- The raw file is not included in this repo. Download it from Kaggle.

## Tools

PostgreSQL 19, pgAdmin 4. SQL techniques: CTEs, window functions (`LAG`, `SUM() OVER`), conditional aggregation, `HAVING`, percentage calculations.

## Repository structure

```
sql/
  00_create_raw_table.sql     creates the raw staging table (all TEXT columns)
  01_data_checks.sql          profiling and data-quality checks
  02_data_cleaning.sql        builds clean_amazon_sales (128,975 rows)
  03_analysis_queries.sql     Q1 to Q10, with a purpose and result noted above each query
results/                      CSV output of each query
docs/                        findings note
README.md
```

---

## Definitions

| Term | Definition |
| Gross demand | Sum of order amount across all rows |
| Net realized revenue | Amount on **Fulfilled / In-Transit** orders only |
| Leakage | Cancelled, Returned and Failed Delivery |
| Pending | Reported separately; counted as neither net revenue nor leakage |
| Order count | The table holds line items, so orders are counted with `COUNT(DISTINCT order_id)` |

---

## Data cleaning log

| Issue | Action | Why |
| Raw CSV has mixed formats and blanks | Imported all columns as TEXT into `raw_amazon_sales` | Guarantees no rows are dropped and lets anomalies be audited safely |
| `order_date` stored as `MM-DD-YY` text | Converted to a true `DATE` (2022-03-31 to 2022-06-29) | Enables correct sorting and monthly grouping |
| `qty` and `amount` stored as text | Cast to numeric types; blank quantities set to 0 | Allows aggregation |
| Blank strings in text fields | Converted to NULL or an explicit "Unknown" label | Consistent handling of missing values |
| 13 raw status values | Consolidated into 5 outcomes: Fulfilled / In-Transit (107,589 rows), Cancelled (18,332), Returned (2,098), Pending (939), Failed Delivery (17) | Mutually exclusive buckets that reconcile to all 128,975 rows |
| "Shipping" status (8 rows) | Placed in Fulfilled / In-Transit | It means the order is on its way, not cancelled |
| Lost in Transit (5), Damaged (1), Rejected by Buyer (11) | Placed in Failed Delivery | Delivery failed, so these should not count as successful |
| Row grain | 128,975 rows vs 120,378 unique orders; kept all rows | 8,590 extra rows are legitimate multi-item orders; only 7 (order_id, sku) pairs (14 rows, 0.01%) are duplicates, all on Cancelled rows |
| State name variants | Merged variant spellings: [LIST THE EXACT VARIANTS YOU MERGED]; APO grouped as UNKNOWN | Orders were split across spellings (Delhi +76 orders, Rajasthan +6, Punjab +2, Odisha +3 after merging) |

**Validation checks:** the five outcome groups sum to 128,975 rows; distinct orders by outcome sum to 120,378 (no order sits in two outcomes); gross demand of INR 78,592,678.30 reconciles across Q1, Q2 and Q4.

---

## Questions and findings

| # | Question | What it shows |
|---|---|---|
| Q1 | Gross-to-net bridge by order outcome | 88.6% of gross demand is realized; cancelled is 14.3% of orders |
| Q2 | Category demand, units and order value | Set (49.9% of demand) and kurta (27.1%) lead |
| Q3 | Leakage by category | Category is not the main driver (cancelled orders 12.1% to 14.6%) |
| Q4 | Leakage by fulfilment method | Merchant 17.5% vs Amazon 13.0% cancelled |
| Q5 | Category by fulfilment | Gap holds in every category; Western Dress looks worse only because 44.6% of its orders are Merchant |
| Q6 | Leakage by state | Cancelled orders range from 11.9% (Goa) to 17.8% (Kerala, which also has the highest Merchant share, 35.4%) |
| Q7 | Month-over-month trend (CTE with `LAG`) | Demand falls each month; cancellation rates stay flat |
| Q8 | B2B vs B2C | B2B is 0.66% of orders, so not material |
| Q9 | Promotions on non-cancelled orders | Inconclusive (see limitations) |
| Q10 | State concentration (Pareto with running total) | 11 states give 82.5% of net realized revenue |

## Findings and recommendations

1. **Gross to net.** Of INR 78.6M gross demand, 88.6% becomes net realized revenue. Measure cancellation by orders, because cancelled rows often have no amount and value understates the problem.
2. **Fulfilment is the lever.** Merchant orders (about 30% of orders) cancel 4.6 points more than Amazon-fulfilled, in every category. *Action:* Merchant operations should audit stock availability and dispatch time on Easy Ship orders.
3. **Category is not the driver.** Cancelled share varies by only 2.5 points across categories; apparent differences come from fulfilment mix.
4. **Demand is falling and concentrated.** Net realized revenue fell about 8.6% in May and 12.9% in June (June is partly lowered by Pending orders). Merchant orders fell about 35% from April to June. *Action:* investigate the demand decline first, because it is far larger than the cancellation fix.
5. **Geography.** Eleven states give 82.5% of net realized revenue; Kerala has the highest cancellation share and Assam the highest return share (5.1% of value). *Action:* check whether state differences persist after accounting for fulfilment mix.

### Sizing the prize

| Step | Value |
| Merchant orders | 36,376 |
| Merchant cancelled share of orders | 17.54% |
| Amazon-fulfilled cancelled share (benchmark) | 12.97% |
| Gap | 4.57 points |
| Orders recovered at full parity | about 1,662 |
| Gross demand per Merchant order | about INR 667 |
| **Gross demand recovered (full parity)** | **about INR 1.11M** |
| After expected returns (5.67% of Merchant value) | about INR 1.05M |
| **At a 50% improvement** | **about INR 0.55M gross** |

*Assumptions:* recovered orders carry the average Merchant order value (conservative, since cancelled orders often have no amount); Merchant can approach Amazon-fulfilled performance; the figure covers three months and is not annualised because demand is falling; the two groups may differ in other ways, so the gap is not proof of cause.

## Limitations

- Three months of data from one marketplace.
- Cancelled rows often lack quantity, amount and promotion IDs, so cancellation by value is understated. Orders are used as the main cancellation measure.
- **Returns are recorded only for Merchant orders**, so Amazon-fulfilled orders show 0% returns and return rates cannot be compared across fulfilment types.
- **Promotions cannot be linked to cancellations or returns**, because promotion IDs are blank on cancelled rows and returns appear only on Merchant orders. Only order value within Amazon-fulfilled orders is comparable.
- 124 "Non-Amazon" orders have no amounts and are excluded from value analysis.
- June figures are lowered by Pending orders near the data cut-off.
- Category (500+ orders) and state (1,000+ orders) thresholds exclude small groups; B2B is a small sample.

## AI-assistance log

AI assistants (Gemini and Claude) were used to draft ideas, explain concepts and review results. I ran the queries, reconciled the results against the raw table, and made the decisions below.

| Issue found | What I did |
|---|---|
| An AI-suggested grouping counted "Shipping" as cancelled | Checked the status values, moved it to Fulfilled / In-Transit |
| Early cross-tabs filtered out orders with no amount (about 7,300 orders), understating cancellation | Removed the filter and added order-based cancellation rates |
| Value-based net realized share favoured Amazon-fulfilled orders because unpriced cancelled orders add nothing to value | Used orders as the main cancellation measure |
| Order-size buckets in the B2B query were circular (quantity 0 exists only on cancelled rows) and double-counted orders | Reduced it to B2B vs B2C |
| Promotion comparison produced an artifact (cancelled rows have no promotion IDs) | Restricted to non-cancelled orders and documented the limitation |
| A NULL-amount "APO" row broke the running total in the Pareto | Grouped it as UNKNOWN |
| First prize estimate (about INR 3.1M) used value rates and overstated the gap | Recomputed on an order basis (about INR 1.1M) |

## How to run

1. Create a database and import the Kaggle CSV into a table created by `sql/00_create_raw_table.sql` (pgAdmin Import/Export tool).
2. Run `sql/01_data_checks.sql` to profile the raw data.
3. Run `sql/02_data_cleaning.sql` to build `clean_amazon_sales` (expect 128,975 rows).
4. Run the queries in `sql/03_analysis_queries.sql`.

## Next steps

Power BI dashboard on `clean_amazon_sales`, and a short video walkthrough.

---

**Author:** Kanika Anand | [LinkedIn](https://www.linkedin.com/in/anand-kanika)
