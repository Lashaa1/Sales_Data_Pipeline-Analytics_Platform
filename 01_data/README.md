# Source Data Layer

## Source File

**`source_database.xlsx`** — English column names throughout.

Place the file in this directory before running the pipeline.

## Sheet Reference

| Sheet | Rows | Purpose | Key Columns |
|-------|------|---------|-------------|
| `Sales` | 730 | Transaction data | Order_ID, Priority, Quantity, Revenue, Shipping_Method, Profit, Customer, Region, Product, Product_Packaging |
| `Ref_Shipping_Cost` | 2 | Shipping cost lookup | Shipping_Method, Shipping_Cost |
| `Ref_Order_Dates` | 571 | Order date mapping | Order_ID, Order_Date |
| `Ref_Products` | 445 | Product hierarchy | Product_Category, Product_Subcategory, Product |
| `Ref_Customers` | 192 | Customer segments | Customer, Customer_Segment |
| `Ref_Managers` | 6 | Manager-region map | Region, Manager |

## Data Profile

- **Period**: January 1 — April 29, 2022
- **Revenue**: $1,103,256.31 total
- **Profit**: $253,784.61 total (23.0% margin)
- **Regions**: Atlantic, Northwest Territories, Nunavut, Ontario, Prarie, West
- **Categories**: Office Supplies, Technology, Furniture
- **Segments**: Consumer, Corporate, Home Office, Small Business
- **Shipping**: Express Air ($10), Regular Air ($5)
- **Managers**: 6 (Petrov Ivan, Ivanov Petr, Semeykin Vladislav, Meringold Vanessa, Krestyanin Archibald, Konyukhov Dobromir)

## Quality Notes

- Revenue and Profit stored as numeric (cleaned from locale-specific formatting)
- Manager names transliterated from Russian to Latin characters
- Product names contain ™ and ® symbols (cleaned from encoding artifacts)
- No NULL values in required fields after cleaning
