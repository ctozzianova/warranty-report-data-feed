# Research: Fix Warranty Period Fallback for xFluid Devices

**Date**: 2026-03-17 | **Feature**: 001-fix-warranty-fallback

## R-001: Root Cause of NULL Warranty Period for xFluid UTM-RLS

**Decision**: The bug is caused by a Wesroc-only hardcoded fallback in the view's CASE expression for `Warranty Period Months`. xFluid devices with unlisted demand groups get NULL.

**Rationale**: The original CASE logic was:
```sql
CASE
  WHEN ws.warranty_period IS NOT NULL THEN ws.warranty_period
  WHEN d.platform = 'Wesroc' AND d.demand_group IN ('RTM','RTM-BC','STM') THEN 36
  WHEN d.platform = 'Wesroc' THEN 60
  ELSE w.warranty_period  -- NULL for xFluid when demand group not in table
END
```
xFluid devices with `UTM-RLS` (not in `product_warranty_terms`) fall to the `ELSE` branch, which returns `w.warranty_period`. Since UTM-RLS has no rows in the table, both joins return NULL → warranty period is NULL → warranty end date is NULL → "Not in Warranty".

**Alternatives considered**:
- Adding UTM-RLS rows only: Would fix the immediate issue but not prevent recurrence for future unlisted demand groups.
- Platform-specific fallback for both: Redundant since both platforms use identical warranty periods per the Excel reference.

## R-002: Standard Warranty Join Fan-out Risk

**Decision**: Add `AND w.Company_ID IS NULL` to the standard warranty join to prevent row multiplication.

**Rationale**: The current standard warranty join matches on `platform + demand_group` without filtering company. For demand group `UTM` on WESROC, this matches rows for companies 888, 418, 999, 123, 3, and NULL — 6 rows per device. DISTINCT masks this for most demand groups because the warranty periods are identical (60 months), but company 123 has different UTM periods (120 months), which could cause visible duplicates. Adding company 3 and UTM-RLS rows increases the fan-out further.

**Alternatives considered**:
- Relying on DISTINCT: Works only when all matched rows have identical warranty periods. Breaks for company 123 (120 vs 60 months). Not safe.
- Using MIN/MAX aggregation: More complex, doesn't solve the semantic problem of which period is "correct".

## R-003: Missing Data in product_warranty_terms

**Decision**: Add both UTM-RLS rows (for all companies) and company 3 rows (for all demand groups) to align the table with the Excel source of truth.

**Rationale**: The Excel file `WESROC_WARRANTY.xlsx` contains warranty terms for company 3 (same pattern as NULL default: 60 months standard, 36 for RTM/RTM-BC/STM) that were never loaded into the SQL table. UTM-RLS is a new demand group that appeared in billing data but was never added to the Excel or table.

**Alternatives considered**:
- View-only fix (no table changes): Would fix xFluid fallback but wouldn't give company 123 UTM-RLS devices the correct 120-month period. Also leaves table out of sync with Excel.
- Add UTM-RLS to table but skip company 3: Leaves known gap in data. Since we're modifying the INSERT statement anyway, adding company 3 is minimal incremental effort.

## R-004: Databricks SQL Notebook Deployment

**Decision**: Modify the single SQL notebook (`src/warranty_report_data_feed.sql`) which contains all three commands (CREATE TABLE, INSERT, CREATE VIEW). Deploy by running the Databricks job or uploading the notebook.

**Rationale**: The notebook is structured as a Databricks multi-command notebook with `-- COMMAND ----------` separators. The job `Prod. Wesroc Warranty Report` (ID: 363144473665298) runs this notebook on a schedule (daily 6:00 AM UTC) and then triggers a Power BI refresh. Changes take effect on next job run.

**Alternatives considered**:
- Separate migration script: Overkill for table data changes — the notebook already does CREATE OR REPLACE TABLE + INSERT on every run.
- Direct SQL execution via CLI: Could be used for immediate fix, but the notebook should be updated as the source of truth.
