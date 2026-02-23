/*
 * ============================================================================
 * DIMENSION TABLE: Dim_Managers
 * ============================================================================
 * Layer:       ELT Pipeline — Transformation
 * Source:      Staging_Sales (extracted from Manager + Region columns)
 * Grain:       One row per unique manager
 * SCD Type:    Type 1 (overwrite) — manager-region mapping is current state
 *
 * Transformations:
 *   1. Extract distinct manager-region pairs
 *   2. Trim whitespace, fix capitalization inconsistencies
 *   3. Handle NULL/empty manager names → 'Unassigned'
 *   4. Surrogate key generation
 * ============================================================================
 */

DROP TABLE IF EXISTS Dim_Managers;

CREATE TABLE Dim_Managers (
    Manager_Key     INT IDENTITY(1,1) PRIMARY KEY,
    Manager_Name    VARCHAR(100)    NOT NULL,
    Region          VARCHAR(20)     NOT NULL,
    
    -- Audit
    Loaded_At       DATETIME        NOT NULL DEFAULT GETDATE()
);


-- ── Populate from staging data ──────────────────────────────────────────────

INSERT INTO Dim_Managers (Manager_Name, Region)
SELECT DISTINCT
    COALESCE(
        NULLIF(LTRIM(RTRIM(Manager)), ''),
        'Unassigned'
    )                               AS Manager_Name,
    COALESCE(
        NULLIF(LTRIM(RTRIM(Region)), ''),
        'Unknown'
    )                               AS Region
FROM Staging_Sales
ORDER BY Region, Manager_Name;


-- ── Validation ──────────────────────────────────────────────────────────────

SELECT 
    'Dim_Managers' AS Table_Name,
    COUNT(*)       AS Row_Count,
    COUNT(DISTINCT Region) AS Unique_Regions
FROM Dim_Managers;
