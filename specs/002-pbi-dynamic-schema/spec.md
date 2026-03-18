# Feature Specification: Dynamic Schema Parameter in Power BI

**Feature Branch**: `002-pbi-dynamic-schema`  
**Created**: 2026-03-17  
**Status**: Draft  
**Input**: Dynamically change Power BI parameter to switch between stag and prod schemas

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Switch Power BI Report to Staging Data (Priority: P1)

As a data engineer validating changes in the staging environment, I need to point the Power BI "Warranty Report Data Feed" report at the `finance.stag` schema so I can verify that staging data looks correct in the actual report before promoting changes to production.

**Why this priority**: Without this capability, there is no way to visually validate staging data through the Power BI report. The only validation path is ad-hoc SQL queries, which don't verify downstream rendering, calculated columns, or report-level logic.

**Independent Test**: Change the schema parameter from `prod` to `stag` in Power BI, refresh the report, and confirm the report renders data from `finance.stag.warranty_report_data_feed` (which has different row counts than production).

**Acceptance Scenarios**:

1. **Given** the Power BI report is connected to `finance.prod`, **When** the user changes the schema parameter to `stag`, **Then** the report queries `finance.stag.warranty_report_data_feed` and `finance.stag.product_warranty_terms` instead.
2. **Given** the schema parameter is set to `stag`, **When** the report is refreshed, **Then** all visuals display staging data (verifiable by differing row counts or warranty values compared to production).
3. **Given** the schema parameter is set to `stag`, **When** the user changes it back to `prod`, **Then** the report returns to displaying production data with no errors.

---

### User Story 2 - Preserve Default Production Behavior (Priority: P1)

As a report consumer (e.g., Nik Klanderud), I need the report to default to production data so that my normal workflow is unaffected by the addition of a schema parameter.

**Why this priority**: Report consumers should never accidentally see staging data. The parameter must default to `prod` and not require any action from regular users.

**Independent Test**: Open the Power BI report without changing any parameters and confirm it shows production data.

**Acceptance Scenarios**:

1. **Given** the Power BI report is opened for the first time after the parameter is added, **When** no parameter change is made, **Then** the report displays `finance.prod` data exactly as before.
2. **Given** the schema parameter exists, **When** a user who is unaware of the parameter opens the report, **Then** they see production data with no visible difference in the user experience.

---

### Edge Cases

- What happens when the parameter is set to a schema that doesn't exist (e.g., `finance.test`)? The report should show a clear data error on refresh rather than silently returning empty data.
- What happens if the `finance.stag` tables/views don't exist yet (staging job hasn't run)? The report shows a data error on refresh, which is expected — the user must deploy and run the staging job first.
- What happens if someone publishes the report to the Power BI service with the parameter set to `stag`? The published report would query staging data, which is incorrect for production consumers. The parameter should be verified as `prod` before publishing.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The Power BI report MUST include a parameter that controls which Unity Catalog schema (`prod` or `stag`) the report queries.
- **FR-002**: The schema parameter MUST default to `prod` so that existing report consumers see no change in behavior.
- **FR-003**: All data source queries in the report MUST reference the schema parameter instead of hardcoding `finance.prod` or `finance.stag`.
- **FR-004**: Changing the parameter value and refreshing the report MUST cause all visuals to reflect data from the selected schema.
- **FR-005**: The parameter MUST accept only the values `prod` and `stag` to prevent invalid schema references.

### Key Entities

- **Schema Parameter**: A Power BI query parameter (e.g., `SchemaName`) that holds the current schema value (`prod` or `stag`). Used in all data source connection strings or query definitions to dynamically construct the fully qualified table/view names.
- **warranty_report_data_feed**: The primary view consumed by the report. Exists in both `finance.prod` and `finance.stag` schemas.
- **product_warranty_terms**: The reference table consumed by the report. Exists in both `finance.prod` and `finance.stag` schemas.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A user can switch the report from production to staging data in under 1 minute by changing a single parameter value and refreshing.
- **SC-002**: The report displays correct staging data when the parameter is set to `stag` — verified by comparing row counts or warranty values with direct SQL query results against `finance.stag`.
- **SC-003**: The report displays correct production data by default (parameter = `prod`) with zero change to existing report consumer experience.
- **SC-004**: No production report consumers are affected — the published Power BI service report continues to query `finance.prod` without intervention.

## Assumptions

- The Power BI report currently uses DirectQuery mode against Databricks SQL Warehouse, meaning query changes take effect immediately on refresh without needing a data import.
- The `finance.stag` schema and its tables/views (created by the staging notebook) share the same structure and column names as `finance.prod`, differing only in data content.
- The schema parameter change is a Power BI Desktop / Power BI Service configuration change, not a Databricks-side change. The SQL notebooks and Databricks jobs are not affected.
- Only authorized users (data engineers) will change the parameter; regular report consumers use the default `prod` value.
