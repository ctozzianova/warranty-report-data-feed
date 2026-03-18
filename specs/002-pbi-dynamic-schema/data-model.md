# Data Model: Dynamic Schema Parameter in Power BI

**Date**: 2026-03-17 | **Feature**: 002-pbi-dynamic-schema

## Entity: Environment Parameter

**File**: `PBI Report/Warranty Report Data Feed.SemanticModel/definition/expressions.tmdl`
**Type**: Power BI Query Parameter (M expression)

### Current State (no changes needed)

```tmdl
expression Environment = "DEV" meta [IsParameterQuery=true, List={"DEV", "STG", "PRD"}, DefaultValue="PRD", Type="Text", IsParameterQueryRequired=true]
```

| Property | Value |
|----------|-------|
| Current Value | `DEV` (local dev file) |
| Default Value | `PRD` |
| Allowed Values | `DEV`, `STG`, `PRD` |
| Type | Text |

**Note**: The current value in the local PBIP file is `DEV`. When published to the Power BI service, the default `PRD` takes effect. No changes needed to this file.

---

## Entity: Warranty Report Data Feed (Partition M Query)

**File**: `PBI Report/Warranty Report Data Feed.SemanticModel/definition/tables/Warranty Report Data Feed.tmdl`
**Type**: Table partition source (M/Power Query)

### Change: Add STG mapping

**Before**:
```m
let
    DB_PRD = "finance.prod.warranty_report_data_feed",
    DB_DEV = "finance.dev.warranty_report_data_feed",
    
    TableName = if #"Environment" = "PRD" then DB_PRD else DB_DEV,
    SqlQuery = "select * from " & TableName,
    
    Source = Value.NativeQuery(...)
in
    Source
```

**After**:
```m
let
    DB_PRD = "finance.prod.warranty_report_data_feed",
    DB_STG = "finance.stag.warranty_report_data_feed",
    DB_DEV = "finance.dev.warranty_report_data_feed",
    
    TableName = if #"Environment" = "PRD" then DB_PRD else if #"Environment" = "STG" then DB_STG else DB_DEV,
    SqlQuery = "select * from " & TableName,
    
    Source = Value.NativeQuery(...)
in
    Source
```

### Changes Summary

| Change | Detail |
|--------|--------|
| Add variable `DB_STG` | `"finance.stag.warranty_report_data_feed"` |
| Modify `TableName` expression | Add `else if #"Environment" = "STG" then DB_STG` branch |

### Validation

- When `Environment` = `PRD`: queries `finance.prod.warranty_report_data_feed` (unchanged)
- When `Environment` = `STG`: queries `finance.stag.warranty_report_data_feed` (**new**)
- When `Environment` = `DEV`: queries `finance.dev.warranty_report_data_feed` (unchanged)
