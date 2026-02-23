# Sales Data Pipeline — Analytics Platform

> **Production-grade ELT pipeline**: Excel → Star Schema → 30+ DAX Measures → Power BI  
> Complete with 16 automated data quality checks and 53 unit tests.

---

## Dashboard Preview

![Hero Dashboard](docs/images/hero_dashboard.png)

<details>
<summary>📊 Power BI Dashboard (original)</summary>

![Power BI Dashboard](docs/images/dashboard_translated.png)

</details>

---

## Two Approaches — One Pipeline

This project provides **two complete implementations** of the same analytics pipeline:

| | Method 1: Translated Pipeline | Method 2: Power BI Approach |
|---|---|---|
| **Location** | Root folders (`02_elt_sql_pipeline/`, `03_measures/`) | `power_bi_approach/` |
| **Column Names** | English (Revenue, Customer, Product) | Standard (Sales, Customer_ID, Product_ID) |
| **Source Data** | `01_data/source_database.xlsx` (translated) | Original Excel via Power Query |
| **SQL Scripts** | 5 scripts with English columns | 5 scripts with standard Superstore columns |
| **DAX Measures** | 30+ measures (English references) | 30+ measures (standard references) |
| **Validation** | 16 SQL checks + 53 Python tests | Power BI built-in validation |
| **Dashboard** | HTML/PNG preview | **`Sales_Analytics.pbix`** (interactive) |
| **Best For** | Code review, CI/CD, automation | Interactive exploration in Power BI Desktop |

---

## Architecture

```
┌──────────┐    ┌─────────────┐    ┌──────────────┐    ┌─────────────┐    ┌──────────┐
│  Excel   │───▶│ Power Query │───▶│ SQL Pipeline │───▶│ DAX Measures│───▶│ Power BI │
│ 6 sheets │    │ Clean/Type  │    │ Star Schema  │    │  30+ KPIs   │    │ 5 pages  │
│ 730 rows │    │ Join/Enrich │    │ 5 scripts    │    │ 7 groups    │    │          │
└──────────┘    └─────────────┘    └──────────────┘    └─────────────┘    └──────────┘
                                          │                                     │
                                   ┌──────▼──────┐                      ┌──────▼──────┐
                                   │   Quality   │                      │  53 Python  │
                                   │  16 checks  │                      │   tests ✓   │
                                   └─────────────┘                      └─────────────┘
```

**[▶ Interactive Architecture Diagram](docs/architecture.html)**

---

## Method 1: Translated Pipeline (Primary)

### Key Metrics (verified by automated tests)

| Metric | Value | Status |
|--------|-------|--------|
| Total Revenue | $1,103,256.31 | ✅ |
| Total Profit | $253,784.61 | ✅ |
| Profit Margin | 23.0% | ✅ |
| Orders | 571 unique | ✅ |
| Customers | 173 unique | ✅ |
| Avg Order Value | $1,932.15 | ✅ |
| Pipeline Tests | 53/53 passed | ✅ |
| Quality Checks | 16/16 passed | ✅ |

### ELT Pipeline

Six SQL scripts execute in order to transform raw data into an analytics-ready star schema:

| # | Script | Purpose | Key Transformations |
|---|--------|---------|-------------------|
| 01 | `01_fact_sales.sql` | Central fact table | Staging → typed columns, NULL handling, computed fields, indexes |
| 02 | `02_dim_managers.sql` | Manager dimension | Extract unique manager-region pairs, handle unassigned |
| 03 | `03_dim_customers.sql` | Customer dimension | ROW_NUMBER dedup, SCD Type 1 |
| 04 | `04_dim_products.sql` | Product dimension | Deduplicate, standardize category hierarchy |
| 05 | `05_dim_calendar.sql` | Date dimension | Full-year range with recursive CTE, fiscal calendar, ISO weeks |
| 06 | `validation_suite.sql` | Data quality | 16 checks: completeness, referential, range, uniqueness |

Each script is **idempotent** — safe to re-run with `DROP TABLE IF EXISTS` guards.

### Star Schema

```
                    ┌──────────────────┐
                    │   Dim_Calendar   │
                    │──────────────────│
                    │ Date_Key (PK)    │
                    │ Full_Date        │
                    │ Year / Quarter   │
                    │ Fiscal_Year      │
                    └────────┬─────────┘
                             │
┌────────────────┐  ┌───────┴──────────────────┐  ┌─────────────────┐
│ Dim_Products   │  │      ⭐ Fact_Sales       │  │ Dim_Customers   │
│────────────────│  │──────────────────────────│  │─────────────────│
│ Product_Key    │  │ Sale_ID (PK)             │  │ Customer_Key    │
│ Product_Cat    │──│ Revenue · Profit         │──│ Customer        │
│ Product_Subcat │  │ Quantity · Priority      │  │ Customer_Segment│
│ Product        │  │ Shipping_Method/Cost     │  └─────────────────┘
└────────────────┘  │ Revenue_Net (computed)   │
                    │ Profit_Margin (computed)  │
┌────────────────┐  │ Is_Profitable (computed)  │
│ Dim_Managers   │──│                          │
│────────────────│  └──────────────────────────┘
│ Manager_Key    │
│ Region         │
│ Manager        │
└────────────────┘
```

