<!--
Sync Impact Report
- Version change: 0.0.0 → 1.0.0 (initial ratification)
- Added principles: I–V (all new)
- Added sections: Deployment Workflow, Technology Stack
- Templates requiring updates:
  - .specify/templates/plan-template.md — ✅ no changes needed (Constitution Check section already present)
  - .specify/templates/spec-template.md — ✅ no changes needed (user stories and validation tests already required)
  - .specify/templates/tasks-template.md — ✅ no changes needed (phase structure compatible)
- Follow-up TODOs: None
-->

# Warranty Report Data Feed Constitution

## Core Principles

### I. Excel Is the Source of Truth (NON-NEGOTIABLE)

The `WESROC_WARRANTY.xlsx` reference file defines the complete
set of demand groups, warranty periods, and company overrides.
All SQL INSERT statements in `product_warranty_terms` MUST mirror
the Excel exactly — no additions, no removals, no overrides
beyond what the spreadsheet contains. If a demand group is absent
from the Excel (e.g., UTM-RLS), it MUST NOT appear as a table
row; the CASE fallback handles it. The Excel is never modified to
match the code — the code is always corrected to match the Excel.

### II. Staging Gate Before Production

Every change MUST be deployed to `finance.stag` and validated
before touching `finance.prod`. The staging job MUST run
successfully and all validation tests (VT-001 through VT-006)
MUST pass before production deployment proceeds. Skipping staging
is never acceptable, even for "trivial" changes.

### III. Validation After Every Deployment

After each deployment (staging or production), the standard
validation suite MUST execute:
- VT-001: No UTM-RLS rows in warranty terms table
- VT-002: Zero NULL warranty periods for UTM-RLS devices
- VT-003: UTM-RLS devices receive 60 months via CASE fallback
- VT-004: Total row count within expected range
- VT-005: Company-specific rows present where expected
- VT-006: Duplicate gap under threshold (<500)

Results MUST be recorded. A failing validation blocks further
promotion. The validation script lives at `scripts/run_validation.py`.

### IV. No Duplicate Infrastructure

Databricks jobs and workspace notebooks MUST NOT be duplicated.
Each environment (prod, stag) has exactly one job and one
notebook. The `databricks bundle deploy` command MUST NOT be used
because it creates duplicate jobs and uploads notebooks to
`.bundle/` paths. Instead:
- Upload notebooks via `databricks workspace import` to
  `/Workspace/Users/cesar.tozzi@anova.com/Warranty Report/`
- Update jobs via the Databricks REST API (`jobs/reset`)
- The `databricks.yml` file serves as documentation only

### V. Idempotent SQL

All SQL in the pipeline MUST use `CREATE OR REPLACE` semantics
for both the table and the view. A re-run of the job MUST produce
identical results without side effects. INSERT statements rebuild
the entire table (not append). This ensures safe rollbacks — to
revert, redeploy the previous notebook version and rerun.

## Deployment Workflow

The deployment process MUST follow this sequence:

1. Edit SQL source files in `src/` locally
2. Upload notebook to workspace:
   `databricks workspace import "<target_path>" --file "<src>" --format SOURCE --language SQL -p cesartozzi --overwrite`
3. Run the job:
   `databricks bundle run warranty_report_job -t <target> -p cesartozzi`
   (stag first, then prod after stag validation passes)
4. Run `python scripts/run_validation.py finance.<schema>`
5. Record results; proceed to production only if all pass

Notebook workspace paths:
- **Prod**: `/Workspace/Users/cesar.tozzi@anova.com/Warranty Report/warranty_report_data_feed`
- **Stag**: `/Workspace/Users/cesar.tozzi@anova.com/Warranty Report/stag_warranty_report_data_feed`

Job IDs:
- **Prod**: `363144473665298`
- **Stag**: `1057690009790229`

## Technology Stack

- **Compute**: Databricks SQL (Spark SQL) on Azure
- **Catalog**: Unity Catalog — `finance.prod` / `finance.stag`
- **Warehouse**: SQL Warehouse `9f4eaa10188059af`
- **CLI**: Databricks CLI v0.290+, profile `cesartozzi`
- **Reporting**: Power BI DirectQuery to "Anova Datasets" workspace
- **Reference data**: `WESROC_WARRANTY.xlsx` (SharePoint)
- **Source control**: Git with feature branches (`###-feature-name`)
- **Spec workflow**: Speckit (`/speckit.*` commands)

## Governance

This constitution supersedes ad-hoc practices. All changes to the
warranty data pipeline MUST comply with the principles above.

**Amendment procedure**:
1. Propose the change with rationale
2. Verify impact against all five principles
3. Update this document with a version bump
4. Propagate changes to dependent templates if affected

**Versioning policy**:
- MAJOR: Principle removal or redefinition
- MINOR: New principle or materially expanded guidance
- PATCH: Clarifications, wording, non-semantic refinements

**Compliance review**: Each feature spec's "Constitution Check"
section in `plan.md` MUST verify adherence before implementation
begins and again after design is complete.

**Version**: 1.0.0 | **Ratified**: 2026-03-18 | **Last Amended**: 2026-03-18
