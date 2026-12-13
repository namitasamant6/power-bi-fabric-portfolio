# Case Study 6: Semantic Model Optimisation and Governance Review

**Role:** Reviewer and model owner
**Stack:** Power BI / Fabric Direct Lake, DAX Studio, VertiPaq Analyzer, Python (Jupyter), Power BI REST/report metadata
**Period:** November 2026

## Summary

The main operations semantic model worked, but it was slow, too wide and had no clear ownership: **45 tables, 1,209 columns, 880 measures, 94 relationships**. I ran a full audit of every object and every report that uses it. **79% of columns were unused.** **14 core measures fed 120+ others** with row-by-row logic. Customer PII was visible to every user. The review produced a prioritised plan for a model **40–50% narrower with about half the measures**, plus an object-level inventory the team could work through.

## Problem

- Sales visuals were slow and used large amounts of capacity.
- Nobody could safely say which columns or measures were still needed.
- 100+ reports across 15 workspaces were built on the model, many no longer used.

## Investigation

1. **Extracted the model** with DAX Studio (VPAX) and parsed every measure, column and relationship.
2. **Built a measure dependency graph** to see which base measures feed the most others.
3. **Scanned 103 reports** in 15 workspaces to see which columns and measures each live report actually uses.
4. **Checked Direct Lake specifics**: views falling back to DirectQuery, Delta file health (segment sizes, deleted rows) and on-demand column loading.
5. Built a **column impact notebook** that lists, before anything is hidden, every model object and every report page, visual and filter that references a column.

## Findings

| # | Finding | Priority |
|---|---|---|
| 1 | 14 core sales measures used `SUMX` + `IF` + `DATEDIFF` + `RELATED` per row, with hard-coded GL lists. Two of them fed 120+ measures each | Critical |
| 2 | 87 measures `FILTER` a whole fact table; 76 iterate facts per row; 12 use `SUMMARIZE` with measures over a 133M-row snapshot | High |
| 3 | **952 of 1,209 columns (79%)** unused by any measure, relationship, sort or hierarchy | High |
| 4 | 6 orphaned or empty tables, including a 6.4M-row legacy table | High |
| 5 | 394 one-line wrappers over the time-intelligence group, 8 exact duplicates, 58 test/WIP measures, 115 unreferenced hidden measures | Medium |
| 6 | 63 of 94 relationships on text keys; some bi-directional, many-to-many and fact-to-fact | High |
| 7 | A key fact split into 137 small segments; another holding 16.7M deleted rows | High |
| 8 | **Customer PII visible to all users.** An RLS mapping table existed but no roles were defined | High |

**Report classification:** 103 reports → 31 Active, 5 Review, **60 Archive**, 6 to confirm, 1 test. Usage analysis then counted only live reports.

## Recommendations

1. **Move business logic into the warehouse**: LFL flags and a GL-account mapping on the sales fact.
2. **Rewrite the base measures as filtered sums**, so the ~125 dependent measures speed up untouched (delivered for the sales model in [Case Study 1](01-dax-performance-optimisation.md)).
3. **Remove unused columns safely**: hide first, check Excel usage, then remove. Retire wrapper, duplicate and WIP measures (**880 → an estimated 350–450**).
4. **Fix Delta health** (compaction, V-Order) and replace views with tables to avoid DirectQuery fallback.
5. **Add RLS** for customer PII.
6. **Validate every rewrite** for parity and time it with DAX Studio Server Timings.

## Deliverables

- Optimisation review document with priorities and an effort/impact view
- **Object inventory**: every object with usage, flags, priority and suggested action (three versions as the review progressed)
- Report classification workbook with a decision column
- Column impact notebook, reusable before any future clean-up

## Outcome

- A clear, evidence-based plan with the highest-impact work first (14 measure rewrites).
- A security gap (PII without RLS) surfaced and prioritised.
- Clean-up that was risky became safe, because every change can be checked against real report usage first.

## Lessons

- Measure dependencies tell you where to start: fixing 14 measures speeds up 125.
- Usage data turns "we can't touch it" into a checklist.
- Governance reviews find security issues as well as performance ones.
