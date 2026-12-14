# End-to-End Project: Sales Semantic Model, Paginated Report Suite and Interactive Dashboard

**Role:** Power BI Developer (requirements, model design, report development, testing, deployment, release)
**Stack:** Microsoft Fabric (Warehouse, Direct Lake), Power BI semantic model, DAX, calculation groups, Power BI Report Builder (RDL), deployment pipelines, Power BI apps and subscriptions
**Period:** H2 2026

> All names, figures and identifiers are anonymised. See [CONFIDENTIALITY.md](../../CONFIDENTIALITY.md). Model statistics (table counts, row counts, measure counts) are real; business values are not shown.

---

## Summary

The business ran its daily and weekly trading reviews from reports built on a very large, general-purpose operations model. That model was slow, hard to change and missing some of the period logic the business needed.

I delivered a **dedicated Sales semantic model** and the reporting on top of it, end to end:

- **A focused Direct Lake model:** 17 tables, 105 measures, 5 calculation groups and a KPI framework of 40 KPIs. It was ported from the older model with documented logic gaps fixed.
- **A suite of 8 paginated reports:** 4 report designs, each in a *Written* and a *Delivered* version, scheduled daily and weekly to leadership and store management.
- **An interactive dashboard** that brings all 8 reports into one filterable view (prototype, see below).
- **Release management:** test model, UAT and business sign-off; deployment pipeline from Dev to Test to Prod; model certification; app publishing, access and subscriptions.

| | |
|---|---|
| **Model** | 3 fact tables (~41M sales lines, ~5.4M plan rows, ~2.1M traffic rows), 6 dimensions, 5 calculation groups, 2 KPI tables, 105 measures in 10 display folders |
| **Reports** | 8 RDLs, 158 DAX datasets, 144 matrices, 6 trading segments per report |
| **Run modes** | Daily (Tue–Sun, current week to yesterday) and Week-ending (Monday, last full week) |
| **Quality** | Reconciled to the warehouse by store and day; 177 test queries matched exactly after performance tuning |

---

## Project lifecycle

```mermaid
flowchart LR
    A[Discovery and<br/>requirements] --> B[Model design<br/>and gap analysis]
    B --> C[Build test model<br/>in Dev]
    C --> D[Testing and<br/>reconciliation]
    D --> E[Report<br/>development]
    E --> F[UAT and<br/>business sign-off]
    F --> G[Deployment pipeline<br/>Dev → Test → Prod]
    G --> H[Certify model<br/>publish reports]
    H --> I[Prod validation<br/>and go-live comms]
    I --> J[App, access<br/>and subscriptions]
    J --> K[Hypercare and<br/>improvements]
```

| Stage | What I did | Detail |
|---|---|---|
| 1. Discovery & requirements | Ran requirement sessions with sales leadership and finance; agreed KPI definitions, segments, period logic and delivery schedule | [01-requirements.md](01-requirements.md) |
| 2. Model design | Star schema on the warehouse, KPI table framework, report-period calculation groups; gap analysis against the older model | [02-model-design.md](02-model-design.md) |
| 3. Build & test | Built a test copy of the model, reconciled every KPI to the warehouse and the old model, tuned performance | [03-testing-and-uat.md](03-testing-and-uat.md) |
| 4. Reports | 4 report designs × Written/Delivered in Report Builder; interactive dashboard prototype | [04-reports-and-dashboard.md](04-reports-and-dashboard.md) |
| 5. Release | Sign-off, deployment pipeline, certification, prod validation, comms, app, access, subscriptions | [05-deployment-and-release.md](05-deployment-and-release.md) |

---

## Key design decisions

1. **A dedicated model instead of extending the operations model.** The sales reports needed only a fraction of an 880-measure model. A focused model is faster, easier to certify and safer to change.
2. **Port first, then fix, and label everything.** Every ported measure is marked *"ported unchanged"*. Every deliberate change is documented with its reason, for example the WTD fix for weeks that cross a month boundary, and the new QTD.
3. **A KPI table pattern.** 40 KPIs are rows in a table, resolved by one `SWITCH` measure, so a single report matrix can show any set of KPIs. New KPIs can be added as placeholders before their source exists.
4. **Report-period calculation groups.** Separate groups for the daily run (current week) and the Monday run (last full week) keep the report queries simple and stop today's partial data from leaking in.
5. **Retail calendar logic.** Last year is a 364-day offset, so weekdays align (Monday vs Monday), and it is deliberately documented so nobody "corrects" it to `SAMEPERIODLASTYEAR`.
6. **Validate before release, every time.** Parity queries that must return zero differences, reconciliation to the warehouse, then business UAT.

## Screenshots

**Interactive dashboard (prototype with mock data):** the KPI matrix mirrors the paginated reports.

![Dashboard by period](images/dashboard-by-period.png)

| By region & area | By category |
|---|---|
| ![By region](images/dashboard-by-region.png) | ![By category](images/dashboard-by-category.png) |

## Artifacts

| File | What it shows |
|---|---|
| [`dashboard/sales-performance-dashboard.html`](dashboard/sales-performance-dashboard.html) | Interactive dashboard prototype. Download it and open it in a browser |
| [`artifacts/model-key-dax.dax`](artifacts/model-key-dax.dax) | KPI table, report-period calculation groups, time intelligence fixes, LFL, budget, strike rate |
| [`artifacts/sample-week-ending-by-period.rdl`](artifacts/sample-week-ending-by-period.rdl) | One report section rebuilt with generic names, with formatting rules moved into report code |
| [`artifacts/test-cases.md`](artifacts/test-cases.md) | Test plan and test cases used before sign-off |
| [`artifacts/release-communication.md`](artifacts/release-communication.md) | Go-live communication template |

## Outcome

- Leadership and store management receive **consistent daily and weekly trading packs** from one certified model.
- The same KPI definitions are used for Written and Delivered sales, across 6 trading segments, by period, region, area and category.
- After tuning, report queries ran **1.75× faster** with identical results ([case study 1](../../case-studies/01-dax-performance-optimisation.md)).
- The model is **certified**, so other report authors can build on it instead of creating new copies.

## Lessons learned

- Gap analysis while porting pays off: two silent period-logic bugs were found and fixed because every measure was compared, not just copied.
- Hard-coded filters repeated in 158 datasets are a maintenance risk. The next step is to move exclusion lists into model flags, as shown in the sample RDL.
- Refresh order matters with Direct Lake. The model must refresh after all upstream loads, or reports go out with partial data.
- Test with the real schedule: the daily run, the Monday run and month/quarter starts each exercise different logic.
