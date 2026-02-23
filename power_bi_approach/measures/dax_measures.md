# DAX Measures Reference

## Revenue & Sales KPIs

```dax
// ── Core Revenue ──────────────────────────────────────────────────────
Total Revenue = 
    SUM(Fact_Sales[Sales])

Total Profit = 
    SUM(Fact_Sales[Profit])

Total Quantity = 
    SUM(Fact_Sales[Quantity])

Order Count = 
    DISTINCTCOUNT(Fact_Sales[Order_ID])

Average Order Value = 
    DIVIDE([Total Revenue], [Order Count], 0)

Profit Margin % = 
    DIVIDE([Total Profit], [Total Revenue], 0)
```

## Time Intelligence

```dax
// ── Year-over-Year ───────────────────────────────────────────────────
Revenue LY = 
    CALCULATE(
        [Total Revenue],
        SAMEPERIODLASTYEAR(Dim_Calendar[Full_Date])
    )

Revenue YoY % = 
    VAR _current = [Total Revenue]
    VAR _previous = [Revenue LY]
    RETURN DIVIDE(_current - _previous, _previous, 0)

Revenue YoY Delta = 
    [Total Revenue] - [Revenue LY]

// ── Month-over-Month ─────────────────────────────────────────────────
Revenue PM = 
    CALCULATE(
        [Total Revenue],
        DATEADD(Dim_Calendar[Full_Date], -1, MONTH)
    )

Revenue MoM % = 
    VAR _current = [Total Revenue]
    VAR _previous = [Revenue PM]
    RETURN DIVIDE(_current - _previous, _previous, 0)

// ── Running Totals ───────────────────────────────────────────────────
Revenue YTD = 
    TOTALYTD([Total Revenue], Dim_Calendar[Full_Date])

Revenue QTD = 
    TOTALQTD([Total Revenue], Dim_Calendar[Full_Date])

Revenue MTD = 
    TOTALMTD([Total Revenue], Dim_Calendar[Full_Date])

Cumulative Revenue = 
    CALCULATE(
        [Total Revenue],
        FILTER(
            ALL(Dim_Calendar[Full_Date]),
            Dim_Calendar[Full_Date] <= MAX(Dim_Calendar[Full_Date])
        )
    )
```

## Customer Analytics

```dax
// ── Customer Metrics ─────────────────────────────────────────────────
Customer Count = 
    DISTINCTCOUNT(Fact_Sales[Customer_ID])

Revenue per Customer = 
    DIVIDE([Total Revenue], [Customer Count], 0)

New Customers = 
    COUNTROWS(
        FILTER(
            VALUES(Fact_Sales[Customer_ID]),
            CALCULATE(
                MIN(Fact_Sales[Order_Date])
            ) >= MIN(Dim_Calendar[Full_Date])
        )
    )

Repeat Customer % = 
    VAR _repeat = COUNTROWS(
        FILTER(
            VALUES(Fact_Sales[Customer_ID]),
            CALCULATE(DISTINCTCOUNT(Fact_Sales[Order_ID])) > 1
        )
    )
    RETURN DIVIDE(_repeat, [Customer Count], 0)
```

## ABC Analysis

```dax
// ── Product ABC Classification ───────────────────────────────────────
Product Revenue Rank = 
    RANKX(ALL(Dim_Products[Product_Name]), [Total Revenue], , DESC, Dense)

Product Revenue Cumulative % = 
    VAR _total = CALCULATE([Total Revenue], ALL(Dim_Products))
    VAR _running = CALCULATE(
        [Total Revenue],
        FILTER(
            ALL(Dim_Products),
            [Product Revenue Rank] <= 
            CALCULATE([Product Revenue Rank], ALLEXCEPT(Dim_Products, Dim_Products[Product_Name]))
        )
    )
    RETURN DIVIDE(_running, _total, 0)

Product ABC Class = 
    SWITCH(
        TRUE(),
        [Product Revenue Cumulative %] <= 0.70, "A",
        [Product Revenue Cumulative %] <= 0.90, "B",
        "C"
    )

// ── Customer ABC Classification ──────────────────────────────────────
Customer Revenue Rank = 
    RANKX(ALL(Dim_Customers[Customer_Name]), [Total Revenue], , DESC, Dense)

Customer ABC Class = 
    VAR _cumPct = 
        VAR _total = CALCULATE([Total Revenue], ALL(Dim_Customers))
        VAR _running = CALCULATE(
            [Total Revenue],
            FILTER(ALL(Dim_Customers),
                RANKX(ALL(Dim_Customers[Customer_Name]), [Total Revenue], , DESC, Dense) 
                <= [Customer Revenue Rank]
            )
        )
        RETURN DIVIDE(_running, _total, 0)
    RETURN SWITCH(TRUE(), _cumPct <= 0.70, "A", _cumPct <= 0.90, "B", "C")
```

## Profitability Metrics

```dax
// ── Profitability ────────────────────────────────────────────────────
Avg Discount = 
    AVERAGE(Fact_Sales[Discount])

Discount Impact = 
    SUMX(Fact_Sales, Fact_Sales[Sales] * Fact_Sales[Discount])

Revenue After Discount = 
    [Total Revenue] - [Discount Impact]

Profit per Unit = 
    DIVIDE([Total Profit], [Total Quantity], 0)

// ── Loss Detection ───────────────────────────────────────────────────
Loss Orders = 
    CALCULATE(
        [Order Count],
        Fact_Sales[Profit] < 0
    )

Loss Order % = 
    DIVIDE([Loss Orders], [Order Count], 0)

Loss Amount = 
    CALCULATE(
        SUM(Fact_Sales[Profit]),
        Fact_Sales[Profit] < 0
    )
```

## Conditional Formatting Helpers

```dax
// ── KPI Indicators ───────────────────────────────────────────────────
YoY Indicator = 
    IF([Revenue YoY %] > 0, "▲", IF([Revenue YoY %] < 0, "▼", "●"))

Margin Health = 
    SWITCH(
        TRUE(),
        [Profit Margin %] >= 0.20, "Healthy",
        [Profit Margin %] >= 0.10, "Watch",
        "At Risk"
    )
```

## Relationship Configuration

| From Table | From Column | To Table | To Column | Cardinality | Cross Filter |
|------------|-------------|----------|-----------|-------------|--------------|
| Fact_Sales | Order_Date | Dim_Calendar | Full_Date | Many:1 | Single |
| Fact_Sales | Customer_ID | Dim_Customers | Customer_ID | Many:1 | Single |
| Fact_Sales | Product_ID | Dim_Products | Product_ID | Many:1 | Single |
| Fact_Sales | Region | Dim_Managers | Region | Many:1 | Single |
