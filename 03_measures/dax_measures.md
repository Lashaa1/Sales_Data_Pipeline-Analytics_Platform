# DAX Measures Library

> 30+ production measures for Power BI. All column references use English names
> matching the translated `source_database.xlsx`.

## Table & Column Reference

| Table | Key Columns |
|-------|------------|
| `Fact_Sales` | Sale_ID, Order_ID, Order_Date, Priority, Quantity, Revenue, Profit, Shipping_Method, Shipping_Cost, Customer, Region, Product, Product_Packaging, Revenue_Net, Profit_Margin, Is_Profitable |
| `Dim_Calendar` | Date_Key, Full_Date, Year, Quarter, Month_Num, Month_Name, Fiscal_Year |
| `Dim_Products` | Product_Key, Product_Category, Product_Subcategory, Product |
| `Dim_Customers` | Customer_Key, Customer, Customer_Segment |
| `Dim_Managers` | Manager_Key, Region, Manager |

---

## 1. Revenue & Core KPIs

```dax
Total Revenue =
SUM(Fact_Sales[Revenue])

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

Total Shipping Cost =
SUM(Fact_Sales[Shipping_Cost])

Revenue Net =
[Total Revenue] - [Total Shipping Cost]
```

## 2. Time Intelligence

```dax
Revenue LY =
CALCULATE(
    [Total Revenue],
    SAMEPERIODLASTYEAR(Dim_Calendar[Full_Date])
)

Revenue PM =
CALCULATE(
    [Total Revenue],
    DATEADD(Dim_Calendar[Full_Date], -1, MONTH)
)

YoY % =
VAR _ly = [Revenue LY]
RETURN DIVIDE([Total Revenue] - _ly, _ly, 0)

MoM % =
VAR _pm = [Revenue PM]
RETURN DIVIDE([Total Revenue] - _pm, _pm, 0)

YTD Revenue =
CALCULATE(
    [Total Revenue],
    DATESYTD(Dim_Calendar[Full_Date])
)

QTD Revenue =
CALCULATE(
    [Total Revenue],
    DATESQTD(Dim_Calendar[Full_Date])
)

MTD Revenue =
CALCULATE(
    [Total Revenue],
    DATESMTD(Dim_Calendar[Full_Date])
)

Cumulative Revenue =
CALCULATE(
    [Total Revenue],
    FILTER(
        ALL(Dim_Calendar[Full_Date]),
        Dim_Calendar[Full_Date] <= MAX(Dim_Calendar[Full_Date])
    )
)
```

## 3. Customer Analytics

```dax
Customer Count =
DISTINCTCOUNT(Fact_Sales[Customer])

Revenue Per Customer =
DIVIDE([Total Revenue], [Customer Count], 0)

New Customers =
VAR _currentDates = VALUES(Dim_Calendar[Full_Date])
VAR _minDate = MIN(Dim_Calendar[Full_Date])
RETURN
COUNTROWS(
    FILTER(
        VALUES(Fact_Sales[Customer]),
        CALCULATE(
            MIN(Fact_Sales[Order_Date]),
            ALL(Dim_Calendar)
        ) >= _minDate
    )
)

Repeat Customer % =
VAR _total = [Customer Count]
VAR _repeat =
    COUNTROWS(
        FILTER(
            VALUES(Fact_Sales[Customer]),
            CALCULATE(DISTINCTCOUNT(Fact_Sales[Order_ID])) > 1
        )
    )
RETURN DIVIDE(_repeat, _total, 0)
```

## 4. ABC Classification

```dax
Product Revenue Rank =
RANKX(
    ALL(Dim_Products[Product]),
    [Total Revenue], , DESC, Dense
)

Product Cumulative % =
VAR _currentRev = [Total Revenue]
VAR _rank = [Product Revenue Rank]
VAR _cumulativeRev =
    CALCULATE(
        [Total Revenue],
        FILTER(
            ALL(Dim_Products[Product]),
            RANKX(ALL(Dim_Products[Product]), [Total Revenue], , DESC, Dense) <= _rank
        )
    )
VAR _totalRev = CALCULATE([Total Revenue], ALL(Dim_Products[Product]))
RETURN DIVIDE(_cumulativeRev, _totalRev, 0)

ABC Product Class =
SWITCH(
    TRUE(),
    [Product Cumulative %] <= 0.70, "A",
    [Product Cumulative %] <= 0.90, "B",
    "C"
)

Customer Revenue Rank =
RANKX(
    ALL(Dim_Customers[Customer]),
    [Total Revenue], , DESC, Dense
)

Customer Cumulative % =
VAR _rank = [Customer Revenue Rank]
VAR _cumulativeRev =
    CALCULATE(
        [Total Revenue],
        FILTER(
            ALL(Dim_Customers[Customer]),
            RANKX(ALL(Dim_Customers[Customer]), [Total Revenue], , DESC, Dense) <= _rank
        )
    )
VAR _totalRev = CALCULATE([Total Revenue], ALL(Dim_Customers[Customer]))
RETURN DIVIDE(_cumulativeRev, _totalRev, 0)

ABC Customer Class =
SWITCH(
    TRUE(),
    [Customer Cumulative %] <= 0.70, "A",
    [Customer Cumulative %] <= 0.90, "B",
    "C"
)
```

## 5. Profitability Analysis

```dax
Profitable Orders =
CALCULATE(
    [Order Count],
    Fact_Sales[Profit] > 0
)

Unprofitable Orders =
CALCULATE(
    [Order Count],
    Fact_Sales[Profit] <= 0
)

Loss Amount =
CALCULATE(
    SUM(Fact_Sales[Profit]),
    Fact_Sales[Profit] < 0
)

Profit Per Unit =
DIVIDE([Total Profit], [Total Quantity], 0)

Profitability Index =
DIVIDE([Total Profit], [Total Shipping Cost], 0)
```

## 6. Formatting & Indicators

```dax
YoY Indicator =
VAR _yoy = [YoY %]
RETURN
IF(_yoy > 0, "▲ " & FORMAT(_yoy, "0.0%"),
IF(_yoy < 0, "▼ " & FORMAT(_yoy, "0.0%"),
"— 0.0%"))

Margin Health =
SWITCH(
    TRUE(),
    [Profit Margin %] >= 0.20, "Healthy",
    [Profit Margin %] >= 0.10, "Watch",
    "At Risk"
)

Margin Color =
SWITCH(
    [Margin Health],
    "Healthy", "#2e7d32",
    "Watch",   "#f57f17",
    "#c62828"
)
```

## 7. Segment Revenue Share

```dax
Segment Revenue Share =
DIVIDE(
    [Total Revenue],
    CALCULATE([Total Revenue], ALL(Dim_Customers[Customer_Segment])),
    0
)

Category Revenue Share =
DIVIDE(
    [Total Revenue],
    CALCULATE([Total Revenue], ALL(Dim_Products[Product_Category])),
    0
)

Region Revenue Share =
DIVIDE(
    [Total Revenue],
    CALCULATE([Total Revenue], ALL(Dim_Managers[Region])),
    0
)
```
