# 2. Semantic Model Design

[← Project overview](README.md)

## Overview

| Property | Value |
|---|---|
| Storage mode | **Direct Lake** on a Fabric warehouse (calculation groups and KPI tables are calculated) |
| Tables | 17: 3 facts, 6 dimensions, 5 calculation groups, 2 KPI tables, 1 measures table |
| Measures | 105, organised in 10 display folders; 71 have descriptions |
| Relationships | 12 (all single-direction, one-to-many; 1 inactive for the financial date) |
| Largest table | Sales fact, ~41M rows |

## Star schema

```mermaid
erDiagram
    DATE ||--o{ SALES : "order date (active)"
    DATE ||--o{ SALES : "financial date (inactive)"
    STORE ||--o{ SALES : ""
    PRODUCT ||--o{ SALES : ""
    COMPANY ||--o{ SALES : ""
    DATE ||--o{ PLAN : ""
    STORE ||--o{ PLAN : ""
    COMPANY ||--o{ PLAN : ""
    DATE ||--o{ TRAFFIC : ""
    STORE ||--o{ TRAFFIC : ""
    COMPANY ||--o{ TRAFFIC : ""
    STORE ||--o{ LFL_EXCEPTIONS : "store code"

    SALES {
        int OrderDateKey
        int StoreKey
        string ProductKey
        decimal LineAmountExTax
        decimal Cost
        int WrittenOrderCount
        int DeliveredOrderCount
        string Channel
        bool IsDropship
        string GLAccount
    }
    PLAN {
        date Date
        string Scenario
        string Metric
        string Category
        string Channel
        string Portfolio
        decimal Amount
    }
    TRAFFIC {
        date TrafficDate
        int StoreKey
        int HourlyCount
        bool IsPreferredCounter
    }
```

Plus disconnected or helper tables:

| Table | Purpose |
|---|---|
| **KPI Table** / **KPI Table (Written)** | 40 KPI rows (category, sort, name, ID) used to lay out every report matrix |
| **LFL Selection** | Lets users switch between all stores, LFL only and non-LFL |
| **Time Intelligence** (calc group, 9 items) | Current, WTD, MTD, QTD, YTD, LY, LW, CW vs LW %, CY vs LY % |
| **4 report-period calc groups** (12 items each) | Mon–Sun, Total Week, WTD, MTD, QTD, YTD for the daily run and the Monday run, for Written and Delivered |
| **_Measures** | Home table for all 105 measures |

## Key design patterns

### KPI table and a single resolver measure

Each KPI is a row. One measure (`KPI Value`) uses `SWITCH` on the KPI ID to return the right measure. Zeros become blank, so empty KPIs disappear. The result:

- A report matrix needs **one query** per section: KPI rows × period columns.
- KPIs not yet sourced exist as placeholders and can be switched on with **no report change**.
- Written and Delivered have parallel KPI tables, so all reports are structurally identical.

### Report-period calculation groups

| Group | Run | Week | Periods to yesterday |
|---|---|---|---|
| Daily (Delivered) | Tue–Sun | Current fiscal week | WTD, MTD, QTD, YTD |
| Week ending (Delivered) | Monday | Previous fiscal week | WTD, MTD, QTD, YTD |
| Daily (Written) | Tue–Sun | Current fiscal week | WTD, MTD, QTD, YTD |
| Week ending (Written) | Monday | Previous fiscal week | MTD/QTD/YTD anchored on complete weeks |

Using `Relative Date <= -1` and relative fiscal week columns means the reports never include today's partial data.

### Retail calendar

- **LY = 364-day shift**, so weekdays line up. Documented in the item itself so it is not "corrected" later.
- Fiscal weeks, months, quarters and years come from the warehouse date dimension, including relative columns refreshed daily.

### Like-for-like

- LFL eligibility uses each store's LFL start and end dates.
- A **business-maintained exceptions table** removes stores with refits, relocations or closures.
- Users can choose LFL / non-LFL / all through a selection table.

### Budget without a physical relationship

The plan fact is at category grain. Budget measures filter it from the product dimension with `TREATAS`, avoiding a many-to-many relationship.

## Gap analysis

The model was **ported from the older operations model**, and every measure and calculation item was compared rather than copied.

| Gap | Old behaviour | New behaviour |
|---|---|---|
| WTD across a month boundary | Filtered fiscal month + day of month, which **truncated** weeks that span two months | Filters fiscal week + relative date |
| No QTD | Not available | New QTD item using fiscal quarter columns |
| Period definitions spread across reports | Each report applied its own date filters | Report-period calculation groups shared by all reports |
| Undocumented measures | No descriptions | Descriptions, `ported unchanged` labels and display folders |
| Format strings | Inconsistent | Standardised (currency, percentages to fixed decimals) |

## Measure organisation

| Display folder | Contents |
|---|---|
| 01 Delivered | Core delivered sales, GP, ATV, strike rate; LY, LW, CY vs LY, WTD/MTD/YTD |
| 02 Written | The same for written sales |
| 03 Budget & Reforecast | Store and category budgets, targets, reforecast, placeholders |
| 04 LFL | LFL sales, GP and traffic, with LY and variance |
| 05 Traffic | In-store traffic, LY, variance |

Key DAX: [artifacts/model-key-dax.dax](artifacts/model-key-dax.dax)
