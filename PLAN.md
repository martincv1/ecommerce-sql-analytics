# Implementation Plan — Phase 1

## 1. Objective

Build a complete, reproducible exploratory data analysis of the Olist Brazilian E-Commerce dataset, demonstrating practical SQL skills applied to real business data.

The final deliverables must include a professional portfolio repository and independent educational notebooks for the project owner.

Statistical and machine learning modeling are outside the scope of this phase.

## 2. Environment and repository inspection

- [x] Inspect the existing repository and preserve useful user-written code.
- [x] Inspect the available CSV files.
- [x] Verify the Python interpreter and create a local virtual environment.
- [x] Verify DuckDB and Jupyter in the project environment.
- [x] Declare direct dependencies in `requirements.txt`.
- [x] Configure `.gitignore` according to `AGENTS.md`.

Do not recreate working components unnecessarily.

From the project root, use Python 3.12 and run:

```bash
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m pip check
.venv/bin/python scripts/setup_database.py
.venv/bin/python -m unittest discover -s tests -v
.venv/bin/python -m jupyterlab
```

## 3. Database initialization

### Tasks

- [x] Identify all nine source files and their columns.
- [x] Inspect data types and infer the relational structure.
- [x] Identify candidate keys, foreign keys, and table granularity.
- [x] Create a reproducible database initialization script.
- [x] Import the nine CSV files into DuckDB and verify a repeated load.
- [x] Document table relationships with a simple entity-relationship diagram.

### Expected deliverables

- `sql/01_create_tables.sql`
- `scripts/setup_database.py`
- `figures/database_schema.png`

Run `python scripts/setup_database.py` to load all nine CSV files into DuckDB. Database initialization should be safely repeatable without duplicating records. Include geolocation in the schema and data profiles as an optional source.

Regenerate the schema diagram with `python scripts/plot_database_schema.py`.

## 4. Data quality assessment

### Tasks

- [x] Count records in each table.
- [x] Identify missing values.
- [x] Check candidate key uniqueness.
- [x] Check foreign key consistency.
- [x] Identify duplicate records.
- [x] Inspect numerical distributions and potential outliers.
- [x] Check temporal consistency between purchase, shipping, and delivery dates.
- [x] Investigate unexpected categorical values.

Document detected issues and explain how they affect subsequent analyses.

Preserve raw data. Do not remove or modify records without a documented justification.

### Expected deliverables

- `sql/02_data_quality.sql`
- `tests/test_data_quality.py`
- A data quality summary in the exploratory notebook.

Execute `sql/02_data_quality.sql` in one DuckDB connection and query its temporary `audit_*` views in that same connection. Run the automated checks with `python -m unittest discover -s tests -v`.

### Verified findings

- The nine CSV files contain 1,550,922 records. Counts matched DuckDB before and after a second load. A missing final CSV rolled back all changes in a temporary database. The eight declared candidate keys were complete and unique, and all six required foreign-key relationships matched.
- `review_id` repeats across orders. The pair `(order_id, review_id)` is unique. Customers and orders match one-to-one by `customer_id` in this extract. Use `customer_unique_id` to connect purchases by the same customer.
- Geolocation has 1,000,163 rows, 19,015 distinct postal prefixes, and 261,831 exact duplicate rows beyond the first occurrence of each distinct record. Keep the source rows and exclude this table from the main business joins.
- There are 610 products without a category and 13 products in two categories without an English translation. Preserve the missing category group and use the original name when a translation is unavailable.
- A direct left join from orders to items, payments, and reviews produces 119,143 rows for 99,441 orders. Pre-aggregating items and payments yields 99,441 order-level rows and preserves all three source totals for merchandise, freight, and paid amounts.
- Of 98,665 orders with comparable amounts, 576 differ between recorded payments and merchandise plus freight. Of those, 303 differ by more than one cent. One delivered order has no payment row. Keep the measures separate.
- Eight delivered orders have no actual delivery date. The audit also recorded 166 orders with a carrier date before purchase and 23 with customer delivery before carrier handoff. These comparisons may overlap. Validate eligibility for each duration separately.
- Three payment rows have type `not_defined` and value zero. Review scores range from 1 to 5 without missing values. The item price median is BRL 74.99, the 99th percentile is BRL 890.00, and the maximum is BRL 6,735.00. Keep the original values for exploration.

## 5. Exploratory business analysis

Explore the following areas. Treat the questions as initial directions rather than an exhaustive or fixed specification.

