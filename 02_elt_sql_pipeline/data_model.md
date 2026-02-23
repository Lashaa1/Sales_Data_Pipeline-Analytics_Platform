# Star Schema — Data Model

## Entity Relationship Diagram

```
                    ┌──────────────────┐
                    │   Dim_Calendar   │
                    │──────────────────│
                    │ Date_Key (PK)    │
                    │ Full_Date        │
                    │ Year             │
                    │ Quarter          │
                    │ Month_Num        │
                    │ Month_Name       │
                    │ Fiscal_Year      │
                    │ Is_Weekend       │
                    │ Year_Month       │
                    └────────┬─────────┘
                             │ 1:N
┌────────────────┐  ┌───────┴────────────────────┐  ┌─────────────────┐
│ Dim_Products   │  │        Fact_Sales           │  │  Dim_Customers  │
│────────────────│  │────────────────────────────│  │─────────────────│
│ Product_Key PK │  │ Sale_ID (PK)               │  │ Customer_Key PK │
│ Product_Category│ │ Order_ID                   │  │ Customer        │
│ Product_Subcat │  │ Order_Date ──── Dim_Calendar│  │ Customer_Segment│
│ Product ───────┼──│ Customer ──── Dim_Customers │──┤                 │
│                │  │ Product ───── Dim_Products  │  └─────────────────┘
└────────────────┘  │ Region ────── Dim_Managers  │
                    │ Priority                   │
                    │ Quantity                   │
                    │ Revenue                    │
                    │ Profit                     │
                    │ Shipping_Method            │
                    │ Shipping_Cost              │
┌────────────────┐  │ Product_Packaging          │
│ Dim_Managers   │  │ Revenue_Net (computed)     │
│────────────────│  │ Profit_Margin (computed)   │
│ Manager_Key PK │  │ Is_Profitable (computed)   │
│ Region ────────┼──│                            │
│ Manager        │  └────────────────────────────┘
└────────────────┘
```

## Design Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Schema type | Star (not Snowflake) | VertiPaq compression, simpler DAX |
| SCD Type | Type 1 (overwrite) | Source is a snapshot, no history tracking |
| Computed columns | In Fact table | Revenue_Net, Profit_Margin pre-calculated for VertiPaq |
| Calendar grain | Daily (full year) | Covers all 2022 dates, supports time intelligence |
| Fiscal year | July 1 start | Corporate reporting standard |
| Manager dim | Region as business key | 1:1 relationship Region → Manager |

## Relationship Summary

| From | To | Cardinality | Join Key |
|------|----|-------------|----------|
| Fact_Sales | Dim_Calendar | N:1 | Order_Date = Full_Date |
| Fact_Sales | Dim_Products | N:1 | Product = Product |
| Fact_Sales | Dim_Customers | N:1 | Customer = Customer |
| Fact_Sales | Dim_Managers | N:1 | Region = Region |
