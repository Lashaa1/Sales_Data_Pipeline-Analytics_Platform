# Data Model Documentation

## Star Schema Design

The data model follows a classic **Kimball star schema** optimized for Power BI's VertiPaq engine. One central fact table connects to four dimension tables via single-direction many-to-one relationships.

## Entity Relationship Diagram

```
                    ┌─────────────────────┐
                    │    Dim_Calendar      │
                    │─────────────────────│
                    │ PK  Date_Key        │
                    │     Full_Date ◄─────┤────┐
                    │     Year            │    │
                    │     Quarter         │    │
                    │     Month_Name      │    │
                    │     Fiscal_Year     │    │
                    │     Is_Weekend      │    │
                    └─────────────────────┘    │
                                               │
┌─────────────────────┐  ┌────────────────────┴────────────┐  ┌─────────────────────┐
│    Dim_Products     │  │          Fact_Sales              │  │   Dim_Customers     │
│─────────────────────│  │─────────────────────────────────│  │─────────────────────│
│ PK  Product_Key     │  │ PK  Sale_ID                     │  │ PK  Customer_Key    │
│     Product_ID ◄────┤──┤ FK  Order_Date → Calendar       │──┤►    Customer_ID     │
│     Product_Name    │  │ FK  Customer_ID → Customers     │  │     Customer_Name   │
│     Category        │  │ FK  Product_ID → Products       │  │     Segment         │
│     Sub_Category    │  │ FK  Region → Managers           │  │     Country / State │
└─────────────────────┘  │                                 │  │     Region          │
                         │     Order_ID                    │  └─────────────────────┘
                         │     Sales      (measure)        │
                         │     Quantity   (measure)        │
                         │     Discount   (measure)        │  ┌─────────────────────┐
                         │     Profit     (measure)        │  │   Dim_Managers      │
                         │     Revenue_Net (computed)       │  │─────────────────────│
                         │     Profit_Margin (computed)     │  │ PK  Manager_Key     │
                         └────────────────────┬────────────┘  │     Manager_Name    │
                                              │               │     Region ◄────────┤
                                              └───────────────┤                     │
                                                              └─────────────────────┘
```

## Table Specifications

### Fact_Sales (Grain: transaction line item)

| Column | Type | Source | Notes |
|--------|------|--------|-------|
| Sale_ID | INT (PK) | Auto-generated | Surrogate key |
| Order_ID | VARCHAR(20) | Raw data | Business key, not unique (multi-line orders) |
| Order_Date | DATE | Raw data | Links to Dim_Calendar |
| Ship_Date | DATE | Raw data | Nullable (pending shipments) |
| Ship_Mode | VARCHAR(30) | Raw data | Standard, Second Class, First Class, Same Day |
| Customer_ID | VARCHAR(20) | Raw data | Links to Dim_Customers |
| Product_ID | VARCHAR(20) | Raw data | Links to Dim_Products |
| Region | VARCHAR(20) | Raw data | Links to Dim_Managers |
| Sales | DECIMAL(12,2) | Raw data | Gross sales amount |
| Quantity | INT | Raw data | Units sold |
| Discount | DECIMAL(5,2) | Raw data | 0.00 to 1.00 |
| Profit | DECIMAL(12,2) | Raw data | Net profit (can be negative) |
| Revenue_Net | DECIMAL | Computed | Sales × (1 - Discount) |
| Profit_Margin | DECIMAL | Computed | Profit / Sales × 100 |

### Dim_Calendar (Grain: one day)

Covers full calendar years from data range. Supports YoY, QoQ, MoM time intelligence in DAX. Fiscal year starts July 1.

### Dim_Customers (Grain: one customer)

Deduplicated by Customer_ID. Latest address/segment retained (SCD Type 1). Segments: Consumer, Corporate, Home Office.

### Dim_Products (Grain: one product)

Three-level hierarchy: Category → Sub_Category → Product_Name. Enables drill-down from Technology → Phones → specific model.

### Dim_Managers (Grain: one manager)

Extracted from sales data. Maps managers to regions for territory performance analysis.

## Design Decisions

**Why Star Schema over Snowflake?** Power BI's VertiPaq engine is optimized for star schemas. Denormalized dimensions reduce joins and improve DAX calculation performance.

**Why SCD Type 1?** Source data is a single snapshot (Excel export). No historical tracking of dimension changes is needed. If the pipeline evolves to incremental loads, upgrade to SCD Type 2 for Dim_Customers.

**Why computed columns in Fact_Sales?** Revenue_Net and Profit_Margin are deterministic calculations that benefit from VertiPaq compression. Pre-computing avoids repeated DAX calculation overhead.

**Why fiscal year in Dim_Calendar?** Enables corporate reporting alignment. July 1 start is the most common US corporate fiscal year. Configurable by changing the CASE expression in `05_dim_calendar.sql`.
