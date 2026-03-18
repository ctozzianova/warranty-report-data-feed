# Feature Specification: Fix Warranty Period Fallback for xFluid Devices

**Feature Branch**: `001-fix-warranty-fallback`  
**Created**: 2026-03-17  
**Status**: Draft  
**AHA Ticket**: [BI-285](https://anova.aha.io/features/BI-285)  
**Input**: Stakeholder Nik Klanderud reported that UTM-RLS devices are incorrectly showing as "Not in Warranty" despite being shipped recently (Aug 2024 – Nov 2025). Investigation revealed 12,232 xFluid UTM-RLS devices have NULL warranty periods due to a platform-specific fallback in the warranty report view.

## Clarifications

### Session 2026-03-17

- Q: What warranty period should company 123 (Ferrellgas) UTM-RLS devices receive? → A: 120 months, same as their other UTM variants. Add UTM-RLS rows to the table for all companies (120 for 123, 60 for others).
- Q: Should this fix also add the missing company 3 rows from the Excel? → A: Yes, add company 3 rows while updating the table. The Excel has them, so the table should reflect the full source of truth.
- Q: Should the standard warranty join be restricted to only match NULL company_id rows? → A: Yes, add `AND w.Company_ID IS NULL` to prevent fan-out. Add validation tests.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Correct Warranty Status for xFluid Devices with Unlisted Demand Groups (Priority: P1)

As a warranty report consumer (e.g., Nik Klanderud), when reviewing the Warranty Report Data Feed, I expect all devices with valid shipping dates to display an accurate warranty status regardless of whether their demand group is explicitly listed in the `product_warranty_terms` table or which platform (Wesroc/xFluid) they belong to.

**Why this priority**: 12,232 xFluid UTM-RLS devices are currently showing as "Not in Warranty" when they should all be within warranty. This is a data accuracy issue affecting stakeholder trust and downstream reporting in Power BI.

**Independent Test**: Query the `warranty_report_data_feed` view for `Demand Group = 'UTM-RLS'` and verify that all devices shipped after March 2021 show `In Warranty Flag = 'Y'`.

**Acceptance Scenarios**:

1. **Given** an xFluid device with demand group `UTM-RLS` shipped on 2024-08-30, **When** the warranty report view is queried, **Then** it shows a 60-month warranty period (or 120 months for company 123), a corresponding warranty end date, and `In Warranty Flag = 'Y'`.
2. **Given** a Wesroc device with demand group `UTM-RLS` shipped on 2024-08-30, **When** the warranty report view is queried, **Then** it also shows a 60-month warranty period and `In Warranty Flag = 'Y'`.
3. **Given** a device with a demand group not listed in `product_warranty_terms` (e.g., any future new demand group) on either platform, **When** the warranty report view is queried, **Then** it falls back to the standard warranty period (60 months default, or 36 months for RTM/RTM-BC/STM).

---

### User Story 2 - Consistent Warranty Rules Across Platforms (Priority: P2)

As the data engineering team, I need the warranty fallback logic to apply equally to both Wesroc and xFluid platforms, since both platforms use identical warranty periods as defined in the `WESROC_WARRANTY.xlsx` reference file.

**Why this priority**: The current view has a Wesroc-only hardcoded fallback. Any new demand group added to xFluid that is not in `product_warranty_terms` will silently get NULL warranty, causing the same bug to recur.

**Independent Test**: Insert a test device on the xFluid platform with any demand group not in `product_warranty_terms` and verify it receives the correct fallback warranty period.

**Acceptance Scenarios**:

1. **Given** an xFluid device with a demand group not in `product_warranty_terms` and the demand group is NOT `RTM`, `RTM-BC`, or `STM`, **When** the warranty view is computed, **Then** the warranty period defaults to 60 months.
2. **Given** an xFluid device with demand group `RTM`, `RTM-BC`, or `STM` not matched in `product_warranty_terms`, **When** the warranty view is computed, **Then** the warranty period defaults to 36 months.

---

### Edge Cases

- What happens when a device has a demand group in `product_warranty_terms` for one company but not for the device's company? The specific warranty join (`ws`) returns NULL, but the standard warranty join (`w`) matches the NULL company_id default row only (after FR-008 fix).
- What happens when the standard join (`w`) matches multiple rows? After the FR-008 fix, it only matches the single NULL company_id row per platform/demand group, so no fan-out occurs.
- What happens when a device has no shipping date, no invoice date, and no order date? The warranty initial date is NULL → warranty end date is NULL → device shows as "Not in Warranty" with cohort "N/A - No Shipping Date". This is expected behavior.
- What happens if a new platform is added beyond Wesroc/xFluid? The WHERE clause filters to only those two platforms, so no impact. If a new platform is added to the WHERE clause in the future, the fallback logic should also apply to it.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The warranty period fallback logic MUST apply to both Wesroc and xFluid platforms equally, not only to Wesroc.
- **FR-002**: When a device's demand group is not found in `product_warranty_terms` via either join (specific or standard), the system MUST default to 60 months for all demand groups except `RTM`, `RTM-BC`, and `STM`.
- **FR-003**: When a device's demand group is `RTM`, `RTM-BC`, or `STM` and not matched in `product_warranty_terms`, the system MUST default to 36 months regardless of platform.
- **FR-004**: When a device's demand group IS found in `product_warranty_terms`, the table value MUST take precedence over the fallback default.
- **FR-005**: ~~REVISED~~ UTM-RLS is NOT in the `WESROC_WARRANTY.xlsx` reference file. No UTM-RLS rows are added to `product_warranty_terms`. UTM-RLS devices receive 60 months via the CASE fallback expression (`coalesce(w.warranty_period, 60)`), regardless of company or platform.
- **FR-006**: The `product_warranty_terms` table MUST be updated to add company 3 rows for all 12 demand groups (CTM, FTM, FTM-GPS, RTM-BC, RTM, UTM, UTM-GPS, UTM-GPS-RLS, UTM-GPS-HDP, UTM-OTHER, UTM-HDP, STM) on both WESROC and XFLUID platforms, matching the Excel reference (60 months standard, 36 for RTM/RTM-BC/STM).
- **FR-007**: ~~REMOVED~~ The Excel reference file is the source of truth and is NOT modified. UTM-RLS was never in the Excel.
- **FR-008**: The standard warranty join (`w`) MUST be restricted to only match default rows by adding `AND w.Company_ID IS NULL`. This prevents row fan-out when multiple company-specific rows exist for the same demand group.

### Key Entities

- **product_warranty_terms**: Reference table with warranty periods per platform/company/demand group. Sourced from [`WESROC_WARRANTY.xlsx`](https://dollc.sharepoint.com/:x:/r/sites/CustomerSuccess475/_layouts/15/Doc2.aspx?action=edit&sourcedoc=%7Bd29358de-cbad-4dc2-8685-1a9267df8ce7%7D&wdOrigin=TEAMS-MAGLEV.undefined_ns.rwc&wdExp=TEAMS-TREATMENT&wdhostclicktime=1773755338871&web=1). Updated in this change to add missing company 3 rows. UTM-RLS is NOT in the Excel and is handled by the CASE fallback.
- **erp_master_unit_billing_report_feed**: Source billing data containing device records with platform, company, demand group, and date fields.
- **warranty_report_data_feed**: View that joins billing data with warranty terms and computes warranty status. This is the entity being fixed.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Zero UTM-RLS devices with valid shipping dates show as "Not in Warranty" (currently 12,232 are incorrectly flagged).
- **SC-002**: All devices on both platforms with unlisted demand groups receive a non-NULL warranty period (60 months default, 36 for RTM/RTM-BC/STM).
- **SC-003**: No change in warranty status for devices whose demand groups ARE listed in `product_warranty_terms` — existing correct results remain unchanged.
- **SC-004**: The Warranty Report Data Feed Power BI report reflects the corrected data after the next scheduled job run.
- **SC-005**: Join fan-out is eliminated — the gap between total rows and distinct serial numbers is reduced from ~98,204 (pre-fix) to <500 (post-fix, reflecting only pre-existing source-data duplicates).

### Validation Tests

The following SQL queries MUST be run after deployment to validate correctness:

1. **No NULL warranty periods for UTM-RLS**: `SELECT count(*) FROM finance.prod.warranty_report_data_feed WHERE "Demand Group" = 'UTM-RLS' AND "Warranty Period Months" IS NULL` → expected: 0
2. **All recent UTM-RLS in warranty**: `SELECT count(*) FROM finance.prod.warranty_report_data_feed WHERE "Demand Group" = 'UTM-RLS' AND "In Warranty Flag" = 'N' AND "Shipping Date" >= '2021-03-17'` → expected: 0
3. **UTM-RLS devices get 60 months via fallback**: `SELECT DISTINCT "Warranty Period Months" FROM finance.prod.warranty_report_data_feed WHERE "Demand Group" = 'UTM-RLS'` → expected: 60. UTM-RLS is not in the warranty terms table; all UTM-RLS devices receive 60 months from the CASE fallback regardless of company.
4. **No row duplication from join**: `SELECT count(*) as total, count(DISTINCT "Serial Number") as distinct_serials FROM finance.prod.warranty_report_data_feed` → the gap between total and distinct_serials MUST be less than 500. Note: ~417 serial numbers have legitimate source-data duplicates (devices appearing under multiple demand groups); these pre-date the fix. Before the FR-008 join fix, the gap was ~98,204 rows due to fan-out. The fix eliminates fan-out while pre-existing source duplicates remain.
5. **Standard warranty join returns single row**: `SELECT Platform, Demand_Group, count(*) FROM finance.prod.product_warranty_terms WHERE Company_ID IS NULL GROUP BY Platform, Demand_Group HAVING count(*) > 1` → expected: 0 rows

## Assumptions

- Wesroc and xFluid share identical warranty period rules. This is confirmed by the `WESROC_WARRANTY.xlsx` file which defines the same periods for both platforms across all companies and demand groups.
- The standard fallback warranty period for non-RTM/RTM-BC/STM demand groups is 60 months. This is consistent with the existing Wesroc hardcoded fallback and the Excel reference.
- The `product_warranty_terms` table is the single source of truth for explicit warranty overrides. The `WESROC_WARRANTY.xlsx` Excel file is the reference — the table must match the Excel exactly. When a demand group is not in the table (e.g., UTM-RLS), the CASE fallback applies (60 months default, 36 for RTM/RTM-BC/STM).
- UTM-RLS is NOT in the Excel reference file and therefore is NOT added to `product_warranty_terms`. All UTM-RLS devices receive 60 months from the CASE fallback, regardless of company. The Excel is never modified — it is followed as the source of truth.
