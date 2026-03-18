# Tasks: Dynamic Schema Parameter in Power BI

**Input**: Design documents from `/specs/002-pbi-dynamic-schema/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, quickstart.md

**Tests**: Visual verification in Power BI Desktop after parameter change + refresh.

**Note**: The `Environment` parameter already exists with `DEV`/`STG`/`PRD` values. Only the M query mapping needs updating.

## Phase 1: Setup

- [X] T001 Verify branch `002-pbi-dynamic-schema` is checked out
- [X] T002 Verify `finance.stag` tables/views exist (staging job has been run) — view: 837,176 rows, table: 156 rows

---

## Phase 2: Implementation

- [X] T003 Add `DB_STG` variable and `STG` branch to the partition M query in `PBI Report/Warranty Report Data Feed.SemanticModel/definition/tables/Warranty Report Data Feed.tmdl`
- [X] T003b Set `Environment` current value to `STG` in `expressions.tmdl` for immediate testing

---

## Phase 3: Validation

- [ ] T004 Open PBIP in Power BI Desktop, set `Environment` to `STG`, refresh, verify staging data loads
- [ ] T005 Set `Environment` back to `PRD`, refresh, verify production data loads
- [ ] T006 Set `Environment` to `DEV`, refresh, verify dev data loads (regression check)

---

## Phase 4: Polish

- [ ] T007 Commit changes and push to `002-pbi-dynamic-schema` branch

---

## Dependencies & Execution Order

- T001–T002: Setup — no dependencies
- T003: Implementation — depends on T001–T002
- T004–T006: Validation — depends on T003, can run sequentially (same Power BI Desktop session)
- T007: Polish — depends on T004–T006 passing
