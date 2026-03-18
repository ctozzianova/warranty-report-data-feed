# Quickstart: Dynamic Schema Parameter in Power BI

**Feature**: 002-pbi-dynamic-schema

## Prerequisites

- Power BI Desktop installed
- Access to the PBIP project at `PBI Report/Warranty Report Data Feed.pbip`
- Staging tables/views exist in `finance.stag` (run the staging Databricks job first if not)

## Implementation Steps

### 1. Edit the Partition M Query

Open `PBI Report/Warranty Report Data Feed.SemanticModel/definition/tables/Warranty Report Data Feed.tmdl`.

In the `partition 'Warranty Report Data Feed'` section, update the M query source:

1. Add `DB_STG = "finance.stag.warranty_report_data_feed"` after the `DB_PRD` line
2. Change the `TableName` line to: `TableName = if #"Environment" = "PRD" then DB_PRD else if #"Environment" = "STG" then DB_STG else DB_DEV`

### 2. Test Locally

1. Open `PBI Report/Warranty Report Data Feed.pbip` in Power BI Desktop
2. Go to **Home** → **Transform data** → **Edit Parameters**
3. Set `Environment` to `STG`
4. Click **OK** and apply changes
5. Verify the report shows staging data (row counts should differ from production — staging has ~837K rows vs production ~935K)

### 3. Verify Production Default

1. Set `Environment` back to `PRD`
2. Refresh — confirm production data appears
3. Set `Environment` to `DEV` — confirm dev data appears

### 4. Publish

1. Set `Environment` parameter to `PRD` before publishing
2. Publish to "Anova Datasets" workspace
3. Verify the published report continues to show production data

## Rollback

Revert the M query change in the TMDL file — remove the `DB_STG` variable and the `else if` branch, restoring the original two-way `if/then/else`.
