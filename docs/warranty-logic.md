# Warranty Calculation Logic

This document describes the warranty period assignment and status calculation logic implemented in the `warranty_report_data_feed` view.

## Warranty Period Resolution

The warranty period for each device is determined by a priority cascade:

```
1. Company-specific override (ws.warranty_period)
   ↓ if NULL
2. Product type override: 36 months for RTM, RTM-BC, STM
   ↓ if not matched
3. Standard lookup by platform + demand group (w.warranty_period)
   ↓ if NULL
4. Universal fallback: 60 months
```

### SQL Implementation

```sql
CASE
  WHEN ws.warranty_period IS NOT NULL THEN ws.warranty_period
  WHEN d.demand_group IN ('RTM', 'RTM-BC', 'STM') THEN 36
  ELSE COALESCE(w.warranty_period, 60)
END AS `Warranty Period Months`
```

### Company Overrides

| Company ID | Products | Period | Notes |
|------------|----------|--------|-------|
| 123 | UTM, UTM-GPS, UTM-GPS-RLS, UTM-GPS-HDP, UTM-OTHER, UTM-HDP | 120 months | Extended warranty contract |
| 123 | RTM, RTM-BC, STM | 36 months | Standard RTM/STM terms still apply |
| 123 | CTM, FTM, FTM-GPS | 60 months | Standard terms |
| 888, 418, 999 | All | Standard (60/36) | No overrides |

## Warranty Date Calculation

### Initial Date

The warranty start date uses a fallback chain:

```
1. Shipping Date (preferred — most reliable)
2. Invoice Date (if not null and not 'N/A')
3. Order Date (if not null and not 'N/A')
4. NULL (results in 'N/A - No Shipping Date' cohort)
```

### End Date

```
Warranty End Date = Warranty Initial Date + Warranty Period Months
```

### Status Flag

```
In Warranty Flag = 'Y'  if  Warranty End Date >= today
                   'N'  otherwise
```

### Remaining Months Cohorts

Devices are bucketed for dashboard filtering:

| Cohort | Condition | Sort |
|--------|-----------|------|
| `60 - 120` | > 60 months remaining | 6 |
| `36 - 60` | > 36 months | 5 |
| `24 - 36` | > 24 months | 4 |
| `12 - 24` | > 12 months | 3 |
| `0 - 12` | >= 0 months | 2 |
| `Warranty Expired` | < 0 months | 1 |
| `N/A - No Shipping Date` | No initial date | 7 |

## Data Scope

The view filters to:
- **Platforms**: Wesroc and xFluid only
- **Billing period**: Most recent billing month per platform (ensures current-state snapshot)

## Join Architecture

```
erp_master_unit_billing_report_feed (d)
  ├── LEFT JOIN product_warranty_terms (ws)  — specific warranty
  │     ON platform + company_id + demand_group
  │
  └── LEFT JOIN product_warranty_terms (w)   — standard warranty
        ON platform + demand_group
        WHERE company_id IS NULL
```

The specific join (`ws`) finds company-level overrides. The standard join (`w`) finds the default row (where `COMPANY_ID IS NULL`). The CASE expression picks the most specific match.

## Adding New Warranty Terms

To add warranty terms for a new company or demand group:

1. Add rows to the `INSERT INTO` statement in [src/warranty_report_data_feed.sql](../src/warranty_report_data_feed.sql)
2. Include rows for **both** `WESROC` and `XFLUID` platforms
3. Add a `NULL` company row for each new demand group (serves as default fallback)
4. Update `WESROC_WARRANTY.xlsx` on SharePoint to keep the reference in sync
5. Deploy via `databricks bundle deploy -t prod`
