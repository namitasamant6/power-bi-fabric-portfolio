# 4. Reports and Dashboard

[← Project overview](README.md)

## Paginated report suite

**4 report designs**, each built twice (**Written** and **Delivered** sales), giving **8 RDLs**. All are built in Power BI Report Builder on the certified Sales model.

| # | Report | Run | Layout | Datasets per version |
|---|---|---|---|---|
| 1 | **Daily Sales by Period** | Tue–Sun | Days of the current week so far + WTD, MTD, QTD, YTD, for 6 segments | 7 |
| 2 | **Week Ending Sales by Period** | Monday | Mon–Sun of last week + WTD, MTD, QTD, YTD, for 6 segments | 7 |
| 3 | **Daily Sales by Region & Category** | Tue–Sun | Daily, WTD, MTD and YTD pages, each by region, area and category, for each segment | 49 |
| 4 | **Week Ending Sales by Region & Category** | Monday | Last week by region, area and category, for each segment | 13–19 |

**Totals across the suite:** 158 DAX datasets and 144 matrices.

### Segments (one section per segment)

Total Sales · Total Core · Core In-Store · Core Online · Online-only range · Total Digital

Each segment applies a consistent combination of channel, drop-ship and plan-portfolio filters, so actuals and budget always describe the same slice.

### Report design

- **One query per section** returns *KPI rows × period columns* from the KPI table and a report-period calculation group.
- **One matrix per section**, grouped by KPI category and KPI, with periods as columns.
- **Formatting rules by KPI type:** percentages to 1 decimal place, values with thousand separators, zero or blank values hidden.
- **RAG colouring** on variance KPIs: green when on or above the comparison, amber within 5% below, red more than 5% below.
- **Footer:** run time, data source and a confidentiality notice, plus a business note on LFL store coverage.
- Region and category queries return the breakdown and a **total row** in one query, so the total always reconciles to its parts.

A sanitised example section: [artifacts/sample-week-ending-by-period.rdl](artifacts/sample-week-ending-by-period.rdl).

### Improvements made in the portfolio version

The sample RDL shows two refactors I recommend for the production suite:

1. **Centralised formatting in report code.** The production reports repeat long `IIF` blocks for format, weight and colour in every matrix cell. The sample moves them into three functions (`FormatKpi`, `IsVarianceKpi`, `KpiColour`), so a threshold change is made once.
2. **Time zone handling.** The production footer adds a fixed number of hours to the service time, which is wrong during daylight saving. The sample uses a time-zone-aware conversion.
3. **Filters as model flags.** Exclusion lists (non-product categories, placeholder KPIs) are repeated in all 158 datasets. The sample filters on model flags instead (`Is Product Category`, `Is Placeholder`).

---

## Interactive dashboard (prototype)

> **Status:** concept prototype built for this portfolio with **mock data**. It shows how the 8 paginated reports can be combined into one interactive Power BI report on the same model.

**Open it:** download [`dashboard/sales-performance-dashboard.html`](dashboard/sales-performance-dashboard.html) and open it in any browser. It needs no install or internet connection.

### What it combines

| Dashboard control | Replaces |
|---|---|
| **Sales basis:** Written / Delivered | The Written and Delivered versions of each report |
| **Run mode:** Daily / Week ending | The daily (Tue–Sun) and Monday reports |
| **Tabs:** By Period / By Region & Area / By Category | The "by period" and "by region & category" designs |
| **Segment** selector | The 6 segment sections in every report |
| **Period** selector | The Daily / WTD / MTD / QTD / YTD pages |
| **Region** and **Category** filters | New: drill to a single region or category |

### Features

- **KPI cards:** sales vs LY, vs budget, GM %, transactions, ATV, strike rate.
- **KPI matrix** with the same KPI catalogue and RAG rules as the paginated reports.
- **Sales vs budget chart** by day, region, area or category, colour-coded by budget variance.
- Traffic and strike rate shown only for segments where they apply.

![By period](images/dashboard-by-period.png)

### Power BI build approach

To build it on the real model, I'd use:

- Field parameters or a disconnected selector for Written/Delivered, switching between the two KPI tables.
- The existing report-period calculation groups as the period selector.
- Bookmarks or page navigation for the three views.
- Conditional formatting rules equivalent to the RDL RAG thresholds.
- Drill-through from the dashboard to the paginated report for print-ready output.
