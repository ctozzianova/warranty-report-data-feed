# Implementation Plan: Fix Warranty Period Fallback for xFluid Devices

**Branch**: `001-fix-warranty-fallback` | **Date**: 2026-03-17 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/001-fix-warranty-fallback/spec.md`

## Summary

Fix 12,232 xFluid UTM-RLS devices incorrectly showing as "Not in Warranty" by making the warranty period fallback platform-agnostic, adding missing company 3 rows to the warranty terms table, and fixing the standard warranty join to prevent row fan-out. UTM-RLS devices are handled by the CASE fallback (60 months default) since UTM-RLS is not in the Excel reference.

## Technical Context

**Language/Version**: Databricks SQL (Spark SQL)
**Primary Dependencies**: Databricks SQL Warehouse (ID: `9f4eaa10188059af`), Databricks Asset Bundles
**Storage**: Unity Catalog — `finance.prod` schema (tables: `product_warranty_terms`, `erp_master_unit_billing_report_feed`; view: `warranty_report_data_feed`)
**Testing**: SQL validation queries run against Databricks SQL Warehouse via CLI
**Target Platform**: Databricks workspace `adb-4416594961814034.14.azuredatabricks.net`
**Project Type**: Data pipeline / SQL notebook
**Performance Goals**: N/A — view query, no latency targets
**Constraints**: Changes must not alter row counts (no join fan-out), must not break Power BI DirectQuery refresh
**Scale/Scope**: ~837,176 total device rows in the view (post-fix; ~934,961 pre-fix due to join fan-out); 12,519 UTM-RLS devices affected (12,232 xFluid + 287 Wesroc)

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

Constitution is not yet configured (blank template). No gates to evaluate. **PASS**.

## Project Structure

### Documentation (this feature)

```text
specs/001-fix-warranty-fallback/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
└── tasks.md             # Phase 2 output (created by /speckit.tasks)
```

### Source Code (repository root)

```text
src/
└── warranty_report_data_feed.sql   # Databricks SQL notebook (table DDL + INSERT + view)

reference/
└── WESROC_WARRANTY.xlsx             # Reference file for warranty terms (SharePoint source of truth)

databricks.yml                      # Databricks Asset Bundle config (job + targets)
```

**Structure Decision**: Single SQL notebook contains all three commands (CREATE TABLE, INSERT, CREATE VIEW). No separate test files — validation queries run ad-hoc via Databricks CLI after deployment.

## Phase Outputs

### Phase 0: Research (Complete)
- [research.md](research.md) — 4 decisions: root cause, join fan-out fix, missing data rows, deployment approach

### Phase 1: Design (Complete)
- [data-model.md](data-model.md) — Entity schemas, data changes (24 new company 3 rows), join modifications, CASE expression changes
- [quickstart.md](quickstart.md) — Deployment steps, validation checklist, rollback procedure
- Contracts: Skipped (no external interfaces — internal data pipeline)
- Agent context: Updated `.github/agents/copilot-instructions.md`

## Post-Design Constitution Re-Check

Constitution is not yet configured (blank template). No gates to evaluate. **PASS**.

## Complexity Tracking

No constitution violations. No complexity justification needed.
