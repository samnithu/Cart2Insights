# Cart2Insights — Decoding E-Commerce Performance

**GUVI Capstone Project | E-Commerce & Retail Analytics**

An end-to-end e-commerce analytics project using Python, Pandas, MySQL, statistical hypothesis testing and an interactive Streamlit dashboard. The project converts related order, product, customer, seller, payment, delivery and review records into business metrics and actionable recommendations.

## 1. Problem statement and objectives

E-commerce information is distributed across multiple related datasets, making it difficult to evaluate business performance from raw records alone. Cart2Insights integrates these datasets in a relational database and answers business questions about:

- Sales and revenue trends, product categories and geographic performance.
- Customer spending, average order value and repeat purchases.
- Seller performance and order fulfillment.
- Delivery duration, delays and customer satisfaction.
- Statistical relationships between delivery, category spending and payment outcomes.

## 2. Technology stack

| Area | Tools |
| --- | --- |
| Data preparation and analysis | Python, Pandas, NumPy, Jupyter, VS Code |
| Relational storage and business queries | MySQL (8.0+ or a compatible version supporting CTEs and window functions), MySQL Workbench |
| Database connectivity | SQLAlchemy, PyMySQL |
| Visualization | Matplotlib, Plotly |
| Statistical analysis | SciPy, statsmodels |
| Dashboard | Streamlit |
| Version control | Git and GitHub |

## 3. Dataset and database design

Source: the Cart2Insights dataset provided by GUVI (Olist Brazilian e-commerce data). Obtain the nine original CSV files from the course's dataset link and keep them locally in `data/raw/`. The original dataset and cleaned CSV files are intentionally excluded from version control. Monetary values are in Brazilian reais (BRL/R$).

| Original dataset | Raw rows | Cleaned SQL rows |
| --- | ---: | ---: |
| Customers | 99,441 | 99,441 |
| Orders | 99,441 | 99,441 |
| Order items | 112,650 | 112,650 |
| Order payments | 103,886 | 103,886 |
| Order reviews | 99,224 | 99,224 |
| Products | 32,951 | 32,951 |
| Sellers | 3,095 | 3,095 |
| Geolocation | 1,000,163 | 738,332 |
| Category translation | 71 | 73 |
| ZIP lookup (derived) | — | 19,177 |
| **Total** | **1,550,922** | **1,308,270** |

### Relational structure

The original nine datasets were normalized into ten SQL tables, with an additional ZIP lookup to resolve non-unique geolocation prefixes and unmatched customer/seller ZIP references.

| Table | Primary key | Referenced parent tables |
| --- | --- | --- |
| `zip_lookup` | `zip_code_prefix` | — |
| `category_translation` | `product_category_name` | — |
| `customers` | `customer_id` | `zip_lookup` |
| `sellers` | `seller_id` | `zip_lookup` |
| `geolocation` | `geolocation_id` | `zip_lookup` |
| `products` | `product_id` | `category_translation` (nullable) |
| `orders` | `order_id` | `customers` |
| `order_items` | `order_id`, `order_item_id` | `orders`, `products`, `sellers` |
| `order_payments` | `order_id`, `payment_sequential` | `orders` |
| `order_reviews` | `review_id`, `order_id` | `orders` |

`customer_unique_id` identifies repeat customers across different order-specific customer IDs. The revised schema preserves the original order, customer and seller records. The ER diagram and data dictionaries belong in `Documentation/`.

## 4. Methodology — GUVI project workflow