### Approved metric definitions and join rules

- For order-level analysis, aggregate items and payments separately by `order_id` before joining them to orders. Select the latest answered review per order, document the tie-breaker, and report review coverage.
- Use item-level rows for product and seller metrics. Use one row per order and category for category-level delivery and satisfaction. An order with several categories can contribute to each.
- Use delivered orders for merchandise sales and repeat purchases. Use all registered orders for overall order volume. Compute observed repeat purchases by `customer_unique_id` within the dataset window.
- Sum `price` for merchandise sales and `freight_value` for freight. Divide merchandise sales by the number of included orders for average merchandise order value. Report recorded payments and reconcile them against merchandise plus freight.
- Check daily coverage before comparing months from January 2017 through August 2018. Show sparse boundary months separately and qualify any claims about recurring seasonality.
- Define a late delivery as an actual delivery calendar date later than the estimated calendar date. Use delivered orders with both dates present for the late-delivery denominator.
- Use customer and seller state fields for regional analysis. Profile the geolocation table without joining its repeated postal prefixes to the main analysis. Group missing product categories explicitly and retain Portuguese names when translations are missing.

### Implementation and interpretation

Run `sql/business_views.sql` before the analysis scripts `03` through `07` in the same DuckDB connection. It defines temporary views at item, order, order-category, selected review, and delivered-order grain. The public notebook runs the scripts and fetches the results from those views.

- Full-extract totals include all purchase dates. Only the monthly comparisons use the January 2017 through August 2018 window. January 2017 has observations on 27 of 31 days and remains visible as a partial month. Month-over-month changes require adjacent months inside the window with at least one order on every day. This coverage proxy supports consistent comparisons with the observed data.
- Repeat rate divides buyers with at least two delivered orders by buyers with at least one. Spending sums merchandise from delivered orders. Customer state is the destination recorded for each order. A customer can appear in more than one state total.
- Item counts measure product and seller volume. Concentration uses each category's or seller's share of delivered merchandise BRL. Broad price ranges are shown with quartiles and retain observed values. Item joins preserve merchandise and freight totals.
- Late rates use delivered orders with both actual and estimated dates. Purchase-to-delivery, purchase-to-carrier, and carrier-to-delivery durations each require a nonmissing, chronological timestamp pair. Durations are measured in calendar days. State freight is the full order freight and category freight sums only the items in that category.
- Review selection orders answered reviews by descending answer timestamp, descending creation timestamp with nulls last, and ascending review ID. A score of 1 or 2 is counted as low. Score distributions and comparisons use reviewed delivered orders and report review coverage separately. The analysis uses fixed merchandise and freight bands and item counts for unadjusted comparisons. An order with multiple categories contributes its review and delivery outcome once to each category.
- The notebook displays logistics groups with at least 500 date-eligible orders and satisfaction categories with at least 500 reviewed orders. This keeps the selected comparisons interpretable while retaining smaller groups in SQL. The delivery chart displays the first 60 days and reports the number of deliveries beyond that cutoff.

### 5.1 Sales performance

- How do sales and order volume evolve over time?
- What is the average order value?
- Are there seasonal patterns?
- Which product categories contribute most to sales?
- How concentrated are sales across categories?

SQL concepts:

- Aggregations
- GROUP BY
- Date functions
- CTEs
- Window functions
- Ranking and month-over-month comparisons

Expected file: `sql/03_sales_analysis.sql`

### 5.2 Customer behavior

- How many unique customers are present?
- What proportion of customers make repeated purchases?
- How frequently do returning customers purchase?
- How does customer spending vary?
- How are customers distributed geographically?

Investigate the distinction between `customer_id` and `customer_unique_id` before calculating customer-level metrics.

SQL concepts:

- JOINs
- COUNT DISTINCT
- HAVING
- Subqueries
- Customer-level aggregation
- CASE WHEN

Expected file: `sql/04_customer_analysis.sql`

### 5.3 Products and sellers

- Which products and categories have the highest sales volume?
- How do prices vary across categories?
- How concentrated are sales among sellers?
- Are there relevant differences in seller performance?

SQL concepts:

- Multi-table JOINs
- Aggregations
- Ranking
- Window functions

Expected file: `sql/05_product_seller_analysis.sql`

### 5.4 Logistics and delivery performance