### DAX Measures (30+ measures in 7 groups)

| Group | Measures | Examples |
|-------|----------|---------|
| Revenue & Core KPIs | 8 | Total Revenue, Total Profit, Avg Order Value, Profit Margin % |
| Time Intelligence | 8 | YoY %, MoM %, YTD/QTD/MTD Revenue, Cumulative Revenue |
| Customer Analytics | 4 | Customer Count, Revenue Per Customer, New Customers, Repeat % |
| ABC Classification | 6 | Product/Customer Revenue Rank, Cumulative %, ABC Class |
| Profitability | 5 | Profitable/Unprofitable Orders, Loss Amount, Profit Per Unit |
| Formatting | 3 | YoY Indicator, Margin Health, Margin Color |
| Revenue Shares | 3 | Segment/Category/Region Revenue Share |

### Test Suite (53 tests, 8 groups)

```
tests/test_pipeline.py
├── TestExtraction (7)        — Column names, row counts, no Russian text
├── TestDataQuality (16)      — Mirrors validation_suite.sql checks
├── TestCoreMeasures (7)      — Revenue, Profit, Margin, AOV
├── TestSegmentMeasures (5)   — Corporate share, categories, margins
├── TestABCClassification (2) — Customer class counts & revenue shares
├── TestTimeIntelligence (5)  — Monthly revenue, peak month, cumulative
├── TestProfitability (6)     — Loss analysis, manager performance
└── TestStarSchema (5)        — FK integrity, calendar coverage
```

Run tests:
```bash
pip install pandas openpyxl pytest
python -m pytest tests/ -v
```

### Data Quality (16 automated checks)

| Category | Checks | What It Validates |
|----------|--------|------------------|
| Completeness | 5 | No NULLs in Order_ID, Date, Customer, Product, Revenue |
| Referential Integrity | 3 | Every FK in Fact resolves to its dimension |
| Reasonableness | 4 | Revenue ≥ 0, Quantity ≥ 1, Shipping ≥ 0, Dates in 2022 |
| Uniqueness | 3 | No duplicate keys in any dimension table |
| Freshness | 1 | Pipeline summary with row counts and last load timestamp |

---

## Method 2: Power BI Approach

> **📂 Location**: [`power_bi_approach/`](power_bi_approach/)

This is the **original Power BI-native implementation** — all transformations performed in Power Query M, business logic in DAX measures, and the interactive dashboard packaged as a `.pbix` file.

### Quick Start

1. Open `power_bi_approach/Sales_Analytics.pbix` in **Power BI Desktop**
2. The dashboard is ready — all data, measures, and visuals are embedded
3. Use slicers, drill-downs, and cross-filtering to explore

### What's Included

| File | Description |
|------|-------------|
| **`Sales_Analytics.pbix`** | Interactive Power BI dashboard (2.5 MB) |
| `elt_sql_pipeline/01_fact_sales.sql` | Fact table: staging, transforms, computed columns |
| `elt_sql_pipeline/02_dim_managers.sql` | Manager-region dimension with SCD Type 1 |
| `elt_sql_pipeline/03_dim_customers.sql` | Customer dimension with ROW_NUMBER dedup |
| `elt_sql_pipeline/04_dim_products.sql` | Product hierarchy: Category → Subcategory → Product |
| `elt_sql_pipeline/05_dim_calendar.sql` | Calendar dimension with recursive CTE, fiscal year |
| `elt_sql_pipeline/data_model.md` | Star schema ER diagram and design documentation |
| `measures/dax_measures.md` | All DAX measures: KPIs, Time Intelligence, ABC, Profitability |

### SQL Server Setup (Optional)

If running the SQL scripts on SQL Server directly:

```sql
-- Execute in sequence:
-- 01_fact_sales.sql      → Creates Staging_Sales + Fact_Sales
-- 02_dim_managers.sql    → Creates Dim_Managers
-- 03_dim_customers.sql   → Creates Dim_Customers
-- 04_dim_products.sql    → Creates Dim_Products
-- 05_dim_calendar.sql    → Creates Dim_Calendar (auto-generates date range)
```

Then connect Power BI Desktop to your SQL Server instance and apply the DAX measures.

---

## Project Structure

