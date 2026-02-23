# Power BI Approach — Working with Power BI

> **Original implementation**: Power Query M + DAX + SQL Server + Power BI Desktop  
> This approach uses the Power BI `.pbix` file directly for interactive analytics.

---

## Overview

This is the **Power BI-native approach** — the original implementation built in Power BI Desktop. All data transformations are performed through Power Query M, and business logic is expressed via DAX measures. The SQL scripts document the star schema design and can be executed on SQL Server for a standalone data warehouse.

## Files

| File | Purpose |
|------|---------|
| `Sales_Analytics.pbix` | **Power BI dashboard** — open in Power BI Desktop to explore |
| `elt_sql_pipeline/01_fact_sales.sql` | Fact table creation with staging, transforms, indexes |
| `elt_sql_pipeline/02_dim_managers.sql` | Manager-region dimension |
| `elt_sql_pipeline/03_dim_customers.sql` | Customer dimension with ROW_NUMBER deduplication |
| `elt_sql_pipeline/04_dim_products.sql` | Product hierarchy dimension |
| `elt_sql_pipeline/05_dim_calendar.sql` | Calendar dimension with recursive CTE |
| `elt_sql_pipeline/data_model.md` | Star schema ER diagram and design documentation |
| `elt_sql_pipeline/calendar_notes.md` | Calendar dimension design decisions |
| `measures/dax_measures.md` | All DAX measures: KPIs, Time Intelligence, ABC, Profitability |

## How to Use

### Option A: Power BI Desktop (Recommended)

1. Open `Sales_Analytics.pbix` in Power BI Desktop
2. The dashboard is ready — all data, measures, and visuals are embedded
3. Use slicers, drill-downs, and cross-filtering to explore

### Option B: SQL Server + Power BI

1. Execute SQL scripts in order (`01_fact_sales.sql` → `05_dim_calendar.sql`)
2. Import data from Excel source into `Staging_Sales`
3. Connect Power BI to your SQL Server instance
4. Apply DAX measures from `measures/dax_measures.md`

## Star Schema (SQL Server)

```
Dim_Calendar ──┐
               │ 1:M
Dim_Products ──┤── Fact_Sales ──┤── Dim_Customers
               │                │
Dim_Managers ──┘                │ 1:M
```

## DAX Measure Groups

| Group | Measures | Key Examples |
|-------|----------|-------------|
| Revenue & KPIs | 6 | Total Revenue, Profit Margin %, Avg Order Value |
| Time Intelligence | 8 | YoY %, MoM %, YTD, QTD, Cumulative Revenue |
| Customer Analytics | 4 | Customer Count, New Customers, Repeat % |
| ABC Classification | 4 | Revenue Rank, Cumulative %, ABC Class |
| Profitability | 6 | Loss Orders, Discount Impact, Profit per Unit |
| Formatting | 2 | YoY Indicator (▲/▼), Margin Health |

## Tech Stack

- **Power BI Desktop** — visualization, data model, DAX
- **Power Query M** — data ingestion and transformation
- **SQL Server** — optional backend for star schema
- **DAX** — 30+ business measures
