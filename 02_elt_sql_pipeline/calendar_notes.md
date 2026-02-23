# Calendar Dimension — Configuration Notes

## Fiscal Year Configuration

The calendar uses a **July 1 fiscal year start** (common in corporate & government reporting).

| Calendar Month | Fiscal Month | Fiscal Year |
|---------------|-------------|-------------|
| Jan 2022 | 7 | FY2022 |
| Jun 2022 | 12 | FY2022 |
| Jul 2022 | 1 | FY2023 |
| Dec 2022 | 6 | FY2023 |

## Power BI Configuration

In Power BI model settings, set the date table:
```
Table.MarkAsDateTable(Dim_Calendar, "Full_Date")
```

For fiscal time intelligence, filter on `Fiscal_Year` and `Fiscal_Month` columns.

## ISO Week Numbers

The calendar includes ISO 8601 week numbers via `DATEPART(ISO_WEEK, ...)`.
Week 1 is the week containing the first Thursday of the year.
