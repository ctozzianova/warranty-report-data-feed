# Quickstart: Fix Warranty Period Fallback for xFluid Devices

**Feature**: 001-fix-warranty-fallback | **AHA**: [BI-285](https://anova.aha.io/features/BI-285)

## Prerequisites

- Databricks CLI v0.290+ installed and configured (profile: `cesartozzi`)
- Access to SQL Warehouse `9f4eaa10188059af`
- Write access to `finance.prod` schema

## Deployment Steps

### 1. Update the SQL Notebook

Edit `src/warranty_report_data_feed.sql`:

1. **Command 1** (CREATE TABLE): Add Company 3 rows for all 12 demand groups (matching Excel reference) on both WESROC and XFLUID platforms. UTM-RLS is NOT in the Excel and is NOT added to the table — handled by CASE fallback.
2. **Command 2** (CREATE VIEW): Add `AND w.Company_ID IS NULL` to the standard warranty join. Verify the CASE expression uses `coalesce(w.warranty_period, 60)` without platform check.

### 2. Deploy via Databricks Asset Bundles

```powershell
cd "c:\Users\cesar.tozzi\OneDrive - Anova\Documents\Projects\Warranty Report Data Feed"
databricks bundle deploy -t prod -p cesartozzi
databricks bundle run warranty_report_job -t prod -p cesartozzi
```

### 3. Run Validation Tests

Execute each validation query from the spec (VT-001 through VT-005) against the SQL warehouse:

```powershell
# Example: VT-001 — No NULL warranty periods
databricks api post /api/2.0/sql/statements --json "@validation_query.json" -p cesartozzi
```

### Expected Results

| Test | Expected |
|------|----------|
| VT-001 | 0 rows with NULL Warranty Period Months for UTM-RLS |
| VT-002 | 0 recent UTM-RLS devices with "N" warranty flag |
| VT-003 | UTM-RLS devices get 60 months via CASE fallback (no table row) |
| VT-004 | Join fan-out eliminated — row gap reduced from ~98K to <500 (pre-existing source duplicates expected) |
| VT-005 | 0 duplicate NULL-company rows per `(platform, demand_group)` |

### 4. Refresh Power BI

The Databricks job automatically triggers a Power BI DirectQuery refresh to the "Anova Datasets" workspace after the notebook task completes.

### 5. Verify in Power BI

Confirm the warranty report dashboard shows UTM-RLS devices as "In Warranty" for the affected date range (Aug 2024 – present).

## Rollback

Re-run the previous version of the notebook (revert the SQL file and redeploy). The CREATE OR REPLACE semantics mean the table and view are fully idempotent.
