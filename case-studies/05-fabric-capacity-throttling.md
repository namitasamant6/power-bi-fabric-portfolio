# Case Study 5: Fabric Capacity Throttling

**Role:** Monitoring owner and analyst
**Stack:** Microsoft Fabric capacity administration, Fabric Activator, Capacity Metrics app, workspace monitoring (KQL), DAX Studio
**Period:** November – December 2026

## Summary

Real-time alerts I had built in **Fabric Activator** fired during peak trading hours. Across the shared production capacity, Fabric added **~61 minutes of delay** in the alert window. **~48 minutes** of that fell on the main sales model alone. Over 14 days, utilisation spiked up to **288%**, with failed operations. I worked out which throttling stage the capacity had reached, traced the load to its sources and produced a remediation plan that puts **scheduling and query cost before buying capacity**.

## Problem

| Alert | Severity | Scope | Delay |
|---|---|---|---|
| Throttling: capacity | Warning | Whole capacity | ~61 min |
| Throttling: item | Critical | Main sales model | ~48 min |

- Every report on the capacity slowed down during the busiest part of the day.
- Operations still finished ("Success") but late, so users saw spinning visuals.
- The capacity was **one stage away from rejecting** interactive requests.

## Analysis

### Throttling stages

Fabric **smooths** usage: interactive work over at least 5 minutes, background work over 24 hours. Borrowing too much future capacity triggers staged penalties:

1. Overage protection, with no user impact
2. **Interactive delay**, where queries finish late *(this incident)*
3. Interactive rejection
4. Background rejection

The alerts showed requests finishing late with status *Success*, which put the capacity in **stage 2**. Throttling lasted at least 1 h 43 min, which pointed to **sustained load, not a spike**.

### Tracing the load

1. **Capacity Metrics → Compute**: CU % over time for the window, looking for timepoints above 100%.
2. **Timepoint drill-through**: every interactive and background operation smoothed into that point.
3. **Rank items by CU**, then split interactive (report queries) from background (refreshes).
4. One spike traced to **4 XMLA read queries** (likely Excel) on the operations model, consuming a very large share of CU, and 2 of them failed.
5. **Profile the model**: Performance Analyzer and DAX Studio on the heaviest pages. This led to [Case Study 1](01-dax-performance-optimisation.md).

### Gaps in visibility

The Metrics app shows *which item* caused a spike, not the query text, client or error. I reviewed a draft request for admin action and mapped each question to the log event that answers it (QueryEnd, ExecutionMetrics, Error, storage engine scans). I wrote a starting **KQL** query with UTC conversion.

I also corrected two things in the draft: workspace monitoring needs **Contributor**, not Viewer, and it **cannot run alongside Log Analytics** on the same workspace.

## Root cause

Sustained midday demand exceeded the capacity's CU, driven by:

| Factor | Example |
|---|---|
| Refreshes during business hours | Large model refreshing hourly through the day |
| Expensive DAX | Row-by-row iterators over the full sales fact |
| Ad-hoc heavy queries | Excel/XMLA queries with no timeout |
| Concurrent users | Many managers opening the same dashboard after lunch |
| Shared workloads | Pipelines and notebooks on the same CU pool |

## Solution (ordered by cost)

1. **Move heavy refreshes off-peak** and stagger them. Use incremental refresh where near-real-time data is needed.
2. **Make queries cheaper**: base-measure rewrites, unused columns removed, fewer visuals per page, apply-button slicers.
3. **Separate workloads**: heavy notebooks and pipelines outside peak hours, or on a separate capacity.
4. **Guard rails**: lower the semantic model **query timeout from 3,600 s to 600 s**, turn on **surge protection** for background work and enable **workspace monitoring**.
5. **Scale up the SKU only if needed**, ideally only for the peak window.
6. **Early-warning alert**: CU % > 80% for 15 minutes, so the team acts before throttling starts.

## Outcome

- The alerts caught the incident **before users reported it** and pointed straight to the item most affected.
- A prioritised remediation plan, with admin actions (monitoring, timeout) written up for the platform team.
- It fed directly into the DAX optimisation that made sales reports **1.75× faster**.

## Lessons

- Item-level alerts show *where* the problem is, not just that something is wrong.
- Most throttling is fixed by changing *when* work runs and *how much each query costs*.
- Smoothing can hide sustained overload, so watch CU % trends, not just spikes.
