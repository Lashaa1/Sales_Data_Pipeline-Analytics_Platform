-- ============================================================================
-- DATA QUALITY VALIDATION SUITE
-- ============================================================================
-- Run after each pipeline refresh to validate data integrity.
-- All column references use English names from source_database.xlsx.
-- Expected: 0 failures on every check. Any non-zero = investigate.
-- ============================================================================

-- ┌─────────────────────────────────────────────────────────────────────────┐
-- │ 1. COMPLETENESS — No NULLs in required fields                         │
-- └─────────────────────────────────────────────────────────────────────────┘

-- 1.1 Order_ID must be present
SELECT 'NULL_ORDER_ID' AS Check_Name,
       COUNT(*) AS Failures
FROM Fact_Sales WHERE Order_ID IS NULL;

-- 1.2 Order_Date must be present
SELECT 'NULL_ORDER_DATE' AS Check_Name,
       COUNT(*) AS Failures
FROM Fact_Sales WHERE Order_Date IS NULL;

-- 1.3 Customer must be present
SELECT 'NULL_CUSTOMER' AS Check_Name,
       COUNT(*) AS Failures
FROM Fact_Sales WHERE Customer IS NULL OR LTRIM(RTRIM(Customer)) = '';

-- 1.4 Product must be present
SELECT 'NULL_PRODUCT' AS Check_Name,
       COUNT(*) AS Failures
FROM Fact_Sales WHERE Product IS NULL OR LTRIM(RTRIM(Product)) = '';

-- 1.5 Revenue must be present
SELECT 'NULL_REVENUE' AS Check_Name,
       COUNT(*) AS Failures
FROM Fact_Sales WHERE Revenue IS NULL;

-- ┌─────────────────────────────────────────────────────────────────────────┐
-- │ 2. REFERENTIAL INTEGRITY — Every FK resolves to a dimension           │
-- └─────────────────────────────────────────────────────────────────────────┘

-- 2.1 Every Customer in Fact exists in Dim_Customers
SELECT 'ORPHAN_CUSTOMER' AS Check_Name,
       COUNT(*) AS Failures
FROM Fact_Sales f
LEFT JOIN Dim_Customers c ON f.Customer = c.Customer
WHERE c.Customer IS NULL;

-- 2.2 Every Product in Fact exists in Dim_Products
SELECT 'ORPHAN_PRODUCT' AS Check_Name,
       COUNT(*) AS Failures
FROM Fact_Sales f
LEFT JOIN Dim_Products p ON f.Product = p.Product
WHERE p.Product IS NULL;

-- 2.3 Every Region in Fact exists in Dim_Managers
SELECT 'ORPHAN_REGION' AS Check_Name,
       COUNT(*) AS Failures
FROM Fact_Sales f
LEFT JOIN Dim_Managers m ON f.Region = m.Region
WHERE m.Region IS NULL;

-- ┌─────────────────────────────────────────────────────────────────────────┐
-- │ 3. REASONABLENESS — Values within expected ranges                     │
-- └─────────────────────────────────────────────────────────────────────────┘

-- 3.1 Revenue must be non-negative
SELECT 'NEGATIVE_REVENUE' AS Check_Name,
       COUNT(*) AS Failures
FROM Fact_Sales WHERE Revenue < 0;

-- 3.2 Quantity must be at least 1
SELECT 'ZERO_QUANTITY' AS Check_Name,
       COUNT(*) AS Failures
FROM Fact_Sales WHERE Quantity < 1;

-- 3.3 Shipping_Cost must be non-negative
SELECT 'NEGATIVE_SHIPPING' AS Check_Name,
       COUNT(*) AS Failures
FROM Fact_Sales WHERE Shipping_Cost < 0;

-- 3.4 Order_Date within expected range (2022)
SELECT 'DATE_OUT_OF_RANGE' AS Check_Name,
       COUNT(*) AS Failures
FROM Fact_Sales
WHERE Order_Date < '2022-01-01' OR Order_Date > '2022-12-31';

-- ┌─────────────────────────────────────────────────────────────────────────┐
-- │ 4. UNIQUENESS — No duplicate keys in dimensions                       │
-- └─────────────────────────────────────────────────────────────────────────┘

-- 4.1 Customer uniqueness
SELECT 'DUP_CUSTOMER' AS Check_Name,
       COUNT(*) - COUNT(DISTINCT Customer) AS Failures
FROM Dim_Customers;

-- 4.2 Product uniqueness
SELECT 'DUP_PRODUCT' AS Check_Name,
       COUNT(*) - COUNT(DISTINCT Product) AS Failures
FROM Dim_Products;

-- 4.3 Calendar date uniqueness
SELECT 'DUP_CALENDAR_DATE' AS Check_Name,
       COUNT(*) - COUNT(DISTINCT Full_Date) AS Failures
FROM Dim_Calendar;

-- ┌─────────────────────────────────────────────────────────────────────────┐
-- │ 5. PIPELINE SUMMARY                                                    │
-- └─────────────────────────────────────────────────────────────────────────┘

SELECT
    'PIPELINE_SUMMARY'                     AS Check_Name,
    (SELECT COUNT(*) FROM Fact_Sales)      AS Fact_Rows,
    (SELECT COUNT(*) FROM Dim_Calendar)    AS Calendar_Days,
    (SELECT COUNT(*) FROM Dim_Products)    AS Products,
    (SELECT COUNT(*) FROM Dim_Customers)   AS Customers,
    (SELECT COUNT(*) FROM Dim_Managers)    AS Managers,
    GETDATE()                              AS Validated_At;
