/*
 * ============================================================================
 * DIMENSION TABLE: Dim_Calendar
 * ============================================================================
 * Layer:       ELT Pipeline — Transformation
 * Source:      Generated from date range in Fact_Sales
 * Grain:       One row per calendar date
 * 
 * Design decisions:
 *   - Date range: MIN(Order_Date) to MAX(Ship_Date) from staging data
 *   - Covers full years to support YoY comparisons
 *   - Fiscal year starts July 1 (common US corporate calendar)
 *   - Includes ISO week numbers for international reporting
 *   - Pre-computed flags for weekday/weekend, quarter boundaries
 *
 * Time intelligence support:
 *   - Year, Quarter, Month, Week columns for DAX SAMEPERIODLASTYEAR
 *   - Month_Name and Day_Name for slicer-friendly labels
 *   - Sort columns (Month_Num, Day_Num) for correct ordering
 * ============================================================================
 */

DROP TABLE IF EXISTS Dim_Calendar;

CREATE TABLE Dim_Calendar (
    Date_Key        INT             PRIMARY KEY,    -- YYYYMMDD format
    Full_Date       DATE            NOT NULL UNIQUE,
    
    -- Calendar hierarchy
    Year            INT             NOT NULL,
    Quarter         INT             NOT NULL,       -- 1-4
    Quarter_Name    VARCHAR(6)      NOT NULL,       -- Q1 2023
    Month_Num       INT             NOT NULL,       -- 1-12 (for sorting)
    Month_Name      VARCHAR(15)     NOT NULL,       -- January
    Month_Short     VARCHAR(3)      NOT NULL,       -- Jan
    Week_Num        INT             NOT NULL,       -- ISO week 1-53
    Day_Of_Month    INT             NOT NULL,       -- 1-31
    Day_Of_Week     INT             NOT NULL,       -- 1=Mon, 7=Sun
    Day_Name        VARCHAR(10)     NOT NULL,       -- Monday
    Day_Short       VARCHAR(3)      NOT NULL,       -- Mon
    
    -- Fiscal calendar (July 1 start)
    Fiscal_Year     INT             NOT NULL,
    Fiscal_Quarter  INT             NOT NULL,
    
    -- Flags
    Is_Weekend      BIT             NOT NULL,
    Is_Month_End    BIT             NOT NULL,
    
    -- Display
    Year_Month      VARCHAR(7)      NOT NULL,       -- 2023-01
    Year_Quarter    VARCHAR(7)      NOT NULL        -- 2023-Q1
);


-- ── Generate date range ─────────────────────────────────────────────────────
-- CTE recursion from first full year to last full year in the data

DECLARE @StartDate DATE, @EndDate DATE;

-- Extend to full calendar years for YoY support
SELECT 
    @StartDate = DATEFROMPARTS(YEAR(MIN(Order_Date)), 1, 1),
    @EndDate   = DATEFROMPARTS(YEAR(MAX(COALESCE(Ship_Date, Order_Date))), 12, 31)
FROM Staging_Sales;

-- Recursive CTE to generate all dates
;WITH DateSeries AS (
    SELECT @StartDate AS dt
    UNION ALL
    SELECT DATEADD(DAY, 1, dt) FROM DateSeries WHERE dt < @EndDate
)
INSERT INTO Dim_Calendar
SELECT
    CAST(FORMAT(dt, 'yyyyMMdd') AS INT)             AS Date_Key,
    dt                                               AS Full_Date,
    
    YEAR(dt)                                         AS Year,
    DATEPART(QUARTER, dt)                            AS Quarter,
    CONCAT('Q', DATEPART(QUARTER, dt), ' ', YEAR(dt)) AS Quarter_Name,
    MONTH(dt)                                        AS Month_Num,
    DATENAME(MONTH, dt)                              AS Month_Name,
    LEFT(DATENAME(MONTH, dt), 3)                     AS Month_Short,
    DATEPART(ISO_WEEK, dt)                           AS Week_Num,
    DAY(dt)                                          AS Day_Of_Month,
    DATEPART(WEEKDAY, dt)                            AS Day_Of_Week,
    DATENAME(WEEKDAY, dt)                            AS Day_Name,
    LEFT(DATENAME(WEEKDAY, dt), 3)                   AS Day_Short,
    
    -- Fiscal year: July start → Jan-Jun = previous FY
    CASE WHEN MONTH(dt) >= 7 THEN YEAR(dt) + 1 ELSE YEAR(dt) END AS Fiscal_Year,
    CASE WHEN MONTH(dt) >= 7 
         THEN DATEPART(QUARTER, DATEADD(MONTH, -6, dt))
         ELSE DATEPART(QUARTER, DATEADD(MONTH, 6, dt))
    END                                              AS Fiscal_Quarter,
    
    CASE WHEN DATEPART(WEEKDAY, dt) IN (1, 7) THEN 1 ELSE 0 END AS Is_Weekend,
    CASE WHEN dt = EOMONTH(dt) THEN 1 ELSE 0 END    AS Is_Month_End,
    
    FORMAT(dt, 'yyyy-MM')                            AS Year_Month,
    CONCAT(YEAR(dt), '-Q', DATEPART(QUARTER, dt))    AS Year_Quarter

FROM DateSeries
OPTION (MAXRECURSION 10000);


-- ── Validation ──────────────────────────────────────────────────────────────

SELECT 
    'Dim_Calendar'  AS Table_Name,
    COUNT(*)        AS Total_Days,
    MIN(Full_Date)  AS First_Date,
    MAX(Full_Date)  AS Last_Date,
    COUNT(DISTINCT Year) AS Years_Covered
FROM Dim_Calendar;
