# Research: Dynamic Schema Parameter in Power BI

**Date**: 2026-03-17 | **Feature**: 002-pbi-dynamic-schema

## R-001: Existing Parameter Infrastructure

**Decision**: Extend the existing `Environment` parameter's M query mapping rather than creating a new parameter.

**Rationale**: Investigation of the PBIP project files revealed:

1. `expressions.tmdl` already defines an `Environment` parameter with allowed values `DEV`, `STG`, `PRD` and default `PRD`.
2. The table partition M query in `Warranty Report Data Feed.tmdl` currently maps only two paths:
   - `PRD` → `finance.prod.warranty_report_data_feed`
   - Everything else → `finance.dev.warranty_report_data_feed`
3. The `STG` value is already in the allowed list but has no dedicated mapping — it falls through to `finance.dev`, which is incorrect.

The fix is to add an `STG` → `finance.stag.warranty_report_data_feed` branch to the existing `if/then/else` M expression. No new parameter is needed.

**Alternatives considered**:
- Creating a separate `SchemaName` parameter (as spec originally assumed): Redundant — the `Environment` parameter already exists and serves this purpose.
- Removing `DEV` and simplifying to just `prod`/`stag`: Would lose existing development capability. Keep all three.

## R-002: Spec Corrections from Research

**Decision**: Update the spec to reflect the actual state of the Power BI model.

**Findings that differ from the original spec**:

| Spec Assumption | Actual State |
|-----------------|--------------|
| Report uses DirectQuery | Partition mode is `import` (though the published service version uses DirectQuery via the Databricks job `pbi_task`) |
| No parameter exists | `Environment` parameter already exists with `DEV`/`STG`/`PRD` |
| Need to create `SchemaName` parameter (FR-001) | Parameter already exists as `Environment` — just needs the M query mapping fixed |
| FR-005 restricted to `prod`/`stag` | Actual allowed values are `DEV`/`STG`/`PRD` |

The implementation is simpler than the spec anticipated. FR-001, FR-002, and FR-005 are already satisfied by the existing parameter. Only FR-003 and FR-004 require a code change (the M query mapping).

## R-003: M Query Change Pattern

**Decision**: Use a three-way `if/then/else if/then/else` pattern in the M partition source.

**Current M query** (in `Warranty Report Data Feed.tmdl`):
```m
let
    DB_PRD = "finance.prod.warranty_report_data_feed",
    DB_DEV = "finance.dev.warranty_report_data_feed",
    
    TableName = if #"Environment" = "PRD" then DB_PRD else DB_DEV,
    SqlQuery = "select * from " & TableName,
    
    Source = Value.NativeQuery(Databricks.Catalogs(...), SqlQuery, null, [EnableFolding=true])
in
    Source
```

**Required M query** (after change):
```m
let
    DB_PRD = "finance.prod.warranty_report_data_feed",
    DB_STG = "finance.stag.warranty_report_data_feed",
    DB_DEV = "finance.dev.warranty_report_data_feed",
    
    TableName = if #"Environment" = "PRD" then DB_PRD else if #"Environment" = "STG" then DB_STG else DB_DEV,
    SqlQuery = "select * from " & TableName,
    
    Source = Value.NativeQuery(Databricks.Catalogs(...), SqlQuery, null, [EnableFolding=true])
in
    Source
```

**Rationale**: This is the minimal change — add one variable (`DB_STG`) and one `else if` branch. The `DEV` fallback remains as the default for any unrecognized value, which is the safest behavior.
