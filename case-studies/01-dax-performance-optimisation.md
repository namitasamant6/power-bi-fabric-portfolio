# Case Study 1: DAX Performance Optimisation on a Direct Lake Sales Model

**Role:** Power BI Developer (analysis, rewrites, validation, sign-off review)
**Stack:** Microsoft Fabric, Power BI Direct Lake, DAX, DAX Studio, VertiPaq Analyzer, Performance Analyzer, Python
**Period:** November – December 2026

## Summary

The core sales measures in a Direct Lake model looped over a ~41M-row sales fact one row at a time. Those measures fed 120+ others, so every sales report was slow, and the load contributed to capacity throttling. I rewrote the base measures as storage-engine filters with identical results. Across **177 test queries in 8 paginated reports**, total query time fell from **1,576 s to 899 s (1.75× faster)**. 39 queries ran at least 2× faster, and the best ran **13.6×** faster. The rewrite was approved for production.

## Problem

- A store sales page took **~2.9 s** to refresh. One matrix visual took 95% of that time.
- Two card visuals each took over 1 s, though they were trivial measures.
- Scheduled paginated reports were slow, and heavy queries on the shared capacity contributed to throttling (see [Case Study 5](05-fabric-capacity-throttling.md)).

## Investigation

### 1. Find the slow visual (Performance Analyzer)

I exported a page refresh from Performance Analyzer as JSON and parsed it with Python ([sample](../samples/python/perf_analyzer_breakdown.py)). The script rebuilds the event tree for each visual: *Visual → Query → Execute DAX Query → Execute Query (engine) → Render*.

| Finding | Evidence |
|---|---|
| The matrix is the expensive query | 1,487 ms inside the engine; 14 measures per store under 9 filters |
| The cards *look* slow but are cheap | 7–13 ms engine time; ~1.2 s spent **queued** behind the matrix |
| The other 13 visuals send no DAX | Slicers, images and text: render time only |

Separating **engine time from wait time** meant effort went to the matrix, not the cards.

### 2. Explain why (model metadata)

Performance Analyzer shows *which* query is slow, not *why*. I exported the model with VertiPaq Analyzer and traced measure dependencies:

- All 16 matrix measures rest on **two base measures**: Written Sales and Written COGS.
- Written Sales used `SUMX` + `IF` per row, plus two `DATEDIFF(RELATED(...))` calls per row for like-for-like (LFL) store logic.
- Written COGS used `FILTER` over the entire fact table.
- Time-intelligence calculation items (LY, CY vs LY %, and others) re-ran the base logic **~15 times per matrix row**.
- Four unused text/ID columns on the fact table took ~7.8 GB of the ~15 GB estimated size. In Direct Lake that means memory pressure and a risk of falling back to DirectQuery.

## Root cause

| # | Cause | Effect |
|---|---|---|
| 1 | Row-by-row iterators where a column filter would do | Formula engine evaluates millions of rows |
| 2 | LFL date logic computed per row at query time | Most expensive work, repeated on every query |
| 3 | `FILTER` over a whole fact table | Engine materialises and tests every row |
| 4 | Calculation items multiply base-measure calls | Causes 1–3 repeated ~15× per cell |
| 5 | Wide fact table with large unused columns | Slower cold loads, eviction risk |

## Solution

The rewrites keep **measure names and business logic unchanged**, so the 120+ dependent measures speed up without being touched. ([Pattern sample](../samples/dax/iterator-to-filter-rewrites.dax))

| Original pattern | Rewrite |
|---|---|
| `SUMX(fact, IF(GL IN {…}, amount))` | `CALCULATE(SUM(amount), KEEPFILTERS(GL IN {…}))`: one storage-engine scan |
| `RELATED` + `DATEDIFF` per row for LFL | LFL test evaluated once per distinct (LFL start, LFL end, date) group, then applied as a filter |
| `SUMX(FILTER(fact, A && B), SWITCH(…))` | Three disjoint `CALCULATE(SUM())` sets added together |
| `FILTER` on the 5.4M-row plan table | Column filters with `KEEPFILTERS` |
| Nested `FILTER` in MTD/QTD/YTD items (~12.6M evaluations) | Inner value computed once in a `VAR` |

**Longer term:** precompute an `Is LFL` flag and GL mapping in the warehouse, so both sales models read one set of rules and no date logic runs at query time.

## Validation

- A **parity script** compares old and new measures by store for the last full week and returns only differing rows. An empty result means it is safe to deploy.
- **177 queries** across all 8 paginated reports returned identical results.
- DAX Studio Server Timings confirmed the move from formula-engine to storage-engine work.

## Outcome

| Metric | Before | After |
|---|---|---|
| Total query time, 8 reports | 1,576 s | **899 s (1.75×)** |
| Queries ≥ 2× faster | n/a | **39** |
| Best single-query speed-up | n/a | **13.6×** |
| Result differences | n/a | **0** |

## Logic issues found along the way

A close read of every measure surfaced problems that would make figures disagree, separate from speed:

1. **Three different "last year" rules** across calculation items (364-day shift vs fiscal day of year vs a mix).
2. **GP mixed LFL sales with non-LFL cost**, which understated GP when LFL was selected.
3. **Traffic LFL measures** filtered the sales table, so the LFL filter never reached the door-count fact.
4. Edge cases in LFL day boundaries and stores with blank LFL end dates.

Each was raised as a **business decision**, not changed silently.

## Lessons

- Fix the base measure first. One slow measure called 15× does more harm than any single visual.
- Prefer filters over iterators. Most `SUMX`/`IF` and `FILTER` patterns have an equivalent `CALCULATE` form.
- In Direct Lake, push row-level logic (such as LFL flags) into the Delta table.
- Performance reviews surface logic bugs, so read every measure.
