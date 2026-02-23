-- ============================================================================
-- DIM_CALENDAR — Date dimension with fiscal year support
-- ============================================================================
-- Source:       Generated via recursive CTE
-- Range:        2022-01-01 to 2022-12-31 (covers all order dates)
-- Grain:        One row per calendar day
-- Fiscal Year:  July 1 start (configurable — see calendar_notes.md)
--
-- Features:
--   • ISO week numbers
--   • Fiscal year / quarter / month
--   • Weekend flag
--   • Month-end flag
--   • Year-Month & Year-Quarter labels for slicers
-- ============================================================================

DROP TABLE IF EXISTS Dim_Calendar;

WITH DateSeries AS (
    SELECT CAST('2022-01-01' AS DATE) AS Full_Date
    UNION ALL
    SELECT DATEADD(DAY, 1, Full_Date)
    FROM DateSeries
    WHERE Full_Date < '2022-12-31'
)
SELECT
    -- Primary key (YYYYMMDD integer for VertiPaq)
    CAST(FORMAT(Full_Date, 'yyyyMMdd') AS INT)      AS Date_Key,
    Full_Date,

    -- Calendar hierarchy
    YEAR(Full_Date)                                  AS [Year],
    DATEPART(QUARTER, Full_Date)                     AS [Quarter],
    MONTH(Full_Date)                                 AS Month_Num,
    FORMAT(Full_Date, 'MMMM')                        AS Month_Name,
    FORMAT(Full_Date, 'MMM')                          AS Month_Short,
    DATEPART(ISO_WEEK, Full_Date)                    AS Week_Num,
    DAY(Full_Date)                                   AS Day_Of_Month,
    DATEPART(WEEKDAY, Full_Date)                     AS Day_Of_Week,
    FORMAT(Full_Date, 'dddd')                         AS Day_Name,

    -- Fiscal year (July 1 start)
    CASE WHEN MONTH(Full_Date) >= 7
         THEN YEAR(Full_Date) + 1
         ELSE YEAR(Full_Date)
    END                                              AS Fiscal_Year,
    CASE WHEN MONTH(Full_Date) >= 7
         THEN MONTH(Full_Date) - 6
         ELSE MONTH(Full_Date) + 6
    END                                              AS Fiscal_Month,

    -- Flags
    CASE WHEN DATEPART(WEEKDAY, Full_Date) IN (1, 7)
         THEN 1 ELSE 0 END                          AS Is_Weekend,
    CASE WHEN Full_Date = EOMONTH(Full_Date)
         THEN 1 ELSE 0 END                          AS Is_Month_End,

    -- Slicer labels
    FORMAT(Full_Date, 'yyyy-MM')                     AS Year_Month,
    CONCAT(YEAR(Full_Date), '-Q',
           DATEPART(QUARTER, Full_Date))             AS Year_Quarter
INTO Dim_Calendar
FROM DateSeries
OPTION (MAXRECURSION 400);

-- Primary key
ALTER TABLE Dim_Calendar ADD CONSTRAINT PK_Dim_Calendar PRIMARY KEY (Date_Key);

-- Validation
SELECT 'Dim_Calendar' AS [Table],
       COUNT(*)       AS [Row_Count],
       MIN(Full_Date) AS [Start],
       MAX(Full_Date) AS [End]
FROM Dim_Calendar;
