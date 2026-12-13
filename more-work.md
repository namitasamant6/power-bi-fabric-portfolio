# Other Projects

Shorter write-ups of further work from the same period. Names and figures are anonymised as described in [CONFIDENTIALITY.md](CONFIDENTIALITY.md).

---

## Order-count defects in the sales fact

**ETL root-cause analysis · T-SQL**

Some sales orders had a Written Order Count above 1 when it should be exactly 1. The counting logic was correct; **two load defects** broke it:

| Root cause | Share of affected orders | Impact |
|---|---|---|
| The incremental load reloaded only recently modified lines. A new line added to an old order became the "first" line and got count 1, while the old counted line, outside the window, kept its 1 | ~85% | Order counts overstated |
| Exact duplicate rows within one load: a fan-out `LEFT JOIN` in staging, plus a post-insert update procedure duplicating drop-ship lines | ~15% | Every measure on those lines doubled |

I ruled out causes one by one in SQL (cross-company orders, hidden key differences, source duplicates) and traced each order's load history.

**Proposed fix:** recount every row of each order in the batch after insert; run a one-off correction for history; fix the join; change `RANK()` to `ROW_NUMBER()`; add post-load alerts on duplicates or count > 1.

---

## Paginated report review

**RDL · DAX reconciliation**

An intraday written-sales PDF (sent 4× a day) showed impossible totals, such as a budget % of −68% and a weekly strike rate of 20% when daily rates were 44–51%.

- I traced all **35 datasets** to model measures and rebuilt the report logic beside the model measures in a DAX reconciliation script.
- Every value gap came from one **deliberate** report filter (excluding service categories), so the underlying data was correct.
- I fixed **7 calculation bugs** in the RDL: week-to-date totals compared against full-week budget, wrong denominators, −100% on future days, strike rate averaged instead of recalculated, a broken currency format across 265 cells, a mismatched digital % and divide-by-zero errors.
- I raised **2 definitions** for the business, because two reports used different GL accounts and exclusion lists for "written sales".
- Recommended consolidating 35 datasets to about 8 (28 were per-state copies).

---

## Historical product status

**Data modelling · warehouse design**

Reports used a product's *current* lifecycle status and ABC grade. A product that was NEW in January and RUN OUT now showed RUN OUT for every past week.

- Read-only tests showed one status per product per day, so I set the grain at **product × fiscal week**, using the weekly closing status to avoid double counting.
- **94.5% of sales value** has true weekly history; the remainder is service items or drop-ship without snapshots.
- Designed a weekly status dimension with a composite key, plus a nightly change-only log so products with no snapshot build real history from go-live.
- The status rule chain is: service item → weekly snapshot → change log → previous week → next week → current status.
- Tables are refreshed in place, never dropped, because dropping breaks Direct Lake.
- Business decisions were confirmed with the planning team, and the design was handed to data engineering with a build guide.

---

## Made-to-order tracker and backlog

**Supply chain reporting · SQL · Power BI**

A manually maintained Excel tracker (ERP and freight-platform exports joined by XLOOKUP each day) was redesigned as a Power BI report fed from the warehouse.

- Rebuilt the ERP sales-order report query on warehouse copies, so no new extract was needed, and mapped every Excel field to its source.
- Proved that **Cargo Ready Date is not in the ERP**. I searched every date column on 5 tables, with a control search that did find the ship date.
- Built a settings table, an order-line view with 8 stages and delivery-deadline risk, a daily snapshot for trends and an Import-mode report with drill-through.
- Produced a one-off backlog of **~930 open lines** by status bucket and age for the business.

---

## Stock measure fixes and phantom stock-in-transit

**DAX · inventory**

- In multi-day views, product and location rows showed stock that had already sold out and didn't add up to the total. The cause was each row picking its **own** last snapshot date.
- Fixed with a helper measure that finds one common latest snapshot date for the selection. Only the first line of each affected measure changes.
- Found **51 stock measures** with `INFO.MEASURES()` and triaged them: 41 update, 5 review, 5 leave.
- Explained a stock-in-transit discrepancy as exactly **100 "phantom" products** that had stock earlier in the period but none on the reporting date. The matching products differed by $0.

---

## ERP migration impact assessment

**Lineage · governance**

The question was which key reports would break if new-ERP data changed or was removed.

- Extracted every visual, filter and report measure from 5 reports, traced each through nested measures to tables, and then through warehouse procedures to source schemas.
- Proved that legacy and new ERP tables, which share names, were different by checking for export-only columns and source stamps.
- **Result:** only 1 of 5 reports (**6 of 355 visuals**) depends on new-ERP data. The main risk is **silent understatement**: totals would drop without any error.
- Found further ETL bugs along the way: an incremental delete/insert mismatch that duplicates late-updated claims, a full reload that would drop franchise sales, and visuals referencing deleted measures.

---

## Sales vs plan bridge table

**Data modelling · DAX validation**

Sales vs plan visuals were misaligned because each fact table had its own copy of shared attributes (channel, drop-ship label, GL account).

- Validated a bridge table before changing anything visible: **0 unmatched keys, 0 blank keys, unique key**. A separate blank-key check was needed because `EXCEPT` can't see blanks behind the virtual blank row.
- Hid the duplicate columns so authors can't reintroduce the problem, and assessed RLS, downstream reports and Excel users, with a documented rollback.

---

## Week-to-date "last complete day" fix

**DAX · calculation groups**

On Mondays the daily sales report's WTD showed one day of the new week instead of the full prior week.

- Built an anchor-date measure (the last complete day) that every WTD/MTD/QTD/YTD item derives from, delivered as a calculation group.
- Added a **test harness**: a disconnected "simulated run date" table lets any date be tested in Desktop and falls back to `TODAY()` in production.
- A later fix capped only the this-year rows at yesterday, leaving last-week and last-year comparisons as full periods. It also accounted for the service running on UTC.

---

## Store conversion model guide

**Documentation · semantic model**

Wrote a full rebuild guide for a store-conversion model and its 9-page report. The model measures how many visitors buy and whether floor staffing changes that. The guide covers lineage (door counters + POS + workforce clock-ins through bronze → silver → gold), every column, measure and page, business rules and the gotchas that cause mismatches.

---

## Smaller tools

| Tool | Purpose |
|---|---|
| Column impact notebook (Python) | Before hiding columns, lists every model object and report visual that uses them |
| Door count checker (Python) | Recomputes a store's daily traffic from a raw export, converting UTC epoch time to local time |
| Finance date-table validation | Recomputed all 91 rows of a manually supplied fiscal calendar; found NULL relative columns and a caption format mismatch before load |
| Dev/prod model sync | Compared VPAX exports object by object to bring a dev model in line before pipeline deployment |
| Reusable AI skill for SQL/DAX/Fabric work | Encodes my working method: identify the engine, confirm grain and keys, then propose a validation query |
