-- ============================================================================
-- FACT_SALES — Central fact table at transaction grain
-- ============================================================================
-- Source:       Sales sheet (source_database.xlsx)
-- Grain:        One row per line item
-- Schedule:     After Power Query refresh
-- Dependencies: None (first in pipeline)
-- Idempotent:   YES (DROP IF EXISTS + full reload)
--
-- Source Columns (English):
--   Order_ID, Priority, Quantity, Revenue, Shipping_Method,
--   Profit, Customer, Region, Product, Product_Packaging
--
-- Transformations:
--   1. Stage raw import into Staging_Sales
--   2. Cast data types (Revenue/Profit → DECIMAL, Quantity → INT)
--   3. NULL handling with COALESCE
--   4. Computed columns: Revenue_Net, Profit_Margin, Discount_Amount
--   5. FK indexes for star schema joins
-- ============================================================================

-- ── Stage 1: Raw import from Power Query ────────────────────────────────────
DROP TABLE IF EXISTS Staging_Sales;
CREATE TABLE Staging_Sales (
    Order_ID            INT,
    Priority            NVARCHAR(20),
    Quantity            INT,
    Revenue             DECIMAL(12,2),
    Shipping_Method     NVARCHAR(30),
    Profit              DECIMAL(12,2),
    Customer            NVARCHAR(100),
    Region              NVARCHAR(50),
    Product             NVARCHAR(255),
    Product_Packaging   NVARCHAR(30)
);

-- >> Power Query loads data into Staging_Sales here <<

-- ── Stage 2: Build Fact Table ───────────────────────────────────────────────
DROP TABLE IF EXISTS Fact_Sales;
CREATE TABLE Fact_Sales (
    Sale_ID             INT IDENTITY(1,1) PRIMARY KEY,
    Order_ID            INT             NOT NULL,
    Order_Date          DATE            NULL,       -- joined from Ref_Order_Dates
    Priority            NVARCHAR(20)    NOT NULL DEFAULT 'Not Specified',
    Quantity            INT             NOT NULL DEFAULT 1,
    Revenue             DECIMAL(12,2)   NOT NULL DEFAULT 0,
    Profit              DECIMAL(12,2)   NOT NULL DEFAULT 0,
    Shipping_Method     NVARCHAR(30)    NOT NULL DEFAULT 'Regular Air',
    Shipping_Cost       DECIMAL(8,2)    NOT NULL DEFAULT 0,
    Customer            NVARCHAR(100)   NOT NULL,
    Region              NVARCHAR(50)    NOT NULL,
    Product             NVARCHAR(255)   NOT NULL,
    Product_Packaging   NVARCHAR(30)    NOT NULL DEFAULT 'Small Box',

    -- Computed columns (materialized for VertiPaq compression)
    Revenue_Net         AS (Revenue - Shipping_Cost) PERSISTED,
    Profit_Margin       AS (CASE WHEN Revenue > 0
                                THEN CAST(Profit * 100.0 / Revenue AS DECIMAL(5,2))
                                ELSE 0 END) PERSISTED,
    Is_Profitable       AS (CASE WHEN Profit > 0 THEN 1 ELSE 0 END) PERSISTED
);

-- ── Stage 3: Transform & Load ───────────────────────────────────────────────
INSERT INTO Fact_Sales (
    Order_ID, Priority, Quantity, Revenue, Profit,
    Shipping_Method, Customer, Region, Product, Product_Packaging
)
SELECT
    s.Order_ID,
    COALESCE(NULLIF(LTRIM(RTRIM(s.Priority)), ''), 'Not Specified'),
    COALESCE(s.Quantity, 1),
    COALESCE(s.Revenue, 0),
    COALESCE(s.Profit, 0),
    COALESCE(NULLIF(LTRIM(RTRIM(s.Shipping_Method)), ''), 'Regular Air'),
    LTRIM(RTRIM(s.Customer)),
    LTRIM(RTRIM(s.Region)),
    LTRIM(RTRIM(s.Product)),
    COALESCE(NULLIF(LTRIM(RTRIM(s.Product_Packaging)), ''), 'Small Box')
FROM Staging_Sales s
WHERE s.Order_ID IS NOT NULL
  AND s.Customer IS NOT NULL
  AND s.Product IS NOT NULL;

-- ── Stage 4: Enrich with date & shipping cost ───────────────────────────────
-- Join Order_Date from Ref_Order_Dates
UPDATE f
SET f.Order_Date = d.Order_Date
FROM Fact_Sales f
INNER JOIN Ref_Order_Dates d ON f.Order_ID = d.Order_ID;

-- Join Shipping_Cost from Ref_Shipping_Cost
UPDATE f
SET f.Shipping_Cost = sc.Shipping_Cost
FROM Fact_Sales f
INNER JOIN Ref_Shipping_Cost sc ON f.Shipping_Method = sc.Shipping_Method;

-- ── Stage 5: Indexes ────────────────────────────────────────────────────────
CREATE INDEX IX_Fact_Sales_Order_ID   ON Fact_Sales (Order_ID);
CREATE INDEX IX_Fact_Sales_OrderDate  ON Fact_Sales (Order_Date);
CREATE INDEX IX_Fact_Sales_Customer   ON Fact_Sales (Customer);
CREATE INDEX IX_Fact_Sales_Product    ON Fact_Sales (Product);
CREATE INDEX IX_Fact_Sales_Region     ON Fact_Sales (Region);

-- ── Validation ──────────────────────────────────────────────────────────────
SELECT 'Fact_Sales' AS [Table],
       COUNT(*)     AS [Row_Count],
       COUNT(DISTINCT Order_ID)  AS [Unique_Orders],
       COUNT(DISTINCT Customer)  AS [Unique_Customers],
       MIN(Order_Date)           AS [Date_Min],
       MAX(Order_Date)           AS [Date_Max],
       SUM(Revenue)              AS [Total_Revenue],
       SUM(Profit)               AS [Total_Profit]
FROM Fact_Sales;
