# Warranty Report Data Feed

A Databricks SQL data pipeline that calculates warranty status for Wesroc and xFluid devices. The output view powers a Power BI DirectQuery report used by Operations and Customer Success teams.

## Overview

The pipeline runs daily at 6:00 AM UTC as a Databricks job. It:

1. **Rebuilds the warranty terms lookup table** (`finance.prod.product_warranty_terms`) with per-company and default warranty periods
2. **Creates a view** (`finance.prod.warranty_report_data_feed`) that joins device billing data with warranty terms to compute warranty status per device
3. **Refreshes the Power BI semantic model** via DirectQuery connection to the "Anova Datasets" workspace

## Project Structure

```
├── src/
│   ├── warranty_report_data_feed.sql        # Prod Databricks SQL notebook
│   └── stag_warranty_report_data_feed.sql   # Stag Databricks SQL notebook
├── scripts/
│   └── run_validation.py                    # Post-deployment validation suite
├── PBI Report/                              # Power BI project files (.pbip format)
│   ├── Warranty Report Data Feed.Report/
│   └── Warranty Report Data Feed.SemanticModel/
├── reference/                          # Reference Excel/PBIX files (git-ignored)
│   ├── WESROC_WARRANTY.xlsx            # Source of truth for warranty terms
│   ├── Warranty Report Data Feed.pbix
│   ├── Warranty Report Data Feed.xlsx
│   ├── Dev - Warranty Report Data Feed.pbix
│   └── Dev - Warranty Report Data Feed.xlsx
├── specs/                              # Feature specs (speckit workflow)
├── databricks.yml                      # Databricks Asset Bundle configuration
└── .github/agents/                     # Copilot agent context
```

## Data Pipeline

### Input

- **`finance.prod.erp_master_unit_billing_report_feed`** — Master billing data for all devices, including serial numbers, shipping dates, company IDs, and demand groups. Filtered to the most recent billing month per platform.

### Lookup Table: `product_warranty_terms`

Stores warranty periods (in months) by platform, company, and demand group. Rebuilt on every run via `CREATE OR REPLACE TABLE`.

| Column | Description |
|--------|-------------|
| `PLATFORM` | Device platform: `WESROC` or `XFLUID` |
| `COMPANY_ID` | Company identifier, or `NULL` for the default fallback |
| `DEMAND_GROUP` | Product type (e.g., `UTM`, `CTM`, `RTM-BC`, `UTM-RLS`) |
| `WARRANTY_PERIOD` | Warranty duration in months |

**Key rules:**
- Company-specific rows (e.g., company 123 gets 120 months for UTM products) take priority
- `NULL` company rows serve as the default for any company without a specific override
- Standard periods: 60 months for most products, 36 months for RTM/RTM-BC/STM

### Output View: `warranty_report_data_feed`

Computed columns added to each device record:

| Column | Logic |
|--------|-------|
| `Warranty Period Months` | Company-specific period > RTM/STM override (36mo) > standard lookup > fallback (60mo) |
| `Warranty Initial Date` | First non-null of: Shipping Date, Invoice Date, Order Date |
| `Warranty End Date` | Initial Date + Warranty Period Months |
| `Warranty Remaining Months` | Months between end date and today (null if expired) |
| `In Warranty Flag` | `Y` if end date >= today, else `N` |
| `Warranty Remaining Months Cohort` | Bucket: `0-12`, `12-24`, `24-36`, `36-60`, `60-120`, `Warranty Expired`, `N/A - No Shipping Date` |
| `Warranty Remaining Months Sort` | Numeric sort order for the cohort (1-7) |

### Join Logic

The view uses two left joins against `product_warranty_terms`:

1. **Specific warranty** (`ws`): matches on `platform + company_id + demand_group`
2. **Standard warranty** (`w`): matches on `platform + demand_group` where `company_id IS NULL`

The CASE expression for `Warranty Period Months` prioritizes the specific match, then applies a 36-month override for RTM/RTM-BC/STM, and falls back to `coalesce(standard_lookup, 60)`.

## Deployment

### Prerequisites

- [Databricks CLI](https://docs.databricks.com/dev-tools/cli/index.html) v0.290+ with profile `cesartozzi`
- Access to SQL Warehouse `9f4eaa10188059af`
- Write access to `finance.prod` and `finance.stag` schemas in Unity Catalog

### Notebook Workspace Paths

| Environment | Path |
|-------------|------|
| **Prod** | `/Workspace/Users/cesar.tozzi@anova.com/Warranty Report/warranty_report_data_feed` |
| **Stag** | `/Workspace/Users/cesar.tozzi@anova.com/Warranty Report/stag_warranty_report_data_feed` |

### Deploy

> **Do NOT use `databricks bundle deploy`** — it creates duplicate jobs. Upload notebooks manually instead.

```powershell
# 1. Upload notebook (staging first, then prod after validation)
databricks workspace import "/Workspace/Users/cesar.tozzi@anova.com/Warranty Report/stag_warranty_report_data_feed" --file "src/stag_warranty_report_data_feed.sql" --format SOURCE --language SQL -p cesartozzi --overwrite

# 2. Run the stag job
databricks bundle run warranty_report_job -t stag -p cesartozzi

# 3. Validate staging
python scripts/run_validation.py finance.stag

# 4. If staging passes, upload and run prod
databricks workspace import "/Workspace/Users/cesar.tozzi@anova.com/Warranty Report/warranty_report_data_feed" --file "src/warranty_report_data_feed.sql" --format SOURCE --language SQL -p cesartozzi --overwrite
databricks bundle run warranty_report_job -t prod -p cesartozzi

# 5. Validate production
python scripts/run_validation.py finance.prod
```

### Validate

Run the validation suite against either schema:

```powershell
python scripts/run_validation.py finance.stag   # or finance.prod
```

## Job Configuration

| Setting | Prod (363144473665298) | Stag (1057690009790229) |
|---------|----------------------|----------------------|
| Name | Prod. Wesroc Warranty Report | Stag. Wesroc Warranty Report |
| Schedule | Daily at 6:00 AM UTC | PAUSED |
| Warehouse | `9f4eaa10188059af` | `9f4eaa10188059af` |
| Failure alerts | nuno.monteiro@anova.com, cesar.tozzi@anova.com | nuno.monteiro@anova.com, cesar.tozzi@anova.com |
| Power BI refresh | DirectQuery to "Anova Datasets" workspace | — |

## Reference Files

The `reference/` folder contains Excel and PBIX files that are git-ignored (binary files). The source of truth for warranty terms is `WESROC_WARRANTY.xlsx`, maintained on SharePoint. **The Excel is never modified to match the code — the code always follows the Excel.**
