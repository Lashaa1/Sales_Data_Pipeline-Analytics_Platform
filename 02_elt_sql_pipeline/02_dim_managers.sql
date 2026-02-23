-- ============================================================================
-- DIM_MANAGERS — Manager-Region mapping dimension
-- ============================================================================
-- Source:       Ref_Managers sheet (source_database.xlsx)
-- Grain:        One row per region
-- SCD Type:     Type 1 (overwrite — source is snapshot)
-- Dependencies: None
--
-- Source Columns: Region, Manager
-- ============================================================================

DROP TABLE IF EXISTS Dim_Managers;
CREATE TABLE Dim_Managers (
    Manager_Key     INT IDENTITY(1,1) PRIMARY KEY,
    Region          NVARCHAR(50)  NOT NULL UNIQUE,
    Manager         NVARCHAR(100) NOT NULL
);

INSERT INTO Dim_Managers (Region, Manager)
SELECT DISTINCT
    LTRIM(RTRIM(Region)),
    LTRIM(RTRIM(Manager))
FROM Ref_Managers
WHERE Region IS NOT NULL
  AND Manager IS NOT NULL;

-- Validation
SELECT 'Dim_Managers' AS [Table], COUNT(*) AS [Row_Count] FROM Dim_Managers;
SELECT * FROM Dim_Managers ORDER BY Region;
