/* =====================================================================
   Nearest distribution centre (DC) per delivery postcode
   - Straight-line (haversine) distance, matching the source system's
     parameters (earth radius and numeric types) so values agree exactly
   - Grain: postcode + state (suburb was blank on most orders)
   - Safe rebuild: guard + transaction + single load timestamp
   T-SQL (Fabric Warehouse / SQL Server). All names are illustrative.
   ===================================================================== */

CREATE OR ALTER PROCEDURE dbo.usp_dimDeliveryPostcode
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @LoadDate  datetime2(0) = SYSUTCDATETIME();
    DECLARE @EarthKm   real         = 6376.5;   -- match source system
    DECLARE @DcCount   int;

    /* Guard: never delete the dimension if DC coordinates are missing.
       (A missing coordinate load was the root cause of a real defect.) */
    SELECT @DcCount = COUNT(*)
    FROM   dbo.dimWarehouse
    WHERE  LocationType = 'Distribution Centre'
      AND  Latitude  IS NOT NULL AND Latitude  <> 0
      AND  Longitude IS NOT NULL AND Longitude <> 0;

    IF @DcCount = 0
    BEGIN
        RAISERROR('No DC coordinates found - aborting before delete.', 16, 1);
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        DELETE FROM dbo.dimDeliveryPostcode;

        WITH pc AS (                       -- one row per postcode + state
            SELECT Postcode, State,
                   AVG(CAST(Latitude  AS float)) AS Lat,
                   AVG(CAST(Longitude AS float)) AS Lon
            FROM   src.PostcodeSuburb
            WHERE  ISNULL(Latitude, 0) <> 0
            GROUP BY Postcode, State
        ),
        dc AS (
            SELECT WarehouseKey, WarehouseName,
                   CAST(Latitude AS float) AS Lat, CAST(Longitude AS float) AS Lon
            FROM   dbo.dimWarehouse
            WHERE  LocationType = 'Distribution Centre'
        ),
        dist AS (
            SELECT pc.Postcode, pc.State, dc.WarehouseKey, dc.WarehouseName,
                   CAST(@EarthKm * CAST(2.0 * ATN2(SQRT(h.a), SQRT(1.0 - h.a)) AS real)
                        AS decimal(15,6)) AS DistanceKm
            FROM   pc
            CROSS JOIN dc
            CROSS APPLY (
                SELECT SQUARE(SIN(RADIANS(dc.Lat - pc.Lat) / 2.0))
                     + COS(RADIANS(pc.Lat)) * COS(RADIANS(dc.Lat))
                     * SQUARE(SIN(RADIANS(dc.Lon - pc.Lon) / 2.0)) AS a
            ) h
        ),
        ranked AS (
            SELECT *, ROW_NUMBER() OVER (PARTITION BY Postcode, State
                                         ORDER BY DistanceKm, WarehouseName) AS rn
            FROM dist
        )
        INSERT INTO dbo.dimDeliveryPostcode
               (DeliveryPostcodeKey, Postcode, State, NearestDcKey, NearestDc, DistanceKm, LoadDate)
        SELECT CONCAT(Postcode, '|', State), Postcode, State,
               WarehouseKey, WarehouseName, DistanceKm, @LoadDate
        FROM   ranked
        WHERE  rn = 1
        UNION ALL                                   -- explicit unknown members
        SELECT 'UNKNOWN', NULL, NULL, NULL, 'Unknown', NULL, @LoadDate
        UNION ALL
        SELECT 'N/A',     NULL, NULL, NULL, 'Not applicable', NULL, @LoadDate;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

/* ---------------------------------------------------------------------
   Diagnostics used when values looked wrong after deployment
   --------------------------------------------------------------------- */

-- 1. Formula test with fixed coordinates (expect a known distance)
DECLARE @lat1 float = -33.8700, @lon1 float = 151.2100,   -- point A
        @lat2 float = -33.8700, @lon2 float = 150.9800;   -- point B
SELECT CAST(CAST(6376.5 AS real) * CAST(2.0 * ATN2(SQRT(a), SQRT(1.0 - a)) AS real) AS decimal(15,6)) AS DistanceKm
FROM (SELECT SQUARE(SIN(RADIANS(@lat2 - @lat1) / 2.0))
           + COS(RADIANS(@lat1)) * COS(RADIANS(@lat2))
           * SQUARE(SIN(RADIANS(@lon2 - @lon1) / 2.0)) AS a) x;

-- 2. Latitude sign check (southern hemisphere: all should be negative)
SELECT MIN(CAST(Latitude AS float)) AS MinLat, MAX(CAST(Latitude AS float)) AS MaxLat
FROM   src.PostcodeSuburb
WHERE  ISNULL(Latitude, 0) <> 0;

-- 3. DC coordinates present in this environment?
SELECT WarehouseKey, WarehouseName, Latitude, Longitude
FROM   dbo.dimWarehouse
WHERE  LocationType = 'Distribution Centre';

/* Reporting rules: never SUM distance; average it per ORDER (not per
   line); label it "straight line" (road distance is typically 20-40%
   longer); show 1 decimal place. */