| Step | Implementation |
| --- | --- |
| 1. Understand the business problem | Define business questions and objectives. |
| 2. Understand the dataset and ER diagram | Inspect nine source tables, keys, relationships and data dictionary. |
| 3. Load raw data | Read CSV files using Pandas and examine shape, columns and types. |
| 4. Data quality analysis | Assess missing values, duplicates, invalid values, outliers and key uniqueness. |
| 5. Data cleaning and preprocessing | Standardize categories, dates and data types; resolve missing translations and ZIP relationships; export cleaned files. |
| 6. Store cleaned data in SQL | Create constrained tables, import in dependency order and compare row counts. |
| 7. Feature engineering | Create three reusable SQL views containing nine business features. |
| 8. Exploratory data analysis | Univariate, bivariate, multivariate, trend, correlation and distribution analysis. |
| 9. Statistical analysis | Test delivery vs satisfaction, category vs spending and payment method vs outcome. |
| 10. SQL analysis and Streamlit dashboard | Reusable business queries and six analytical sections with shared filters. |
| 11. Generate business insights | Translate observations into interpretations and recommendations. |

### Data cleaning and validation

- Removed 261,831 exact duplicate geolocation rows, retaining 738,332 distinct records.
- Preserved five-digit ZIP prefixes as strings and parsed date/time columns.
- Corrected `product_name_lenght` and `product_description_lenght` to `product_name_length` and `product_description_length`.
- Added two manually translated product categories (`pc_gamer` and `portateis_cozinha_e_preparadores_de_alimentos`), covering 13 previously unmatched product records. These translations are not supplied by the source dataset.
- Preserved 610 missing product categories and missing review/delivery information rather than inventing values. The additional 162 ZIP prefixes without source coordinates retain null coordinates; other ZIP coordinates are representative medians, not exact addresses.
- Final preprocessing validation: 10/10 primary-key checks and 10/10 foreign-key matching checks passed. The SQL import report matched all ten expected table counts, totaling 1,308,270 rows. Row-count agreement is not a full cell-by-cell comparison.

### Feature engineering and metric definitions

| SQL view | Features |
| --- | --- |
| `order_features` | Total order value, delivery days, delivery delay |
| `customer_features` | Customer order count, total spending, average order value, repeat customer indicator |
| `seller_features` | Seller revenue, distinct seller order count |

- **Total order value:** sum of product prices plus freight per order. Orders without matching items have missing monetary values.
- **Dashboard revenue:** gross order value for delivered orders, including freight; not platform net revenue or profit. Average order value uses delivered orders with known order values.
- **Delivery days:** actual delivery date minus purchase date, in calendar days. **Delivery delay:** actual minus estimated delivery date; positive values are late. Delivery metrics exclude orders without the required dates and non-delivered orders.
- **Customer metrics:** delivered orders grouped by `customer_unique_id`. Repeat customers have more than one delivered order in the selected observation period.
- **Seller revenue:** product selling value for delivered orders, excluding freight; not net seller earnings. Seller order counts use distinct order IDs.
- **Ratings:** order-level mean ratings prevent duplicate orders in analytical joins. Seller ratings are order-review proxies, not direct seller ratings; category review attribution can overlap across categories.

## 5. Exploratory data analysis and key findings

The EDA notebook retrieves data from MySQL and covers all six analysis types specified in the brief: order-status counts, delivery status versus rating, a multivariate scatter plot, monthly delivered order value, Pearson correlation and the order-value distribution.

| Metric (full observed dataset unless noted) | Reported result |
| --- | ---: |
| Total orders | 99,441 |
| Delivered orders | 96,478 (97.02%) |
| Average delivered order value | R$159.83 |
| Average delivery duration (known dates) | 12.50 days |
| Mean signed delivery delay (known dates) | −11.88 days |
| Average delivered order review score | 4.16 / 5 |
| On-time rate among reviewed deliveries with known delay | 93.34% |
| Mean review score, on-time deliveries (EDA) | 4.29 / 5 |
| Mean review score, delayed deliveries (EDA) | 2.27 / 5 |
| Customers with delivered orders | 93,358 |
| Repeat customers within observed period | 2,801 (3.00%) |
| Sellers with delivered orders | 2,970 |
| Pearson correlation: delivery delay vs review score | −0.2673 |

The dashboard's operational on-time percentage uses all delivered orders with known delay, not only reviewed orders. Its results change with the selected date and state filters. The total delivered revenue is calculated live from SQL; no unverified total is stated here.

