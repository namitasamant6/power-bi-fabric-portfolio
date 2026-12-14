# 5. Deployment and Release

[← Project overview](README.md)

## Environments and deployment pipeline

```mermaid
flowchart LR
    subgraph DEV[Development workspace]
      M1[Sales model - test copy]
      R1[8 RDLs]
    end
    subgraph TEST[Test / UAT workspace]
      M2[Sales model]
      R2[Reports for UAT]
    end
    subgraph PROD[Production workspace]
      M3[Sales model - Certified]
      R3[Published reports]
    end
    DEV -- deploy --> TEST -- deploy after sign-off --> PROD
    PROD --> APP[Power BI app<br/>audiences]
    PROD --> SUB[Email subscriptions<br/>daily and Monday]
```

| Step | Action | Check |
|---|---|---|
| 1 | Compare Dev and Prod models object by object (VPAX / model compare) | Only intended changes are deployed |
| 2 | Deploy model Dev → Test with the deployment pipeline (identical item names across stages) | Pipeline compare view shows expected differences only |
| 3 | Deployment rules point each stage at the right warehouse and the reports at the right model | Reports in Test query the Test model |
| 4 | UAT in Test; business sign-off recorded on the ticket | Sign-off before any prod change |
| 5 | Deploy Test → Prod outside business hours | No change to existing prod reports during trading |
| 6 | Refresh (frame) the Direct Lake model after the deployment | Model reflects the latest warehouse data |

## Certification

- Requested **Certified** endorsement for the production Sales model through the tenant's certification process.
- Certification criteria met: documented measures and descriptions, reconciliation evidence, an owner and support contact, deployment through the pipeline only.
- Report authors were directed to the certified model and **Build permission** was granted to approved authors, so new reports reuse the model instead of copying it.

## Publishing reports to production

1. Published the validated RDLs from Dev, through Test, to the production workspace.
2. Confirmed each report's data source points at the **production** certified model.
3. Removed or retired the superseded reports after the parallel run.

## Production validation

| Check | Method |
|---|---|
| Reports render for both run modes | Ran each report for a daily and a Monday scenario |
| Numbers match the warehouse | Store × day reconciliation on prod |
| Numbers match UAT | Same day compared in Test and Prod |
| Refresh order | Model refresh runs after all upstream loads (sales, plan, traffic) |
| Subscriptions | Test delivery to the project team before switching on the business distribution |

## Access management

| Audience | Access | How |
|---|---|---|
| Leadership and sales management | App: all reports | Security group in the app audience |
| Store and area managers | App: daily and weekly packs | Security group in the app audience |
| Report authors | Build permission on the certified model | Security group |
| BI team | Workspace Member / Contributor | Workspace roles |
| Admins | Workspace Admin | Named owners (minimum two) |

Principles: groups, not individuals; least privilege; nobody in the business gets workspace access; the app is the front door.

## Subscriptions

| Report | Schedule | Format | Recipients |
|---|---|---|---|
| Daily Sales by Period (Written & Delivered) | Tue–Sun, early morning, after the model refresh | PDF | Leadership, sales management |
| Daily Sales by Region & Category (Written & Delivered) | Tue–Sun, early morning | PDF | Leadership, area managers |
| Week Ending by Period (Written & Delivered) | Monday, early morning | PDF | Leadership, sales management, finance |
| Week Ending by Region & Category (Written & Delivered) | Monday, early morning | PDF | Leadership, area managers |

Subscriptions are scheduled **after** the model refresh completes, so no pack is sent from stale or partial data.

## Power BI app

- One app for sales trading, with sections for **Daily** and **Week Ending** reports.
- Audiences configured so each group sees only the reports relevant to it.
- App description and a "how to read this report" page, including KPI definitions and the LFL store note.

## Go-live communication

- A release email to all recipients covering what changed, where to find the app, what the subscriptions contain, KPI definition changes and a support contact. Template: [artifacts/release-communication.md](artifacts/release-communication.md)
- A short walkthrough for leadership and store management.
- **Hypercare** for the first two weeks: daily check of the morning packs against the warehouse before they are sent, with fixes released through the pipeline.
