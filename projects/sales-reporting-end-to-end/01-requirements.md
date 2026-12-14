# 1. Discovery and Requirements

[← Project overview](README.md)

## Business problem

- Daily and weekly trading reviews depended on reports built on a large, general-purpose operations model.
- Reports were slow, and some period logic was missing or wrong (no quarter-to-date; week-to-date broke when a fiscal week crossed a month boundary).
- Written sales (orders placed) and Delivered sales (revenue recognised) were reported inconsistently.
- Leadership wanted the same trading pack every morning, by segment, period, region and category, without manual work.

## Discovery approach

1. **Stakeholder sessions** with sales leadership, store operations and finance to understand how the trading packs are used and which decisions they drive.
2. **Review of existing reports and spreadsheets** to list every KPI in use and how each was calculated.
3. **KPI definition workshop** to agree one definition per KPI, documented in a KPI catalogue (category, name, formula, format, comparison basis).
4. **Gap analysis** of the existing model's logic against the agreed definitions (see [model design](02-model-design.md#gap-analysis)).
5. **Delivery requirements**: who receives which report, when and in what format.

## Functional requirements

| ID | Requirement |
|---|---|
| FR1 | Report **Written** and **Delivered** product sales with identical KPI sets and layouts |
| FR2 | Show 6 trading segments: Total Sales, Total Core, Core In-Store, Core Online, Online-only range, Total Digital |
| FR3 | Daily run (Tue–Sun): each day of the current fiscal week so far, plus WTD, MTD, QTD and YTD, **always up to yesterday** |
| FR4 | Monday run: the previous complete fiscal week, Monday to Sunday, plus WTD, MTD, QTD and YTD |
| FR5 | Breakdowns by region, area and product category |
| FR6 | Compare against last year (retail-aligned, Monday vs Monday), last week and budget |
| FR7 | Like-for-like (LFL) metrics that exclude stores without comparable trading periods, using a business-maintained exceptions list |
| FR8 | In-store traffic and strike rate (share of visitors who buy) for store segments |
| FR9 | Red / amber / green status on variance KPIs |
| FR10 | Exclude non-product categories (services, delivery, giveaways) from product sales |

## KPI catalogue (summary)

40 KPIs in 4 categories, each with a Written and a Delivered version.

| Category | Example KPIs |
|---|---|
| Gross Margin | GM $ TY / LY, GM $ Var LY %, GM % TY / LY, LFL GM, budget and reforecast GM |
| Product Sales | Sales $, Sales $ LW, Sales $ LY, Var LY %, LFL $, LFL % |
| Budget & Reforecast | Budget $, Budget Var %, Reforecast $, Reforecast Var % |
| Other Metrics | In-store traffic (TY, LY, LFL), strike rate (TY, LW, LY), transactions, ATV, units |

Some KPIs were agreed but had no data source yet. They were added as **placeholders** in the KPI table, so they could be switched on later without changing any report.

## Non-functional requirements

| Area | Requirement |
|---|---|
| Timeliness | Reports available each morning before trading reviews |
| Consistency | One certified model as the single source for all sales trading reports |
| Performance | Scheduled reports must render reliably without straining the shared capacity |
| Security | Internal distribution only; access managed through groups and an app |
| Maintainability | Documented measures (descriptions, display folders), version-controlled changes, deployment pipeline |

## Out of scope (phase 1)

- Store-level row-level security (data is shared internally at network level)
- Real-time intraday reporting (covered by a separate report)
- Placeholder KPIs whose source data was not yet available
