# 3. Testing, Reconciliation and UAT

[← Project overview](README.md)

## Test environment

- A **test copy of the model** was built in the development workspace from the same warehouse.
- Reports were developed with **both data sources**, test and production model, so every number could be compared side by side before switching over.
- All production checks were **read-only**.

## Test layers

| Layer | What was tested | How |
|---|---|---|
| 1. Data | Facts load completely; no duplicates; dimensions cover every key | SQL row counts, duplicate-key checks, key coverage |
| 2. Measures | Each KPI matches the warehouse | Store × day reconciliation (DAX export vs T-SQL), for every base measure |
| 3. Parity | Ported measures match the old model exactly | Old vs new comparison queries returning only differing rows |
| 4. Period logic | Daily and Monday runs, month/quarter/year starts, weeks spanning two months | Simulated run dates and edge-case calendar dates |
| 5. Reports | Each RDL dataset and matrix returns the expected values and formatting | Report output vs model queries; RAG thresholds; percent vs number formats |
| 6. Performance | Report queries complete reliably on the shared capacity | DAX Studio server timings; Performance Analyzer; 177-query regression set |
| 7. UAT | Business users confirm the packs match how they trade | Side-by-side with existing packs over several trading days |

Detailed test cases: [artifacts/test-cases.md](artifacts/test-cases.md)

## Defects found and fixed

| # | Defect | Found by | Fix |
|---|---|---|---|
| 1 | WTD dropped days when the fiscal week crossed a month boundary | Gap analysis, edge-case dates | Rewrote WTD on fiscal week + relative date |
| 2 | No QTD available | Requirements review | New QTD calculation item |
| 3 | Daily reports included **today's partial sales** in week totals | Report vs warehouse check | Capped this-year rows at yesterday inside the KPI value logic; last week, last year and budget stay full periods |
| 4 | Traffic blank for today although data existed | Reconciliation check | The model had refreshed before traffic loaded; the refresh moved to the end of the pipeline |
| 5 | One day overstated by duplicated sales lines | Automated reconciliation | Traced to a load batch inserting rows twice before deduplication; refresh ordering and a duplicate-key guard added ([case study 2](../../case-studies/02-sales-reconciliation-direct-lake.md)) |
| 6 | Dev model out of step with prod before deployment | VPAX object-by-object comparison | Aligned labels, display folders and calculation items, then deployed through the pipeline |
| 7 | Slow base measures (row-by-row iterators) | Performance testing | Rewritten as storage-engine filters; **177 queries identical, 1.75× faster** ([case study 1](../../case-studies/01-dax-performance-optimisation.md)) |

## Business logic questions raised (not changed silently)

- Two reports used different GL account sets and category exclusions for "written sales". The difference was documented, and the definition was agreed with the business.
- Day 364 counted as LFL for Delivered but not for Written. Raised for confirmation.
- Stores with a blank LFL end date never count as LFL. Raised for confirmation.

## UAT and sign-off

1. A UAT workspace and test versions of the reports were shared with nominated business users.
2. The new packs were run **side by side** with the existing ones for several trading days, including a Monday run and a month start.
3. Every difference was explained: either a known fix (defect list above) or an agreed definition change.
4. **Business sign-off** was recorded on the ticket before production deployment.
