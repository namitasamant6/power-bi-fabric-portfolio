/* =====================================================================
   Reconciliation and duplicate-detection queries
   Used to trace a model-vs-warehouse gap down to individual rows.
   T-SQL for Microsoft Fabric Warehouse. All names/values illustrative.
   ===================================================================== */

DECLARE @Day      date      = '2026-01-15';
DECLARE @Snapshot datetime2 = '2026-01-14 19:30';  -- model framing time in UTC

/* 1. Store totals in the warehouse, plus anything changed AFTER the model
      was framed. Compare these with the same totals from the model (DAX). */
SELECT  w.StoreCode,
        SUM(f.LineAmount)                                  AS WarehouseSales,
        SUM(f.DeliveredOrderCount)                         AS WarehouseOrders,
        SUM(CASE WHEN f.ModifiedDate > @Snapshot
                 THEN f.LineAmount ELSE 0 END)             AS ChangedAfterSnapshot,
        MAX(f.ModifiedDate)                                AS LastModified
FROM    dbo.factSales  f
JOIN    dbo.dimStore   w ON w.StoreKey = f.StoreKey
WHERE   CAST(f.FinancialDate AS date) = @Day
  AND   f.GLAccount IN ('4000', '4010', '4020')
GROUP BY w.StoreCode
ORDER BY w.StoreCode;

/* 2. Time travel: what the table looked like when the model was framed.
      A delete leaves no ModifiedDate trail, but time travel shows it. */
SELECT  OrderNumber, LineNumber, RecordId, LineAmount
FROM    dbo.factSales
WHERE   OrderNumber IN ('SO-0001', 'SO-0002')
ORDER BY OrderNumber, LineNumber
OPTION (FOR TIMESTAMP AS OF '2026-01-14T19:30:00');

-- ... compared with the same query against the current table (no OPTION).

/* 3. Pipeline guard: fail the load if any source record appears twice. */
IF EXISTS (
    SELECT RecordId
    FROM   dbo.factSales
    GROUP BY RecordId
    HAVING COUNT(*) > 1
)
    THROW 50001, 'Duplicate RecordId found in factSales - load stopped.', 1;

/* 4. Order-count integrity: one counted line per order. */
SELECT  OrderNumber, SUM(WrittenOrderCount) AS WrittenCount
FROM    dbo.factSales
GROUP BY OrderNumber
HAVING  SUM(WrittenOrderCount) > 1;

/* 5. Fix pattern for counts broken by an incremental load window:
      recount EVERY row of each order touched in the batch, not just the
      reloaded rows. ROW_NUMBER (not RANK) guarantees a single winner. */
WITH touched AS (
    SELECT DISTINCT OrderNumber
    FROM   dbo.factSales
    WHERE  ProcessDate >= DATEADD(day, -10, CAST(SYSUTCDATETIME() AS date))
),
ranked AS (
    SELECT f.RecordId,
           ROW_NUMBER() OVER (PARTITION BY f.OrderNumber
                              ORDER BY f.InventoryTransId, f.RecordId) AS rn
    FROM   dbo.factSales f
    JOIN   touched t ON t.OrderNumber = f.OrderNumber
)
UPDATE f
SET    f.WrittenOrderCount = CASE WHEN r.rn = 1 THEN 1 ELSE 0 END
FROM   dbo.factSales f
JOIN   ranked r ON r.RecordId = f.RecordId;