- What is the distribution of delivery times?
- What proportion of orders arrive late?
- How do actual and estimated delivery dates compare?
- How do delivery times and freight costs vary across regions and categories?
- Are there identifiable patterns in delayed orders?

SQL concepts:

- Date arithmetic
- CASE WHEN
- Conditional aggregation
- CTEs
- JOINs

Expected file: `sql/06_logistics_analysis.sql`

### 5.5 Customer satisfaction

- What is the distribution of review scores?
- Are delivery delays associated with lower review scores?
- How does satisfaction vary across product categories?
- Are price, freight cost, and order characteristics associated with satisfaction?

These analyses are exploratory. Do not interpret observed associations as causal relationships.

SQL concepts:

- Multi-table JOINs
- Conditional aggregation
- CTEs
- Data binning
- NULL handling

Expected file: `sql/07_satisfaction_analysis.sql`

## 6. Analytical correctness

Apply the following checks throughout the exploratory analysis:

- [x] Define the granularity of every analytical query.
- [x] Verify row counts before and after relevant JOIN operations.
- [x] Prevent unintended many-to-many joins and duplicated monetary amounts.
- [x] Define sales, payment totals, freight costs, and order value explicitly.
- [x] Document which order statuses are included in each metric.
- [x] Handle missing values consistently.
- [x] Identify incomplete temporal periods before comparing monthly sales.
- [x] Cross-check important metrics using independent queries.
- [x] Verify that all reported findings are supported by actual query results.

Use advanced SQL constructs where they provide analytical value, not merely to demonstrate syntax.

`tests/test_business_analysis.py` cross-checks sales totals, repeat purchases, calendar-date delivery eligibility, review selection, and analytical join grain. The quality and business tests run together with `python -m unittest discover -s tests -v`.

## 7. Public exploratory notebook and visualizations

Create:

`notebooks/01_exploratory_analysis.ipynb`

The notebook should present the exploratory analysis as a coherent analytical report.

For each section:

1. Introduce the business question.
2. Retrieve results using the corresponding SQL query.
3. Present relevant tables or visualizations.
4. Interpret the results.
5. Discuss limitations where applicable.

Keep SQL as the primary analytical tool. Avoid duplicating SQL transformations in pandas.

Save selected visualizations in `figures/`.

The notebook regenerates `sales_monthly.png`, `category_sales.png`, `delivery_duration.png`, and `reviews_timeliness.png`. Its saved outputs include the data audit, analytical tables, and four charts.

The notebook must execute successfully from a fresh kernel after database initialization.

## 8. Private educational notebooks

Create the following notebooks inside `learning/`, excluded from Git.

### 00_understanding_the_dataset.ipynb

- Relational databases.
- Tables, rows, and columns.
- Primary and foreign keys.
- Table granularity.
- Dataset structure.
- Connecting to DuckDB from Python and using the CLI.

### 01_sql_fundamentals.ipynb

- SELECT and FROM.
- WHERE and logical operators.
- ORDER BY and LIMIT.
- COUNT and DISTINCT.
- NULL values.
- Aliases.

### 02_aggregations.ipynb

- SUM, AVG, MIN, MAX, and COUNT.
- GROUP BY.
- HAVING.
- Conditional aggregation.
- Business metrics.

### 03_joins.ipynb

- INNER JOIN.
- LEFT JOIN.
- Relationships between tables.
- One-to-many and many-to-many relationships.
- JOIN cardinality.
- Unintended row duplication.
- Validation of joined datasets.

### 04_intermediate_sql.ipynb

- CASE WHEN.
- Subqueries.
- Common table expressions.
- Window functions.
- ROW_NUMBER, RANK, LAG, and PARTITION BY.
- Date functions.

### 05_applied_business_analysis.ipynb

- Combining multiple SQL concepts.
- Constructing business metrics.
- Breaking complex questions into smaller queries.
- Interpreting query results.
- Validating analytical conclusions.

### 06_free_exploration.ipynb

Provide a minimal working environment for independent exploration.

Include:

- Database connection.
- Dataset schema reference.
- Suggested open-ended questions.
- Empty cells for independent SQL queries.
- Sections for observations, hypotheses, and new questions.

Do not resolve the suggested questions automatically.

### 07_interview_practice.ipynb

Include SQL exercises of progressively increasing difficulty using the actual Olist dataset.

Cover both individual SQL concepts and integrated business problems.

### 08_soluciones.ipynb

Provide separate worked queries for the numbered exercises and explain how to verify each result. Keep the open exploration prompts in notebook 06 available for independent work.

