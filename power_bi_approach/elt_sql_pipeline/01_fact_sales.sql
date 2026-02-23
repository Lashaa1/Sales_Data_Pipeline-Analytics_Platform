/*
 * ============================================================================
 * FACT TABLE: Fact_Sales
 * ============================================================================
 * Layer:       ELT Pipeline — Transformation
 * Source:      Raw Excel import (database.xlsx → Sales sheet)
 * Grain:       One row per sales transaction line item
 * Schedule:    Runs after all dimension tables are populated
 * 
 * Transformations applied:
 *   1. Data type normalization (text → numeric, date parsing)
 *   2. NULL handling with COALESCE defaults
 *   3. Calculated fields: Revenue, Profit, Margin
 *   4. Foreign key alignment to dimension tables
 *   5. Deduplication via DISTINCT
 *
 * Dependencies: Dim_Calendar, Dim_Products, Dim_Customers, Dim_Managers
 * ============================================================================
 */

-- ── Step 1: Create staging table for raw import ──────────────────────────────

DROP TABLE IF EXISTS Staging_Sales;

CREATE TABLE Staging_Sales (
    Row_ID          INT,
    Order_ID        VARCHAR(20),
    Order_Date      DATE,
    Ship_Date       DATE,
    Ship_Mode       VARCHAR(30),
    Customer_ID     VARCHAR(20),
    Customer_Name   VARCHAR(100),
    Segment         VARCHAR(20),
    Country         VARCHAR(50),
    City            VARCHAR(50),
    State           VARCHAR(50),
    Postal_Code     VARCHAR(10),
    Region          VARCHAR(20),
    Product_ID      VARCHAR(20),
    Category        VARCHAR(30),
    Sub_Category    VARCHAR(30),
    Product_Name    VARCHAR(200),
    Sales           DECIMAL(12,2),
    Quantity        INT,
    Discount        DECIMAL(5,2),
    Profit          DECIMAL(12,2),
    Manager         VARCHAR(100)
);


-- ── Step 2: Build Fact_Sales from staging ────────────────────────────────────

DROP TABLE IF EXISTS Fact_Sales;

CREATE TABLE Fact_Sales (
    Sale_ID         INT IDENTITY(1,1) PRIMARY KEY,
    Order_ID        VARCHAR(20)     NOT NULL,
    Order_Date      DATE            NOT NULL,
    Ship_Date       DATE,
    Ship_Mode       VARCHAR(30),
    Customer_ID     VARCHAR(20)     NOT NULL,
    Product_ID      VARCHAR(20)     NOT NULL,
    Region          VARCHAR(20),
    
    -- Measures
    Sales           DECIMAL(12,2)   NOT NULL DEFAULT 0,
    Quantity        INT             NOT NULL DEFAULT 1,
    Discount        DECIMAL(5,2)    NOT NULL DEFAULT 0,
    Profit          DECIMAL(12,2)   NOT NULL DEFAULT 0,
    
    -- Calculated fields
    Revenue_Net     AS (Sales * (1 - Discount)),          -- Computed column
    Profit_Margin   AS (CASE WHEN Sales > 0 
                             THEN CAST(Profit / Sales * 100 AS DECIMAL(5,2))
                             ELSE 0 END),                  -- Computed column
    
    -- Audit
    Loaded_At       DATETIME        NOT NULL DEFAULT GETDATE()
);


-- ── Step 3: Insert transformed data ─────────────────────────────────────────

INSERT INTO Fact_Sales (
    Order_ID, Order_Date, Ship_Date, Ship_Mode,
    Customer_ID, Product_ID, Region,
    Sales, Quantity, Discount, Profit
)
SELECT DISTINCT
    LTRIM(RTRIM(Order_ID))          AS Order_ID,
    CAST(Order_Date AS DATE)        AS Order_Date,
    CAST(Ship_Date AS DATE)         AS Ship_Date,
    LTRIM(RTRIM(Ship_Mode))         AS Ship_Mode,
    LTRIM(RTRIM(Customer_ID))       AS Customer_ID,
    LTRIM(RTRIM(Product_ID))        AS Product_ID,
    LTRIM(RTRIM(Region))            AS Region,
    
    COALESCE(Sales, 0)              AS Sales,
    COALESCE(Quantity, 1)           AS Quantity,
    COALESCE(Discount, 0)           AS Discount,
    COALESCE(Profit, 0)             AS Profit

FROM Staging_Sales
WHERE Order_ID IS NOT NULL
  AND Customer_ID IS NOT NULL
  AND Product_ID IS NOT NULL
  AND Sales IS NOT NULL;


-- ── Step 4: Create indexes for query performance ────────────────────────────

CREATE INDEX IX_Fact_Sales_OrderDate   ON Fact_Sales (Order_Date);
CREATE INDEX IX_Fact_Sales_CustomerID  ON Fact_Sales (Customer_ID);
CREATE INDEX IX_Fact_Sales_ProductID   ON Fact_Sales (Product_ID);
CREATE INDEX IX_Fact_Sales_Region      ON Fact_Sales (Region);


-- ── Step 5: Row count validation ────────────────────────────────────────────

SELECT 
    'Fact_Sales' AS Table_Name,
    COUNT(*)     AS Row_Count,
    COUNT(DISTINCT Order_ID)    AS Unique_Orders,
    COUNT(DISTINCT Customer_ID) AS Unique_Customers,
    COUNT(DISTINCT Product_ID)  AS Unique_Products,
    MIN(Order_Date) AS Date_From,
    MAX(Order_Date) AS Date_To,
    SUM(Sales)      AS Total_Sales,
    SUM(Profit)     AS Total_Profit
FROM Fact_Sales;
