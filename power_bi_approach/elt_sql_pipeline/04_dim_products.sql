/*
 * ============================================================================
 * DIMENSION TABLE: Dim_Products
 * ============================================================================
 * Layer:       ELT Pipeline — Transformation
 * Source:      Staging_Sales (Product_ID, Category, Sub_Category, Product_Name)
 * Grain:       One row per unique product
 * SCD Type:    Type 1 — latest product name/category wins
 *
 * Transformations:
 *   1. Deduplicate by Product_ID
 *   2. Standardize category and subcategory names
 *   3. Trim product names, remove leading/trailing whitespace
 *   4. Extract category hierarchy for drill-down analytics
 * ============================================================================
 */

DROP TABLE IF EXISTS Dim_Products;

CREATE TABLE Dim_Products (
    Product_Key     INT IDENTITY(1,1) PRIMARY KEY,
    Product_ID      VARCHAR(20)     NOT NULL UNIQUE,
    Product_Name    VARCHAR(200)    NOT NULL,
    Category        VARCHAR(30)     NOT NULL,
    Sub_Category    VARCHAR(30)     NOT NULL,
    
    -- Audit
    Loaded_At       DATETIME        NOT NULL DEFAULT GETDATE()
);


-- ── Populate with deduplication ─────────────────────────────────────────────

INSERT INTO Dim_Products (
    Product_ID, Product_Name, Category, Sub_Category
)
SELECT
    Product_ID, Product_Name, Category, Sub_Category
FROM (
    SELECT
        LTRIM(RTRIM(Product_ID))        AS Product_ID,
        LTRIM(RTRIM(Product_Name))      AS Product_Name,
        LTRIM(RTRIM(Category))          AS Category,
        LTRIM(RTRIM(Sub_Category))      AS Sub_Category,
        ROW_NUMBER() OVER (
            PARTITION BY Product_ID 
            ORDER BY Order_Date DESC
        ) AS rn
    FROM Staging_Sales
    WHERE Product_ID IS NOT NULL
) ranked
WHERE rn = 1;


-- ── Validation ──────────────────────────────────────────────────────────────

SELECT 
    'Dim_Products'                  AS Table_Name,
    COUNT(*)                        AS Row_Count,
    COUNT(DISTINCT Category)        AS Categories,
    COUNT(DISTINCT Sub_Category)    AS SubCategories
FROM Dim_Products;

-- Category breakdown
SELECT 
    Category,
    COUNT(*)                        AS Product_Count,
    COUNT(DISTINCT Sub_Category)    AS SubCategories
FROM Dim_Products
GROUP BY Category
ORDER BY Product_Count DESC;