### Educational requirements

Every instructional notebook must:

- Be independently executable after database initialization.
- Explain concepts in Spanish.
- Include concise theory and executable SQL examples.
- Explain why each concept is useful in real analysis.
- Include exercises requiring independent reasoning.
- Discuss common mistakes.
- Keep exercise solutions in a separate notebook or directory.
- Refer to relevant queries from the public project.

Notebook 03 compares direct joins with joins after pre-aggregation so learners can inspect how row counts and monetary totals change. Notebook 05 lets learners vary cohort and eligibility filters to see how the late-delivery rate changes.

Avoid presenting large blocks of unexplained code.

The owner should be able to modify individual queries and immediately inspect their results.

## 9. Public documentation

The [README](README.md) introduces the Olist dataset in English for a reader new to SQL. It explains the source, files, relationships, and customer identifiers. It also presents the weekly forecast methods, test results, limitations, and reproduction commands. The exploratory notebook contains the Phase 1 business analysis and results. Further setup and validation details are in Sections 2 and 10.

## 10. Final validation

- [x] Reconstruct the database from the original CSV files.
- [x] Execute all SQL scripts.
- [x] Run the six data quality and six business validation checks.
- [x] Execute the public notebook with a fresh in-process IPython kernel and review all figures.
- [x] Verify each educational notebook with its own in-process IPython kernel.
- [x] Check the documented command-line setup with the installed project dependencies.
- [x] Rebuild and execute the public project in a temporary workspace without `learning/`.
- [x] Confirm the ignore patterns in a temporary Git repository.
- [x] Review the public files and dependencies.
- [x] Verify reported findings against the executed queries.
- [ ] Repeat notebook execution with standard Jupyter kernels on the owner's machine.
- [ ] Confirm actual Git status and exclusions on the owner's machine.

### Local verification

The standard `nbconvert` execution command reached kernel startup but socket creation failed with `PermissionError: [Errno 1] Operation not permitted` in the sandbox. The in-process IPython runs execute code and render outputs without that socket layer. The checkout's Git metadata was also unavailable here. Run the following from the project root in a regular terminal with `.venv` prepared and the CSV files in `data/`.

```bash
.venv/bin/python -m pip check
.venv/bin/python scripts/setup_database.py
.venv/bin/python -m unittest discover -s tests -v
```

To check every notebook without rewriting the notebooks, run:

```bash
(
    set -e
    for notebook in notebooks/*.ipynb learning/*.ipynb; do
        .venv/bin/python -m jupyter nbconvert --to notebook --execute --stdout "$notebook" > /dev/null
    done
)
```

Check the real checkout with `git status --short --ignored` and `git ls-files -- data learning .venv ecommerce.duckdb`. The second command should produce no output.

## 11. Phase 1 handoff

At the end of Phase 1, provide the project owner with:

- A summary of completed work.
- Instructions for reproducing the project.
- The recommended order for studying the educational notebooks.
- A summary of the most relevant exploratory findings.
- Known limitations and unresolved data quality issues.
- Interesting patterns and open analytical questions.

The owner will independently explore the dataset before deciding how to proceed.

Study notebooks 00 through 05 in order, use 06 to investigate a question independently, and then use 07 for interview practice. Open 08 after attempting the numbered exercises.

### Findings and questions for follow-up

- November 2017 had 7,544 registered orders and BRL 987,765 in delivered merchandise, the highest monthly figures in the comparison window. Delivered orders averaged BRL 137.04 in merchandise across the extract. Coverage is too short to establish recurring seasonality.
- Of 93,358 buyers with delivered purchases, 2,801 (3.0%) repeated within the observed window. Buyers have different opportunity to repeat. Test the sensitivity of this rate to a common observation period.
- The top 10 categories account for 62.43% of delivered merchandise sales. The top 100 sellers account for 45.52%. Category and seller order counts can overlap for orders containing multiple categories or sellers.
- Of 96,470 eligible deliveries, 6,534 (6.77%) were late. Median delivery took 10 calendar days. Compare customer states within similar category and seller groups to explore the observed variation.
- The average selected score was 2.27 for late orders and 4.29 for on-time or early orders with reviews. Review coverage varies by group, and the comparisons are descriptive. Explore how the gap varies within simpler and more complex orders.

Phase 1 ended with this exploratory handoff. The owner later approved the weekly forecasting experiment documented in Section 13.

