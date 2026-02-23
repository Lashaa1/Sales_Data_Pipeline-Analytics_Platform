-- ============================================================================
-- DIM_CUSTOMERS — Customer dimension with segment classification
-- ============================================================================
-- Source:       Ref_Customers sheet (source_database.xlsx)
-- Grain:        One row per unique customer
-- SCD Type:     Type 1 (overwrite)
-- Dependencies: None
--
-- Source Columns: Customer, Customer_Segment
-- Dedup:        ROW_NUMBER to handle potential duplicates
-- ============================================================================

DROP TABLE IF EXISTS Dim_Customers;
CREATE TABLE Dim_Customers (
    Customer_Key        INT IDENTITY(1,1) PRIMARY KEY,
    Customer            NVARCHAR(100) NOT NULL UNIQUE,
    Customer_Segment    NVARCHAR(30)  NOT NULL DEFAULT 'Unknown'
);

INSERT INTO Dim_Customers (Customer, Customer_Segment)
SELECT Customer, Customer_Segment
FROM (
    SELECT
        LTRIM(RTRIM(Customer))          AS Customer,
        LTRIM(RTRIM(Customer_Segment))  AS Customer_Segment,
        ROW_NUMBER() OVER (
            PARTITION BY LTRIM(RTRIM(Customer))
            ORDER BY Customer_Segment
        ) AS rn
    FROM Ref_Customers
    WHERE Customer IS NOT NULL
) dedup
WHERE rn = 1;

-- Validation
SELECT 'Dim_Customers' AS [Table], COUNT(*) AS [Row_Count] FROM Dim_Customers;
SELECT Customer_Segment, COUNT(*) AS Cnt
FROM Dim_Customers GROUP BY Customer_Segment ORDER BY Cnt DESC;
