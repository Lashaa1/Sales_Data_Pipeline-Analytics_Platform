# Calendar Dimension — Design Notes

## Why a Dedicated Calendar Table?

Power BI's time intelligence functions (SAMEPERIODLASTYEAR, TOTALYTD, DATEADD) require a contiguous date column marked as a Date Table. Relying on Fact_Sales[Order_Date] directly fails because not every date has a transaction, breaking YoY and running total calculations.

## Date Range Strategy

The calendar spans **full calendar years** from the earliest to latest dates in the source data. This ensures:

- **YoY comparisons** work for January of the first year (requires the previous December)
- **Fiscal year calculations** have complete boundaries
- **No gaps** in the date axis for time series charts

## Fiscal Year Configuration

| Setting | Value | Rationale |
|---------|-------|-----------|
| **Fiscal year start** | July 1 | Common US corporate calendar |
| **FY labeling** | End year (FY ending June 2024 = FY2024) | Standard convention |
| **Fiscal quarters** | FQ1 = Jul-Sep, FQ2 = Oct-Dec, FQ3 = Jan-Mar, FQ4 = Apr-Jun | Sequential |

To change the fiscal year start month, modify the `CASE` expression in `05_dim_calendar.sql`.

## ISO Week Numbers

Uses `DATEPART(ISO_WEEK, dt)` for international compatibility. ISO weeks start on Monday and the first week of the year contains the first Thursday.

## Power BI Configuration

After loading Dim_Calendar, mark it as a Date Table in Power BI:

1. Select the Dim_Calendar table in the model view
2. Go to **Table Tools → Mark as Date Table**
3. Select `Full_Date` as the date column
4. Validate — Power BI will confirm the table meets requirements

This enables all DATEADD, SAMEPERIOD, and TOTAL* functions in DAX.