## 6. Statistical analysis

Significance level: **α = 0.05**. The notebook uses one eligible order per unique customer (seed 42) to reduce repeated-customer dependence. For ANOVA, it uses delivered single-known-category orders and categories with at least 100 eligible observations. For Chi-square, it selects a primary payment method by highest aggregated payment amount per order and groups rare statuses into delivered versus not delivered after checking expected frequencies.

| Test | Sample size | Statistic | p-value | Decision |
| --- | ---: | ---: | --- | --- |
| One-sided independent Welch T-test | 92,747 | t = −99.920767 | Numerical underflow (reported 0.0) | Reject H₀ |
| Welch's one-way ANOVA | 90,634 | F = 99.043783 | Numerical underflow (reported 0.0) | Reject H₀ |
| Chi-square test of independence (grouped outcomes) | 96,093 | χ² = 32.415505 | 4.277653 × 10⁻⁷ | Reject H₀ |

The executed notebook reported `Assumptions_OK = True` for all three tests under its diagnostic rules. Welch methods account for unequal variances; large sample sizes support approximate inference for bounded ratings and skewed order values. A reported p-value of zero reflects numerical underflow, not an exact probability of zero.

- Delayed orders have lower mean review scores in the analyzed sample.
- At least one analyzed product category has a different mean order value; the test does not identify individual differing pairs.
- Primary payment method is associated with grouped order outcomes in the analyzed sample.

These are statistical associations and differences, not evidence of causation. The EDA group means above use reviewed orders, whereas the inferential tests use restricted customer-level samples.

## 7. Interactive Streamlit dashboard

The dashboard reads from MySQL and supports purchase-date and customer-state filters. It contains six sections aligned with the GUVI brief:

| Section | Content |
| --- | --- |
| Business Overview | Delivered order value, total orders, unique customers, active sellers, AOV, average rating and monthly trend |
| Sales Analysis | Monthly revenue, category sales, top-selling products, sales by state |
| Customer Analysis | Geographic distribution, spending, repeat versus single-purchase customers, top customers |
| Seller & Product Analysis | Seller revenue and rankings, order counts, category/product performance, order-review rating proxies |
| Delivery Analysis | Average delivery time, signed delay, on-time versus delayed orders, state performance and delay-rating trend |
| Customer Experience | Review score distribution, ratings by category and ratings by delivery performance |

The SQL analysis includes SELECT, WHERE, ORDER BY, GROUP BY, HAVING, joins, subqueries, CTEs, window functions and aggregations. The Streamlit query module uses bound parameters for filter values.

## 8. Project structure

```text
Cart2Insights/
├── data/                       # Local only; excluded from Git
│   ├── raw/                     # Nine original CSVs
│   └── cleaned/                 # Ten cleaned CSVs
├── Documentation/
│   ├── business_insights.md
│   ├── [ER diagram and data dictionaries]
│   └── [validation and statistical reports]
├── notebook/
│   ├── 01_data_understanding.ipynb
│   ├── 02_data_quality_analysis.ipynb
│   ├── 03_data_cleaning.ipynb
│   ├── 04_sql_analysis.ipynb
│   ├── 05_feature_engineering.ipynb
│   ├── 06_eda.ipynb
│   └── 07_statistical_analysis.ipynb
├── sql/
│   ├── 01_create_tables.sql
│   ├── 02_feature_engineering.sql
│   └── 03_business_queries.sql
├── streamlit/
│   ├── app.py
│   ├── database.py
│   ├── queries.py
│   └── utils.py
├── screenshots/                 # Optional, sanitized dashboard screenshots
├── README.md
├── requirements.txt
└── .gitignore
```

Bracketed entries denote documentation categories rather than literal filenames. Verify the existing folder/file names locally; Windows folder names may use different capitalization.

## 9. Installation and execution

### Prerequisites

