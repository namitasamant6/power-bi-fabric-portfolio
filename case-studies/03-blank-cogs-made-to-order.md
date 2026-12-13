# Case Study 3: Blank COGS for Made-to-Order Products

**Role:** Investigation lead, test design, validation, stakeholder communication
**Stack:** Microsoft Fabric Warehouse (T-SQL), Data Factory pipeline, Power BI semantic model
**Period:** November – December 2026

## Summary

Made-to-order (MTO) products sold before their first stock receipt showed **blank COGS and 100% gross profit** in sales reporting. In a one-week sample of 15 products, about half the true cost was missing, and GP should have been **~52%**. I traced the gap from the DAX measure through the warehouse to its source and designed a cost fallback, which passed seven validation checks. When the fix **disappeared after the weekend load**, I found the pipeline was not using the corrected view and got the logic moved into the step that actually builds the table.

## Problem

- MTO lines showed blank Written COGS and 100% GP in weekly, MTD and YTD reporting.
- The business was increasingly selling imported MTO items before the first purchase order arrived, so the gap was **growing**.
- First clue: a product-level GP measure (using the product master's landed cost) was correct. Only **sales-line** COGS was missing.

## Investigation

I worked backwards one layer at a time with three test products:

1. **Measure.** COGS summed a fact column, so blank meant NULL in the fact, not 0.
2. **Product master.** Every product had a valid Base Landed Cost. The master data was correct.
3. **Sales lines.** Written COGS was NULL on every line. A different cost column held the intercompany *wholesale* price, so using it as a substitute would have **understated GP**.
4. **Cost view.** It fed the wholesale cost, not COGS. Not the cause.
5. **Load procedure.** COGS was set by an UPDATE that joined to a **date-ranged landed-cost snapshot** on order date. With no snapshot row for the date, COGS stays NULL. There was no fallback.
6. **Snapshot coverage.** None of the 15 products had a snapshot row on its sale date.
7. **Snapshot source.** The snapshot was built **only from the daily inventory snapshot**.
8. **Why products were missing.** Web MTO orders enter inventory the day *after* the sale. Store MTO orders (intercompany POs) never enter it before receipt.

## Root cause

Landed cost for sales COGS came only from inventory, and MTO products are sold **before they exist in inventory**. Where cost existed it was correct; only coverage was missing.

## Options and decision

| Option | Pros | Cons |
|---|---|---|
| Fallback UPDATE in the load procedure | Small | Fixes two columns only; copied into every load variant |
| **Fallback rows in the snapshot (chosen)** | Fixes the source once; real cost still wins from its first date | Wider reach, so it needed a dependency check |
| Fallback in DAX | Immediate | Logic duplicated per measure, outside the warehouse |

I rejected two alternatives: using the wholesale cost (wrong value) and adding MTO products to inventory (distorts stock on hand).

**Business rules agreed before build:** use the Base Landed Cost held at refresh time, and don't restate pre-receipt sales once actual cost is known. I raised it as a user story with **five acceptance criteria**.

## Implementation and testing

The snapshot logic unions inventory-based cost rows with a **fallback row per product** that covers dates before its first stock receipt. It uses `LEAD()` to build contiguous date ranges. ([Pattern sample](../samples/sql/cost-fallback-snapshot.sql))

| Check | Result |
|---|---|
| Test products have fallback rows | Pass |
| Existing rows unchanged (`EXCEPT`) | 0 differences |
| New rows are fallback only | 0 exceptions |
| No gaps or overlaps in date ranges | 0 rows |
| Simulated COGS equals Base Landed Cost × qty | Exact match |
| Sales lines still without cost | 0 |
| Row count change | +0.6%, as expected |

One check returned 227K "multi-matches". Because the gap/overlap test had already proved one cost row per product-date, I traced this to **my own query** grouping on a non-unique key, not a defect.

## Production regression and second fix

The fix worked on Friday and was **gone by Monday**. A newly sold MTO product showed 100% GP again.

| Check | Finding |
|---|---|
| View contains the fallback | Yes |
| Snapshot table rebuilt over the weekend | Yes |
| Fallback row in the table for the new product | **No** |
| Fact load order | Correct |

A side-by-side query of the **view vs the table** for the same product settled it. The view had the fallback; the table did not. The pipeline's script activity held **its own copy** of the old SELECT and never used the view. Friday's success had come from a manual rebuild.

**Second fix:**
1. Point the pipeline step at the view, so the logic lives in one place.
2. Add a safety-net UPDATE in the load procedure so COGS can never stay NULL.

Two false starts along the way: one check ran against an outdated warehouse copy (caught with `sys.objects` and `MAX(order date)`), and one confirmed the fix was not reaching the report yet.

## Outcome

- COGS falls back to Base Landed Cost until real inventory cost exists, so GP for MTO sales is correct.
- The cost logic now lives in **one place** that production actually uses.
- A safety net prevents silent NULL COGS in future.

## Lessons

- **Verify what production actually runs.** A correct view is useless if the pipeline does not read it.
- Write acceptance criteria and checks before the build, so the fix is tested against the rule.
- When a check looks wrong, test your own query before blaming the data.