## 12. Progress tracking

Maintain this document throughout implementation.

Mark tasks as completed only after verification.

Record significant methodological decisions, deviations from the original plan, and unresolved issues below.

### Implementation decisions

- Use a project-local `.venv` and declare dependencies in `requirements.txt`.
- Load the CSVs into typed source tables. Store postal prefixes as text and currency values as fixed-point decimals. Preserve the source column names.
- Read each public analysis query separately in the notebook. Keep the data quality report in SQL and validate keys, join cardinality, and amounts with targeted checks.

### Outstanding issues

- Standard Jupyter execution and checkout-specific Git verification remain local follow-ups. Commands are listed in Section 10.

## 13. Phase 2 — Weekly merchandise forecast

### Question and target

How much merchandise value will Olist record across the marketplace in the next Monday-to-Sunday week? Sum item prices in BRL by purchase week. Include orders with item prices regardless of final order status. Freight, refunds, and cash collection are outside the measure. This uses the item prices available in the historical snapshot as a proxy for prices recorded at purchase. The dataset has no event history to verify later revisions. Inventory planning would require units by seller and product at a relevant replenishment horizon.

`sql/08_weekly_forecast.sql` uses the existing order-level view and returns the amount and the number of purchase days observed for each calendar week. Start with the Phase 1 comparison window and trim edge weeks with fewer than seven observed purchase days. This leaves 85 consecutive weeks from January 9, 2017 through the week starting August 20, 2018. Having an order on all seven days is a coverage proxy. Order activity drops sharply near the end of August.

### Methods and evaluation

- Compare the previous week's value, the average of the previous four weeks, simple exponential smoothing, and ordinary least squares using the previous week's value and the four-week average.
- Begin predictions after 26 weeks. Forecast one week ahead and expand the training history after each actual becomes available. For exponential smoothing, choose the weight from 0.2, 0.4, 0.6, and 0.8 using one-step errors within the available history. Floor the regression prediction at zero.
- Use 47 validation weeks to select the method with the lowest mean absolute error (MAE). Evaluate all methods on the final 12 weeks, from June 4 through August 20, 2018.

| Method | Validation MAE (BRL) | Test MAE (BRL) |
| --- | ---: | ---: |
| Last week | 32,387.79 | 31,593.64 |
| Four-week average | 33,491.86 | 42,721.45 |
| Exponential smoothing | 30,202.21 | 38,567.55 |
| Lag regression | 33,730.38 | 32,704.62 |

Exponential smoothing had the lowest validation error. The previous-week baseline had the lowest test error. Total absolute error divided by total recorded value was 15.05% for the baseline, 15.58% for lag regression, 18.37% for smoothing, and 20.35% for the four-week average. Omitting the last week as a sensitivity check lowers the baseline's ratio to 10.87% and preserves the ranking. An acceptable error for business use has not been specified.

All methods underestimated the July 16 to August 6 rise and overestimated the August 20 drop. They use past merchandise totals and have no advance signal for those changes. For the last scored week, smoothing forecast BRL 251,255.96 and the dataset recorded BRL 126,434.29. Compared with the previous week, orders with item prices fell from 1,861 to 1,059 and average merchandise per such order fell from BRL 131.98 to BRL 119.39. This accounts for the drop in the recorded total. The data cannot establish how much reflects demand versus coverage near the end of the extract.

The four-week averaging window may smooth away rapid changes. Shorter windows and additional inputs available at forecast time, such as scheduled promotions or holiday dates, are hypotheses for a future chronological evaluation.

Smoothing forecast BRL 201,327.29 for the week of August 27, 2018. The extract contains purchases on only five days that week, so the projection has no comparable full-week actual. The single short test period and limited history constrain conclusions about performance in other periods.

### Reproduction

After database initialization, run:

```bash
.venv/bin/python scripts/forecast_weekly_sales.py
.venv/bin/python -m unittest discover -s tests -v
```

The script prints the validation and test errors and regenerates [the forecast figure](figures/weekly_sales_forecast.png). The forecast tests reconcile the weekly totals against the original items and verify that holdout observations cannot change earlier forecasts or the model selection.

### Private learning material

The private `learning/09_pronostico_semanal.ipynb` walks through the weekly SQL, the four forecasting methods, and the chronological evaluation in Spanish. It checks its predictions and errors against the public script. Exercises 09A through 09C have separate solutions in `learning/08_soluciones.ipynb`.
