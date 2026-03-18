# Tasks: Fix Warranty Period Fallback for xFluid Devices

**Input**: Design documents from `/specs/001-fix-warranty-fallback/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, quickstart.md

**Tests**: Validation SQL queries are included as tasks — these are ad-hoc queries run via Databricks CLI after deployment (per spec validation tests VT-001 through VT-005).

**Note**: The CASE expression fix (FR-001/FR-002/FR-003) was already applied during initial investigation. T011 verifies this.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files/sections, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2)
- Include exact file paths in descriptions

## Phase 1: Setup

**Purpose**: Ensure branch and working environment are ready

- [X] T001 Verify branch `001-fix-warranty-fallback` is checked out and up to date
- [X] T002 Verify Databricks CLI connectivity with `databricks api get /api/2.0/clusters/list -p cesartozzi`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Data changes to `product_warranty_terms` that MUST be in place before view logic changes can work correctly

**CRITICAL**: The view fix (User Stories 1 & 2) depends on company 3 rows existing in the table. These INSERT changes must come first. UTM-RLS is NOT in the Excel reference — UTM-RLS devices are handled by the CASE fallback (60 months default).

- [X] ~~T003 N/A — UTM-RLS is not in the Excel reference; handled by CASE fallback~~
- [X] ~~T004 N/A — UTM-RLS is not in the Excel reference; handled by CASE fallback~~
- [X] ~~T005 N/A — UTM-RLS is not in the Excel reference; handled by CASE fallback~~
- [X] ~~T006 N/A — UTM-RLS is not in the Excel reference; handled by CASE fallback~~
- [X] ~~T007 N/A — UTM-RLS is not in the Excel reference; handled by CASE fallback~~
- [X] T008 Add company 3 rows for all 12 demand groups (CTM, FTM, FTM-GPS, RTM-BC, RTM, UTM, UTM-GPS, UTM-GPS-RLS, UTM-GPS-HDP, UTM-OTHER, UTM-HDP, STM) on WESROC platform in `src/warranty_report_data_feed.sql` INSERT statement — 60 months standard, 36 for RTM/RTM-BC/STM
- [X] T009 [P] Add company 3 rows for all 12 demand groups on XFLUID platform in `src/warranty_report_data_feed.sql` INSERT statement — same periods as WESROC

**Note**: UTM-RLS is not in the Excel reference file. UTM-RLS devices get 60 months via the CASE fallback.

---

## Phase 3: User Story 1 — Correct Warranty Status for xFluid Devices (Priority: P1)

**Goal**: Fix 12,232 xFluid UTM-RLS devices incorrectly showing as "Not in Warranty" by making the warranty fallback platform-agnostic and fixing the standard warranty join.

**Independent Test**: Query the view for `Demand Group = 'UTM-RLS'` and verify all devices shipped after March 2021 show `In Warranty Flag = 'Y'`.

### Implementation for User Story 1

- [X] T010 [US1] Add `AND w.Company_ID IS NULL` to the standard warranty join condition in the CREATE VIEW statement in `src/warranty_report_data_feed.sql` (line ~191, after `and d.Demand_Group = w.Demand_Group`)
- [X] T011 [US1] Verify the CASE expression for `Warranty Period Months` in `src/warranty_report_data_feed.sql` uses platform-agnostic fallback: `else coalesce(w.warranty_period, 60)` — confirm no `d.platform = 'Wesroc'` condition remains (already applied, verify only)

### Validation for User Story 1

- [X] T012 [US1] Deploy notebook to Databricks: `databricks bundle deploy -t prod -p cesartozzi` and run job: `databricks bundle run warranty_report_job -t prod -p cesartozzi`
- [X] T013 [US1] Run VT-001: Verify zero NULL warranty periods for UTM-RLS — `SELECT count(*) FROM finance.prod.warranty_report_data_feed WHERE "Demand Group" = 'UTM-RLS' AND "Warranty Period Months" IS NULL` → expected: 0
- [X] T014 [US1] Run VT-002: Verify all recent UTM-RLS in warranty — `SELECT count(*) FROM finance.prod.warranty_report_data_feed WHERE "Demand Group" = 'UTM-RLS' AND "In Warranty Flag" = 'N' AND "Shipping Date" >= '2021-03-17'` → expected: 0
- [X] T015 [US1] Run VT-003: Verify UTM-RLS devices get 60 months via fallback — `SELECT DISTINCT "Warranty Period Months" FROM finance.prod.warranty_report_data_feed WHERE "Demand Group" = 'UTM-RLS'` → expected: 60 (CASE fallback, no table row)

**Checkpoint**: All xFluid UTM-RLS devices now show correct warranty status. User Story 1 is complete and independently verified.

---

## Phase 4: User Story 2 — Consistent Warranty Rules Across Platforms (Priority: P2)

**Goal**: Ensure the warranty fallback logic applies equally to both Wesroc and xFluid platforms so future demand groups never silently get NULL warranty.

**Independent Test**: Verify that no device on either platform has a NULL warranty period when a valid shipping date exists.

### Validation for User Story 2

- [X] T016 [US2] Run VT-004: Verify join fan-out eliminated — `SELECT count(*) as total, count(DISTINCT "Serial Number") as distinct_serials FROM finance.prod.warranty_report_data_feed` → gap between total and distinct_serials MUST be <500 (pre-existing source duplicates; was ~98K before fix)
- [X] T017 [US2] Run VT-005: Verify standard warranty join returns single row per key — `SELECT Platform, Demand_Group, count(*) FROM finance.prod.product_warranty_terms WHERE Company_ID IS NULL GROUP BY Platform, Demand_Group HAVING count(*) > 1` → expected: 0 rows

**Checkpoint**: Warranty logic is platform-agnostic and join produces exactly one match per device. User Story 2 is verified.

---

## Phase 5: Polish & Cross-Cutting Concerns

**Purpose**: Documentation, reference file sync, and final commit

- [X] ~~T018 N/A — Excel is the source of truth and is NOT modified (UTM-RLS was never in the Excel)~~
- [ ] T019 [P] Update `docs/warranty-logic.md` to document UTM-RLS and company 3 additions
- [ ] T020 Verify Power BI DirectQuery refresh completed successfully in "Anova Datasets" workspace
- [ ] T021 Confirm in Power BI dashboard that UTM-RLS devices show as "In Warranty" for Aug 2024 – present
- [ ] T022 Commit all changes and push to `001-fix-warranty-fallback` branch
- [ ] T023 Create pull request to merge `001-fix-warranty-fallback` into `main`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — start immediately
- **Foundational (Phase 2)**: Depends on Setup — BLOCKS all user stories
- **User Story 1 (Phase 3)**: Depends on Foundational — core fix
- **User Story 2 (Phase 4)**: Depends on User Story 1 deployment (T012) — validation only (no new code)
- **Polish (Phase 5)**: Depends on both user stories passing validation

### User Story Dependencies

- **User Story 1 (P1)**: Depends on Phase 2 (UTM-RLS and company 3 rows in table). Implements join fix + deploys + validates.
- **User Story 2 (P2)**: No additional code changes — validates that the Phase 2 + US1 changes also satisfy cross-platform consistency. Runs after US1 deployment.

### Within Each Phase

- T003–T009 (Foundational): All INSERT row additions are in the same file section. T003 adds the first UTM-RLS block; T004–T007 are parallel additions for other companies. T008–T009 add company 3 blocks.
- T010–T011 (US1 Implementation): T010 is the join fix; T011 is verification only.
- T012 (Deploy): Must complete before any validation task (T013–T017).
- T013–T015 (US1 Validation): Can run in parallel after deployment.
- T016–T017 (US2 Validation): Can run in parallel after deployment.

### Parallel Opportunities

- T004, T005, T006, T007 can all run in parallel (different company UTM-RLS rows)
- T008, T009 can run in parallel (WESROC vs XFLUID company 3 blocks)
- T013, T014, T015 can run in parallel (independent validation queries)
- T016, T017 can run in parallel (independent validation queries)
- T018, T019 can run in parallel (different files)

---

## Parallel Example: Foundational Phase

```
# Add UTM-RLS rows for all companies in parallel:
Task T004: "Add UTM-RLS rows for company 418 in src/warranty_report_data_feed.sql"
Task T005: "Add UTM-RLS rows for company 999 in src/warranty_report_data_feed.sql"
Task T006: "Add UTM-RLS rows for company 123 in src/warranty_report_data_feed.sql"
Task T007: "Add UTM-RLS rows for NULL company in src/warranty_report_data_feed.sql"

