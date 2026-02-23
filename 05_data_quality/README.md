# Data Quality Framework

## Overview

The validation suite runs **16 automated checks** across 5 categories after each pipeline refresh.

## Check Categories

| # | Category | Checks | Purpose |
|---|----------|--------|---------|
| 1 | Completeness | 5 | No NULLs in Order_ID, Order_Date, Customer, Product, Revenue |
| 2 | Referential Integrity | 3 | Every FK resolves to its dimension |
| 3 | Reasonableness | 4 | Revenue ≥ 0, Quantity ≥ 1, Shipping ≥ 0, Dates in 2022 |
| 4 | Uniqueness | 3 | No duplicate keys in dimensions |
| 5 | Pipeline Summary | 1 | Row counts and last refresh timestamp |

## Expected Results

All checks should return `Failures = 0`. Any non-zero result requires investigation.

## Usage

```sql
-- Run full suite after pipeline refresh
-- Execute: 05_data_quality/validation_suite.sql
-- Review output for any failures > 0
```

## Integration with Power BI

The validation results can be imported into a Power BI "Data Health" page to show pipeline status at a glance.
