/*
 * ============================================================================
 * DIMENSION TABLE: Dim_Customers
 * ============================================================================
 * Layer:       ELT Pipeline — Transformation
 * Source:      Staging_Sales (Customer_ID, Customer_Name, Segment, geography)
 * Grain:       One row per unique customer
 * SCD Type:    Type 1 — latest address/segment wins
 *
 * Transformations:
 *   1. Deduplicate by Customer_ID (keep latest record context)
 *   2. Standardize segment values (Consumer, Corporate, Home Office)
 *   3. Trim and normalize geographic fields
 *   4. Handle missing postal codes
 * ============================================================================
 */

DROP TABLE IF EXISTS Dim_Customers;

CREATE TABLE Dim_Customers (
    Customer_Key    INT IDENTITY(1,1) PRIMARY KEY,
    Customer_ID     VARCHAR(20)     NOT NULL UNIQUE,
    Customer_Name   VARCHAR(100)    NOT NULL,
    Segment         VARCHAR(20)     NOT NULL,
    Country         VARCHAR(50),
    State           VARCHAR(50),
    City            VARCHAR(50),
    Postal_Code     VARCHAR(10),
    Region          VARCHAR(20),
    
    -- Audit
    Loaded_At       DATETIME        NOT NULL DEFAULT GETDATE()
);


-- ── Populate with deduplication ─────────────────────────────────────────────
-- Use ROW_NUMBER to pick one record per Customer_ID (latest order)

INSERT INTO Dim_Customers (
    Customer_ID, Customer_Name, Segment,
    Country, State, City, Postal_Code, Region
)
SELECT
    Customer_ID, Customer_Name, Segment,
    Country, State, City, Postal_Code, Region
FROM (
    SELECT
        LTRIM(RTRIM(Customer_ID))       AS Customer_ID,
        LTRIM(RTRIM(Customer_Name))     AS Customer_Name,
        LTRIM(RTRIM(Segment))           AS Segment,
        COALESCE(LTRIM(RTRIM(Country)), 'United States') AS Country,
        LTRIM(RTRIM(State))             AS State,
        LTRIM(RTRIM(City))              AS City,
        COALESCE(LTRIM(RTRIM(Postal_Code)), 'N/A') AS Postal_Code,
        LTRIM(RTRIM(Region))            AS Region,
        ROW_NUMBER() OVER (
            PARTITION BY Customer_ID 
            ORDER BY Order_Date DESC
        ) AS rn
    FROM Staging_Sales
    WHERE Customer_ID IS NOT NULL
) ranked
WHERE rn = 1;


-- ── Validation ──────────────────────────────────────────────────────────────

SELECT 
    'Dim_Customers'                 AS Table_Name,
    COUNT(*)                        AS Row_Count,
    COUNT(DISTINCT Segment)         AS Segments,
    COUNT(DISTINCT Region)          AS Regions,
    COUNT(DISTINCT State)           AS States,
    SUM(CASE WHEN Postal_Code = 'N/A' THEN 1 ELSE 0 END) AS Missing_Postal
FROM Dim_Customers;
