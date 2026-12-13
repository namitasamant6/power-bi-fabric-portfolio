# Case Study 2: Sales Reconciliation Gap: Duplicate Rows and Direct Lake Framing

**Role:** Investigation lead
**Stack:** Microsoft Fabric Warehouse (T-SQL, time travel), Power BI Direct Lake, DAX
**Period:** November 2026

## Summary

An automated reconciliation check flagged a daily sales model as overstating one day's Delivered Sales by **~0.1%** across 9 of ~90 locations. A second model on the same warehouse, with identical DAX, was correct. I narrowed the gap from a red flag to **10 individual order lines** and proved the cause with **Fabric Warehouse time travel**. A load batch had inserted those lines twice, and the daily model was framed *before* a later deduplication step removed them. Then I designed pipeline changes so it cannot recur.

## Background

| Component | Refresh |
|---|---|
| Warehouse sales fact | Loaded 4×/day; deduplication runs as a later step |
| Daily sales model (Direct Lake) | Framed once, early morning; feeds a scheduled PDF to leadership |
| Operations model (Direct Lake) | Framed 4×/day |
| Reconciliation check | Compares each model with the warehouse by store × day |

In Direct Lake, a refresh (**framing**) pins the model to the table version that exists at that moment. Later warehouse changes stay invisible until the next frame.

## Investigation

I tested one hypothesis per step, from the measure down to single rows.

1. **Compare the DAX.** The measures were identical in both models apart from table names. Logic difference ruled out.
2. **Check the published report.** Its sections summed correctly, so the error was not in the report layout.
3. **Compare store totals.** DAX export vs T-SQL for all locations: exactly **9 stores** differed, matching the check's gap to the cent, all with the model higher.
4. **Test the refresh-lag theory.** I added a "changed after snapshot" column on Modified Date. 6 of 9 stores had no changes after framing. Ruled out.
5. **Match order by order.** One order per store (two at one store) showed exactly **double** the warehouse amount. None had been modified, cancelled or re-dated.
6. **Compare line by line.** In a three-line order only line 1 was doubled, so the duplication was **per row**, not per order or join.

| Hypothesis | Result |
|---|---|
| DAX differs between models | Ruled out |
| Late transactions after framing | Ruled out |
| Orders cancelled or re-dated | Ruled out |
| Product-table duplicates fanning out a join | Ruled out (refresh removed them) |
| **Fact rows duplicated at framing time, deleted later** | **Confirmed** |

## Root cause

1. A load batch the previous evening wrote 10 order lines **twice**, with the same Record Id, line number and amount (a retried batch or overlapping incremental window).
2. The daily model framed the table **with the duplicates**, and the morning report went out from it.
3. Deduplication later deleted the extra rows. **A delete leaves no Modified Date**, which is why change queries found nothing.
4. The Operations model reframed afterwards and stayed correct.

**Proof:** a time-travel query (`OPTION (FOR TIMESTAMP AS OF …)`) at the framing time returned two identical rows for each of the 10 lines. The current table returned one. The duplicates summed exactly to the gap. ([Query samples](../samples/sql/reconciliation-and-duplicate-checks.sql))

## Solution

**Immediate:** I reframed the model, then re-ran the store comparison. All locations matched.

**Prevention:**

| Change | Prevents |
|---|---|
| Trigger the model refresh from the pipeline **after** deduplication, not at a fixed time | Framing a dirty table version |
| Deduplicate inside the load (stage → dedupe → commit) | Duplicates ever being visible |
| Fail the load if any Record Id appears more than once | Silent duplicates downstream |
| Run reconciliation straight after the model refresh | Finding gaps only after the report has gone out |

**Communication:** a short incident note for report recipients stating the size of the error, the cause and that the data was corrected.

## Outcome

- Root cause proven at the row level, with Record Ids and timestamps handed to data engineering instead of "the numbers don't match".
- Leadership report corrected the same day.
- Refresh ordering redesigned to close the gap between dedup and framing.

## Lessons

- **Direct Lake framing is a snapshot.** Any cleanup after framing is invisible until the next refresh.
- **Deletes leave no trace in change columns.** Time travel shows what the table actually looked like.
- **Reconcile at the grain that isolates the problem:** store → order → line.
- **Check time zones early.** The warehouse was in UTC; schedules were in local time.
