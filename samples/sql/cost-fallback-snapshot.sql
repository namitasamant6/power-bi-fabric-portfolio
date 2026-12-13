/* =====================================================================
   Date-ranged cost snapshot with a fallback for products not yet in stock
   Problem solved: products sold before their first stock receipt had no
   cost row for the sale date, so COGS was NULL and GP showed 100%.
   T-SQL. All names are illustrative.
   ===================================================================== */

CREATE OR ALTER VIEW dbo.vw_ProductCostSnapshot
AS
WITH inv AS (                              -- real cost from inventory
    SELECT DISTINCT ProductKey, SnapshotDate, LandedCost
    FROM   dbo.factInventorySnapshot
),
firstSnap AS (
    SELECT ProductKey, MIN(SnapshotDate) AS FirstSnapDate
    FROM   inv
    GROUP BY ProductKey
),
fallback AS (                              -- master-data cost before first stock
    SELECT p.ProductKey,
           CAST('2024-01-01' AS date) AS SnapshotDate,
           p.BaseLandedCost           AS LandedCost
    FROM   dbo.dimProduct p
    LEFT JOIN firstSnap f ON f.ProductKey = p.ProductKey
    WHERE  ISNULL(p.BaseLandedCost, 0) <> 0
      AND  (f.ProductKey IS NULL OR f.FirstSnapDate > '2024-01-01')
),
allRows AS (
    SELECT ProductKey, SnapshotDate, LandedCost FROM inv
    UNION ALL
    SELECT ProductKey, SnapshotDate, LandedCost FROM fallback
)
SELECT ProductKey,
       SnapshotDate AS FromDate,
       LandedCost,
       LEAD(DATEADD(day, -1, SnapshotDate), 1, '2119-12-31')
           OVER (PARTITION BY ProductKey ORDER BY SnapshotDate, LandedCost) AS ToDate
FROM   allRows;
GO

/* Lesson: make sure production actually READS this view. In the real
   case the pipeline step had its own inline copy of the old query, so the
   fix vanished after the next scheduled load. The pipeline should do: */
-- SELECT ProductKey, FromDate, LandedCost, ToDate
-- INTO   dbo.dimProductCostSnapshot
-- FROM   dbo.vw_ProductCostSnapshot;

/* Safety net in the fact load: COGS can never stay NULL */
UPDATE f
SET    f.WrittenCOGS = p.BaseLandedCost * f.Quantity
FROM   dbo.factSales f
JOIN   dbo.dimProduct p ON p.ProductKey = f.ProductKey
WHERE  f.WrittenCOGS IS NULL
  AND  ISNULL(p.BaseLandedCost, 0) <> 0;

/* ---------------------------------------------------------------------
   Validation checks (run before release)
   --------------------------------------------------------------------- */

-- A. Existing rows unchanged: old view EXCEPT new view must return 0 rows
-- SELECT * FROM dbo.vw_ProductCostSnapshot_Current
-- EXCEPT
-- SELECT * FROM dbo.vw_ProductCostSnapshot;

-- B. No gaps or overlaps between consecutive ranges: expect 0 rows
WITH r AS (
    SELECT ProductKey, FromDate, ToDate,
           LEAD(FromDate) OVER (PARTITION BY ProductKey ORDER BY FromDate) AS NextFrom
    FROM   dbo.vw_ProductCostSnapshot
)
SELECT * FROM r
WHERE  NextFrom IS NOT NULL AND NextFrom <> DATEADD(day, 1, ToDate);

-- C. Sales lines that still have no cost row: expect 0
SELECT COUNT(*) AS UncostedLines
FROM   dbo.factSales f
JOIN   dbo.dimProduct p ON p.ProductKey = f.ProductKey AND ISNULL(p.BaseLandedCost, 0) <> 0
WHERE  NOT EXISTS (
    SELECT 1 FROM dbo.vw_ProductCostSnapshot s
    WHERE  s.ProductKey = f.ProductKey
      AND  f.OrderDate BETWEEN s.FromDate AND s.ToDate
);
