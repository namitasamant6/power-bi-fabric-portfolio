# Power BI & Microsoft Fabric Portfolio

**Namita Samant** · Power BI Developer · Operations BI

I trace wrong or slow numbers from the report, through the semantic model and the warehouse, back to the source system. Then I prove the cause with read-only queries and ship a fix the business can trust.

This repository documents my major work from **the second half of 2026** on an enterprise Microsoft Fabric platform for a national retailer.

> **Confidentiality:** All company names, people, system and object names, figures and identifiers have been changed or removed. Code samples are rewritten with generic names and mock values. They show *how* I work, not the employer's actual code. See [CONFIDENTIALITY.md](CONFIDENTIALITY.md).

---

## At a glance

| | |
|---|---|
| **Platform** | Microsoft Fabric (Warehouse, Lakehouse, Data Factory pipelines), Power BI (Direct Lake & Import), Paginated reports (RDL) |
| **Scale** | ~41M-row sales fact, 133M-row inventory snapshot, 45-table / 880-measure semantic model, 100+ reports |
| **Languages** | DAX, T-SQL, Python, Power Query (M), KQL |
| **Tools** | DAX Studio, VertiPaq Analyzer, Performance Analyzer, Tabular Editor / ALM Toolkit, Fabric Capacity Metrics, Fabric Activator, Azure DevOps |
| **Work delivered** | 20+ projects and fixes across sales, inventory, supply chain, delivery, store performance and governance, plus one end-to-end model and report release |

## Highlights

- **1.75× faster sales reports.** I rewrote row-by-row DAX as storage-engine filters. 177 test queries returned identical results, and individual queries ran up to **13.6× faster**.
- **Root causes proven to the row.** Duplicate loads, incremental-load bugs and Direct Lake framing gaps were each traced to individual records, with Fabric Warehouse time travel as evidence.
- **Hidden reporting errors fixed.** Made-to-order products were showing **100% gross profit** because cost was missing. Corrected, they show the true ~52%.
- **Model governance.** I audited an 880-measure model: **79% of its columns were unused**, and **60 of 103 reports** were candidates for archive.
- **Capacity incident response.** I used real-time alerting and the Capacity Metrics app to diagnose throttling, then wrote a remediation plan focused on cost.

---

## Case studies

Each case study follows the same structure: **Problem → Investigation → Root cause → Solution → Outcome → Lessons**.

| # | Case study | Focus | Key result |
|---|---|---|---|
| 1 | [DAX performance optimisation on a Direct Lake sales model](case-studies/01-dax-performance-optimisation.md) | DAX, Performance Analyzer, VPAX | 1.75× faster across 8 reports, identical results |
| 2 | [Sales reconciliation gap: duplicate rows and Direct Lake framing](case-studies/02-sales-reconciliation-direct-lake.md) | T-SQL, time travel, pipelines | Gap traced to 10 duplicated lines; prevention designed |
| 3 | [Blank COGS for made-to-order products](case-studies/03-blank-cogs-made-to-order.md) | Warehouse ETL, pipelines, testing | GP corrected from 100% to ~52%; regression caught and fixed |
| 4 | [Delivery distance to nearest DC and delivery mode mapping](case-studies/04-delivery-distance-and-mode.md) | Data modelling, geospatial SQL, DAX | 99.9% of delivery orders matched; 97/97 postcodes verified |
| 5 | [Fabric capacity throttling](case-studies/05-fabric-capacity-throttling.md) | Capacity admin, monitoring | Throttling diagnosed; plan prioritising scheduling and query cost over buying capacity |
| 6 | [Semantic model optimisation and governance review](case-studies/06-semantic-model-governance-review.md) | Model design, lineage, RLS | 79% unused columns found; 880 → ~400 measures planned |

## End-to-end project

| Project | Focus | Key result |
|---|---|---|
| [Sales semantic model, paginated report suite and interactive dashboard](projects/sales-reporting-end-to-end/README.md) | Requirements → model design → testing → 8 paginated reports → deployment pipeline → certification → app, access and subscriptions | Certified Direct Lake model (17 tables, 105 measures, 40-KPI framework) feeding daily and weekly trading packs |

**More work:** [Other projects](more-work.md) covers order-count ETL defects, a paginated-report bug fix, historical product status, a made-to-order tracker, stock measure fixes, an ERP migration impact assessment and more.

---

## Code samples

Rewritten examples of patterns I use. Every name and value in them is generic.

| Sample | What it shows |
|---|---|
| [`samples/dax/iterator-to-filter-rewrites.dax`](samples/dax/iterator-to-filter-rewrites.dax) | Turning `SUMX`/`FILTER` loops into storage-engine filters without changing results |
| [`samples/dax/last-complete-day-periods.dax`](samples/dax/last-complete-day-periods.dax) | WTD/MTD/YTD anchored on the last complete day, with a built-in test harness |
| [`samples/dax/model-validation-queries.dax`](samples/dax/model-validation-queries.dax) | Bridge-key coverage, blank-key and old-vs-new parity checks |
| [`samples/sql/haversine-nearest-dc.sql`](samples/sql/haversine-nearest-dc.sql) | Nearest distribution centre by straight-line distance, with a safe rebuild procedure |
| [`samples/sql/reconciliation-and-duplicate-checks.sql`](samples/sql/reconciliation-and-duplicate-checks.sql) | Store-level reconciliation, duplicate keys and time-travel queries |
| [`samples/sql/cost-fallback-snapshot.sql`](samples/sql/cost-fallback-snapshot.sql) | Date-ranged cost snapshot with a fallback for products without stock |
| [`samples/python/perf_analyzer_breakdown.py`](samples/python/perf_analyzer_breakdown.py) | Parses a Performance Analyzer export into per-visual engine vs wait time |

---

## How I work

1. **Find the right layer.** Report, then model, then warehouse procedure, then source. I compare at each layer until the gap appears.
2. **Test one hypothesis at a time.** Every theory gets a targeted query that can rule it out.
3. **Prove before changing.** I profile production read-only, keep write scripts in DEV and run parity checks that must return zero differences.
4. **Fix the cause in one place.** Logic moves to the warehouse when many measures depend on it.
5. **Separate technical fixes from business decisions.** Open definitions go to the business owner as a clear decision list.
6. **Leave it documented.** Every fix ships with design notes, validation evidence, a rollback path and a handover for engineering.

## Skills

| Area | Evidence |
|---|---|
| DAX performance tuning | Case studies 1, 6 |
| Root-cause analysis | Case studies 2, 3; [order-count defects](more-work.md#order-count-defects-in-the-sales-fact) |
| Data modelling | Case study 4; [historical product status](more-work.md#historical-product-status); [bridge table](more-work.md#sales-vs-plan-bridge-table) |
| Warehouse SQL / ETL | Case studies 2, 3, 4 |
| Fabric administration & monitoring | Case study 5 |
| Paginated reports (RDL) | [End-to-end project](projects/sales-reporting-end-to-end/04-reports-and-dashboard.md); [written sales report review](more-work.md#paginated-report-review) |
| Release management | [Deployment pipeline, certification, app, access, subscriptions](projects/sales-reporting-end-to-end/05-deployment-and-release.md) |
| Lineage & governance | Case study 6; [ERP migration impact](more-work.md#erp-migration-impact-assessment) |
| Stakeholder communication | Decision lists, business guides, incident notes in every case study |

---

## Contact

- LinkedIn: `in/namita-samant-2706b3129`
- Email: `namitasamant6@gmail.com`
