# View Output Schema

Complete column reference for `finance.prod.warranty_report_data_feed`.

## Columns

| # | Column | Type | Source | Description |
|---|--------|------|--------|-------------|
| 1 | `Platform` | STRING | `d.platform` | Device platform: `Wesroc` or `xFluid` |
| 2 | `Company Name` | STRING | `d.Company_Name` | Customer company name |
| 3 | `Company ID` | STRING | `d.Company_ID` | Customer company identifier |
| 4 | `Serial Number` | STRING | `d.Serial_Number` | Device serial number |
| 5 | `Part Number` | STRING | `d.Part_Number` | Device part number |
| 6 | `Set Number` | STRING | `d.Set_Number` | Device set number |
| 7 | `Shipping Date` | DATE | `d.Shipping_Date` | Date the device was shipped |
| 8 | `RMA Counter` | INT | `d.RMA_Counter` | Return merchandise authorization count |
| 9 | `RMA Status` | STRING | `d.RMA_Status` | Current RMA status |
| 10 | `Order` | STRING | `d.Order` | Order identifier |
| 11 | `Billing Month` | STRING | `d.Bill_Date_Month` | Billing period month |
| 12 | `Billing Year` | STRING | `d.Bill_Date_Year` | Billing period year |
| 13 | `Invoice Date` | STRING | `d.Invoice_Date` | Invoice date (may be 'N/A') |
| 14 | `Invoice PO` | STRING | `d.Invoice_PO` | Invoice purchase order number |
| 15 | `Order Date` | STRING | `d.Order_Date` | Order date (may be 'N/A') |
| 16 | `Flag GL Status` | STRING | `d.Flag_GL_Status` | General ledger status flag |
| 17 | `Demand Group` | STRING | `d.Demand_Group` | Product demand group (e.g., UTM, CTM, RTM-BC) |
| 18 | `Warranty Period Months` | INT | Computed | Warranty duration in months (see [warranty-logic.md](warranty-logic.md)) |
| 19 | `Warranty Initial Date` | DATE | Computed | Warranty start date (first of: shipping, invoice, order) |
| 20 | `Warranty End Date` | DATE | Computed | Warranty expiration date |
| 21 | `Warranty Remaining Months` | DOUBLE | Computed | Months until warranty expires (null if expired) |
| 22 | `In Warranty Flag` | STRING | Computed | `Y` = in warranty, `N` = expired |
| 23 | `Warranty Remaining Months Cohort` | STRING | Computed | Time bucket for dashboard filtering |
| 24 | `Warranty Remaining Months Sort` | INT | Computed | Numeric sort key for cohort (1-7) |

## Power BI Usage

This view is consumed via DirectQuery by the **Warranty Report Data Feed** semantic model in the "Anova Datasets" Power BI workspace. The DirectQuery connection ensures the dashboard always reflects the latest data without import scheduling.

Key dashboard measures typically use:
- `In Warranty Flag` for warranty/expired segmentation
- `Warranty Remaining Months Cohort` + `Sort` for cohort bar charts
- `Platform` and `Demand Group` for slicers
- `Company Name` / `Company ID` for company-level filtering
