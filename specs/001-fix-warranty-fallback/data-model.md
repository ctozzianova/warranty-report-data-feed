# Data Model: Fix Warranty Period Fallback for xFluid Devices

**Date**: 2026-03-17 | **Feature**: 001-fix-warranty-fallback

## Entity: product_warranty_terms

**Schema**: `finance.prod`  
**Type**: Table (CREATE OR REPLACE on each job run)

### Fields

| Field | Type | Nullable | Description |
|-------|------|----------|-------------|
| PLATFORM | VARCHAR(255) | NO | Device platform: `WESROC` or `XFLUID` |
| COMPANY_ID | VARCHAR(255) | YES | Company identifier (NULL = default/fallback row) |
| DEMAND_GROUP | VARCHAR(255) | NO | Product demand group (e.g., `UTM`, `UTM-RLS`, `CTM`) |
| WARRANTY_PERIOD | INT | NO | Warranty duration in months |

### Relationships

- Referenced by `warranty_report_data_feed` view via two LEFT JOINs:
  - **Specific warranty** (`ws`): matches on `platform + company_id + demand_group`
  - **Standard warranty** (`w`): matches on `platform + demand_group` where `company_id IS NULL`

### Data Changes (this feature)

**Note**: UTM-RLS is NOT in the Excel reference file (`WESROC_WARRANTY.xlsx`). UTM-RLS devices receive 60 months via the CASE fallback expression (`coalesce(w.warranty_period, 60)`). No UTM-RLS rows are added to the table.

**New rows — Company 3** (12 demand groups × 2 platforms = 24 new rows):

| PLATFORM | COMPANY_ID | DEMAND_GROUP | WARRANTY_PERIOD |
|----------|------------|--------------|-----------------|
| WESROC/XFLUID | 3 | CTM | 60 |
| WESROC/XFLUID | 3 | FTM | 60 |
| WESROC/XFLUID | 3 | FTM-GPS | 60 |
| WESROC/XFLUID | 3 | RTM-BC | 36 |
| WESROC/XFLUID | 3 | RTM | 36 |
| WESROC/XFLUID | 3 | UTM | 60 |
| WESROC/XFLUID | 3 | UTM-GPS | 60 |
| WESROC/XFLUID | 3 | UTM-GPS-RLS | 60 |
| WESROC/XFLUID | 3 | UTM-GPS-HDP | 60 |
| WESROC/XFLUID | 3 | UTM-OTHER | 60 |
| WESROC/XFLUID | 3 | UTM-HDP | 60 |
| WESROC/XFLUID | 3 | STM | 36 |

### Validation Rules

- Each `(PLATFORM, COMPANY_ID, DEMAND_GROUP)` tuple must be unique
- NULL `COMPANY_ID` rows serve as the default fallback for each `(PLATFORM, DEMAND_GROUP)` pair
- Exactly one NULL `COMPANY_ID` row per `(PLATFORM, DEMAND_GROUP)` — enforced by validation test 5

---

## Entity: warranty_report_data_feed

**Schema**: `finance.prod`  
**Type**: View (CREATE OR REPLACE on each job run)

### Join Changes

**Before** (standard warranty join):
```sql
left join finance.prod.product_warranty_terms w
  on lower(d.platform) = lower(w.platform)
  and d.Demand_Group = w.Demand_Group
```

**After** (standard warranty join — FR-008):
```sql
left join finance.prod.product_warranty_terms w
  on lower(d.platform) = lower(w.platform)
  and d.Demand_Group = w.Demand_Group
  and w.Company_ID IS NULL
```

### CASE Expression Changes

**Before**:
```sql
case
  when ws.warranty_period is not null then ws.warranty_period
  when d.platform = 'Wesroc' and d.demand_group IN ('RTM', 'RTM-BC', 'STM') THEN 36
  when d.platform = 'Wesroc' then 60
  else w.warranty_period
end as `Warranty Period Months`
```

**After** (FR-001, FR-002, FR-003):
```sql
case
  when ws.warranty_period is not null then ws.warranty_period
  when d.demand_group IN ('RTM', 'RTM-BC', 'STM') THEN 36
  else coalesce(w.warranty_period, 60)
end as `Warranty Period Months`
```

### State Transitions

No state transitions — this is a stateless view recomputed on each query.