- A working Python environment (use the same Anaconda/VS Code environment that successfully ran the notebooks and dashboard; Python 3.11 or 3.12 is a reasonable choice for a new environment).
- A running local MySQL server with a user permitted to create tables and views for setup, and read them for dashboard use.
- The nine original CSV files provided through GUVI.

### Install Python dependencies

Open the Cart2Insights project folder in VS Code. Open a terminal in the activated project environment and run:

```powershell
python -m pip install -r requirements.txt
```

Select the same Python environment as the Jupyter notebook kernel. The requirements file lists project dependencies rather than a verified exact version lockfile. Preserve the versions in an already working environment when possible.

### Reproduce the database and analysis (fresh setup only)

1. Place the nine original CSV files in `data/raw/` with their original names.
2. Run notebooks `01_data_understanding.ipynb`, `02_data_quality_analysis.ipynb` and `03_data_cleaning.ipynb` in order. The cleaning notebook must export all ten cleaned CSVs.
3. In MySQL Workbench, create/select the project database:

   ```sql
   CREATE DATABASE IF NOT EXISTS cart2insights
   CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   USE cart2insights;
   ```

4. Run `sql/01_create_tables.sql` to create the ten tables and constraints. Use the saved project schema, including the derived ZIP lookup and composite keys. Run `04_sql_analysis.ipynb` to load the cleaned records into the empty tables and verify row counts. Enter your own MySQL credentials when prompted.
5. Run `05_feature_engineering.ipynb` to create the three views (or execute its saved `sql/02_feature_engineering.sql` for view creation). Run `06_eda.ipynb` and `07_statistical_analysis.ipynb` in order to reproduce the analysis.
6. The read-only `sql/03_business_queries.sql` can be executed in Workbench to inspect the dashboard business queries.

If the database is already populated and the dashboard works, do **not** recreate, drop, replace or reimport its tables. Start the dashboard directly.

### Launch Streamlit

From the project root:

```powershell
python -m streamlit run streamlit/app.py
```

Open `http://localhost:8501` in your browser. Enter your local MySQL connection information in the sidebar (default host `localhost`, port `3306`, database `cart2insights`, username `root` in the supplied application). The application requires a nonempty password. Navigate through the six sections and apply date/state filters. Keep the local server running while using the application.

## 10. Business recommendations

1. Monitor delivery delays and proactively notify customers when shipments are late.
2. Investigate cancellations and unavailable orders to improve fulfillment.
3. Test loyalty programs and repeat-purchase incentives to address limited observed repeat purchasing.
4. Tailor promotions and product strategies to category-level spending differences.
5. Investigate payment-related fulfillment differences before changing payment policies.
6. Review estimated delivery dates to improve the accuracy of customer expectations.

See [Business Insights & Recommendations](Documentation/business_insights.md) for the observation → interpretation → business impact analysis.

## 11. Limitations and reproducibility

- The analysis reflects the recorded observation period, not lifetime customer behavior or the current e-commerce market.
- Missing delivery dates, product categories and coordinates are retained; each metric uses its eligible records.
- Monetary metrics are gross transaction/item values, not profit or net seller payouts.
- Geographic lookup coordinates are approximate. State-level distributions can count a customer in more than one state.
- Statistical results are sample-specific; they cannot establish causation. Chi-square uses grouped outcomes, and ANOVA excludes multi-category orders and small groups.
- Numerical findings in this README are based on the executed notebook outputs supplied for this project. Dashboard values should be checked locally with the full date range and state filter set to All.
- Never commit raw/cleaned datasets, database passwords, connection secrets, SQL data dumps or sensitive notebook outputs. Retain safe aggregate reports, source code and documentation. Review staged files before pushing.

## 12. Conclusion

Cart2Insights integrates relational data, feature engineering, exploratory analysis, statistical testing and interactive visualizations into a single business analytics workflow. Its findings support better delivery performance, customer retention and targeted commercial decisions.

**Project reference:** GUVI, *Cart2Insights: Decoding E-Commerce Performance*, project brief (Steps 1–11 and Project Deliverables).
