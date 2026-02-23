-- ============================================================================
-- DIM_PRODUCTS — Product hierarchy dimension
-- ============================================================================
-- Source:       Ref_Products sheet (source_database.xlsx)
-- Grain:        One row per unique product
-- Hierarchy:    Product_Category → Product_Subcategory → Product
-- SCD Type:     Type 1 (overwrite)
--
-- Source Columns: Product_Category, Product_Subcategory, Product
-- ============================================================================

DROP TABLE IF EXISTS Dim_Products;
CREATE TABLE Dim_Products (
    Product_Key             INT IDENTITY(1,1) PRIMARY KEY,
    Product_Category        NVARCHAR(50)  NOT NULL,
    Product_Subcategory     NVARCHAR(80)  NOT NULL,
    Product                 NVARCHAR(255) NOT NULL UNIQUE
);

INSERT INTO Dim_Products (Product_Category, Product_Subcategory, Product)
SELECT Product_Category, Product_Subcategory, Product
FROM (
    SELECT
        LTRIM(RTRIM(Product_Category))      AS Product_Category,
        LTRIM(RTRIM(Product_Subcategory))   AS Product_Subcategory,
        LTRIM(RTRIM(Product))               AS Product,
        ROW_NUMBER() OVER (
            PARTITION BY LTRIM(RTRIM(Product))
            ORDER BY Product_Category
        ) AS rn
    FROM Ref_Products
    WHERE Product IS NOT NULL
) dedup
WHERE rn = 1;

-- Validation
SELECT 'Dim_Products' AS [Table], COUNT(*) AS [Row_Count] FROM Dim_Products;
SELECT Product_Category, COUNT(*) AS Products
FROM Dim_Products GROUP BY Product_Category ORDER BY Products DESC;
