# Implementation Plan: Dynamic Schema Parameter in Power BI

**Branch**: `002-pbi-dynamic-schema` | **Date**: 2026-03-17 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/002-pbi-dynamic-schema/spec.md`

## Summary

Add `STG` (staging) support to the existing Power BI `Environment` parameter so the Warranty Report Data Feed report can query `finance.stag` data. The parameter infrastructure already exists with `DEV`/`STG`/`PRD` values defined, but the M query only maps `PRD` → `finance.prod` and falls through to `finance.dev` for everything else. The fix is a one-line change to the partition M query to add the `STG` → `finance.stag` mapping.

## Technical Context

**Language/Version**: Power BI TMDL (Tabular Model Definition Language), M (Power Query)
**Primary Dependencies**: Power BI Desktop, Databricks SQL Warehouse (ID: `9f4eaa10188059af`)
**Storage**: Unity Catalog — `finance.prod`, `finance.stag`, `finance.dev` schemas
**Testing**: Visual verification in Power BI Desktop after parameter change + refresh
**Target Platform**: Power BI Desktop + Power BI Service ("Anova Datasets" workspace)
**Project Type**: BI report configuration change
**Performance Goals**: N/A — same DirectQuery/Import pattern, just different schema
**Constraints**: Must not change default behavior (parameter defaults to `PRD`)
**Scale/Scope**: Single M query change in one partition definition

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

Constitution is not yet configured (blank template). No gates to evaluate. **PASS**.

## Project Structure

### Documentation (this feature)

```text
specs/002-pbi-dynamic-schema/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
└── quickstart.md        # Phase 1 output
```

### Source Code (repository root)

```text
PBI Report/
└── Warranty Report Data Feed.SemanticModel/
    └── definition/
        ├── expressions.tmdl           # Environment parameter definition (already has DEV/STG/PRD)
        ├── model.tmdl                 # Model metadata (no changes needed)
        └── tables/
            └── Warranty Report Data Feed.tmdl  # Partition M query (CHANGE: add STG mapping)
```

**Structure Decision**: The PBIP (Power BI Project) format stores the semantic model as TMDL files. Only the table partition M query needs modification. The `expressions.tmdl` already defines the `Environment` parameter with `STG` as a valid value.

## Phase Outputs

### Phase 0: Research (Complete)
- [research.md](research.md) — 2 decisions: parameter mapping approach, spec corrections

### Phase 1: Design (Complete)
- [data-model.md](data-model.md) — M query change specification
- [quickstart.md](quickstart.md) — Step-by-step instructions for applying and testing the change
- Contracts: Skipped (no external interfaces — internal BI configuration)

## Post-Design Constitution Re-Check

Constitution is not yet configured (blank template). No gates to evaluate. **PASS**.

## Complexity Tracking

No constitution violations. No complexity justification needed.