```
Sales_Data_Pipeline-Analytics_Platform/
│
├── 01_data/
│   ├── README.md                          # Source data documentation
│   └── source_database.xlsx               # 6-sheet Excel (English columns)
│
├── 02_elt_sql_pipeline/                   # ── Method 1: Translated SQL ──
│   ├── 01_fact_sales.sql                  # Fact table (English columns)
│   ├── 02_dim_managers.sql                # Manager-region dimension
│   ├── 03_dim_customers.sql               # Customer segment dimension
│   ├── 04_dim_products.sql                # Product hierarchy dimension
│   ├── 05_dim_calendar.sql                # Calendar with fiscal year
│   ├── data_model.md                      # Star schema documentation
│   └── calendar_notes.md                  # Calendar design decisions
│
├── 03_measures/
│   └── dax_measures.md                    # 30+ DAX measures (English)
│
├── 04_analytics_and_viz/
│   └── market_analysis.md                 # Business insights & recommendations
│
├── 05_data_quality/
│   ├── validation_suite.sql               # 16 automated checks
│   └── README.md                          # Quality framework docs
│
├── power_bi_approach/                     # ── Method 2: Power BI Native ──
│   ├── README.md                          # Power BI approach documentation
│   ├── Sales_Analytics.pbix               # ⭐ Interactive Power BI dashboard
│   ├── elt_sql_pipeline/
│   │   ├── 01_fact_sales.sql              # Fact table (standard columns)
│   │   ├── 02_dim_managers.sql            # Manager dimension
│   │   ├── 03_dim_customers.sql           # Customer dimension
│   │   ├── 04_dim_products.sql            # Product dimension
│   │   ├── 05_dim_calendar.sql            # Calendar dimension
│   │   ├── data_model.md                  # Data model documentation
│   │   └── calendar_notes.md              # Calendar notes
│   └── measures/
│       └── dax_measures.md                # DAX measures (standard refs)
│
├── docs/
│   ├── architecture.html                  # Interactive pipeline diagram
│   └── images/
│       ├── hero_dashboard.png             # Dark theme dashboard
│       └── dashboard_translated.png       # Power BI style dashboard
│
├── tests/
│   └── test_pipeline.py                   # 53 automated tests
│
├── .gitignore
├── LICENSE
└── README.md                              ← you are here
```

## Source Data

| Sheet | Rows | Key Columns |
|-------|------|-------------|
| Sales | 730 | Order_ID, Priority, Quantity, Revenue, Profit, Customer, Region, Product |
| Ref_Shipping_Cost | 2 | Shipping_Method, Shipping_Cost |
| Ref_Order_Dates | 571 | Order_ID, Order_Date |
| Ref_Products | 445 | Product_Category, Product_Subcategory, Product |
| Ref_Customers | 192 | Customer, Customer_Segment |
| Ref_Managers | 6 | Region, Manager |

**Period**: Jan–Apr 2022 · **Categories**: Office Supplies, Technology, Furniture  
**Segments**: Corporate (71%), Consumer (18%), Home Office (7%), Small Business (4%)

## Tech Stack

| Layer | Technology | Purpose |
|-------|-----------|---------|
| **Extract** | Excel, Power Query M | Data ingestion from multi-sheet workbook |
| **Transform** | SQL, Power Query M | Type normalization, deduplication, cleaning |
| **Model** | SQL (DDL) | Star schema with surrogate keys and computed columns |
| **Measure** | DAX | 30+ measures: KPIs, time intelligence, ABC classification |
| **Visualize** | Power BI Desktop | Interactive dashboard with drill-down and cross-filtering |
| **Quality** | SQL, Python (pytest) | 16 SQL checks + 53 automated Python tests |

## Design Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Schema pattern | Star (not snowflake) | Power BI VertiPaq optimized for star; fewer joins |
| SCD strategy | Type 1 (overwrite) | Source is single snapshot; no historical tracking needed |
| Calendar generation | Recursive CTE | Full-year coverage for YoY; fiscal year support |
| Computed columns | In Fact_Sales | VertiPaq compression benefit; avoid runtime DAX overhead |
| Quality checks | Post-load SQL + pytest | Database-native + CI/CD-ready validation |
| Idempotent scripts | DROP IF EXISTS | Safe re-execution; supports iterative development |
| Two approaches | Translated + Power BI | Maximum flexibility for different workflows |

## Roadmap

- [ ] Automate pipeline execution with Apache Airflow
- [ ] Add incremental load support (SCD Type 2 for Dim_Customers)
- [ ] Integrate additional data sources (CRM, ERP)
- [ ] Migrate to cloud data warehouse (Azure Synapse / Snowflake)
- [ ] Add Python-based data profiling with Great Expectations

## License

[MIT](LICENSE) — Lasha Amashukeli · [lasha_amashukeli@yahoo.fr](mailto:lasha_amashukeli@yahoo.fr)