# Add company 3 blocks in parallel:
Task T008: "Add company 3 rows for WESROC in src/warranty_report_data_feed.sql"
Task T009: "Add company 3 rows for XFLUID in src/warranty_report_data_feed.sql"
```

## Parallel Example: Validation

```
# Run all VT queries in parallel after deployment:
Task T013: "VT-001 — No NULL warranty periods for UTM-RLS"
Task T014: "VT-002 — All recent UTM-RLS in warranty"
Task T015: "VT-003 — Company 123 UTM-RLS gets 120 months"
Task T016: "VT-004 — No row duplication from join"
Task T017: "VT-005 — Standard warranty join single row per key"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (verify branch and CLI)
2. Complete Phase 2: Foundational (add UTM-RLS + company 3 rows to INSERT)
3. Complete Phase 3: User Story 1 (join fix + deploy + validate)
4. **STOP and VALIDATE**: Run VT-001, VT-002, VT-003 — confirm fix works
5. Deploy/demo to stakeholder (Nik Klanderud)

### Incremental Delivery

1. Setup + Foundational → Table data ready
2. User Story 1 → Deploy + validate → **MVP delivered** (12,232 devices fixed)
3. User Story 2 → Validate cross-platform consistency → Regression safety confirmed
4. Polish → Docs, Excel sync, PR → Feature complete
