-- Databricks notebook source
-- CREATE OR REPLACE TABLE finance.stag.product_warranty_terms;
CREATE OR REPLACE TABLE  finance.stag.product_warranty_terms (
    PLATFORM VARCHAR(255),
    COMPANY_ID VARCHAR(255),
    DEMAND_GROUP VARCHAR(255),
    WARRANTY_PERIOD INT
);

-- COMMAND ----------

INSERT INTO finance.stag.product_warranty_terms  (PLATFORM, COMPANY_ID, DEMAND_GROUP, WARRANTY_PERIOD)
VALUES
('WESROC', '888', 'CTM', 60),
('WESROC', '888', 'FTM', 60),
('WESROC', '888', 'FTM-GPS', 60),
('WESROC', '888', 'RTM-BC', 36),
('WESROC', '888', 'RTM', 60),
('WESROC', '888', 'UTM', 60),
('WESROC', '888', 'UTM-GPS', 60),
('WESROC', '888', 'UTM-GPS-RLS', 60),
('WESROC', '888', 'UTM-GPS-HDP', 60),
('WESROC', '888', 'UTM-OTHER', 60),
('WESROC', '888', 'UTM-HDP', 60),
('WESROC', '888', 'STM', 36),
('WESROC', '418', 'CTM', 60),
('WESROC', '418', 'FTM', 60),
('WESROC', '418', 'FTM-GPS', 60),
('WESROC', '418', 'RTM-BC', 36),
('WESROC', '418', 'RTM', 60),
('WESROC', '418', 'UTM', 60),
('WESROC', '418', 'UTM-GPS', 60),
('WESROC', '418', 'UTM-GPS-RLS', 60),
('WESROC', '418', 'UTM-GPS-HDP', 60),
('WESROC', '418', 'UTM-OTHER', 60),
('WESROC', '418', 'UTM-HDP', 60),
('WESROC', '418', 'STM', 36),
('WESROC', '999', 'CTM', 60),
('WESROC', '999', 'FTM', 60),
('WESROC', '999', 'FTM-GPS', 60),
('WESROC', '999', 'RTM-BC', 36),
('WESROC', '999', 'RTM', 60),
('WESROC', '999', 'UTM', 60),
('WESROC', '999', 'UTM-GPS', 60),
('WESROC', '999', 'UTM-GPS-RLS', 60),
('WESROC', '999', 'UTM-GPS-HDP', 60),
('WESROC', '999', 'UTM-OTHER', 60),
('WESROC', '999', 'UTM-HDP', 60),
('WESROC', '999', 'STM', 36),
('WESROC', '123', 'CTM', 60),
('WESROC', '123', 'FTM', 60),
('WESROC', '123', 'FTM-GPS', 60),
('WESROC', '123', 'RTM-BC', 36),
('WESROC', '123', 'RTM', 36),
('WESROC', '123', 'UTM', 120),
('WESROC', '123', 'UTM-GPS', 120),
('WESROC', '123', 'UTM-GPS-RLS', 120),
('WESROC', '123', 'UTM-GPS-HDP', 120),
('WESROC', '123', 'UTM-OTHER', 120),
('WESROC', '123', 'UTM-HDP', 120),
('WESROC', '123', 'STM', 36),
('WESROC', '3', 'CTM', 60),
('WESROC', '3', 'FTM', 60),
('WESROC', '3', 'FTM-GPS', 60),
('WESROC', '3', 'RTM-BC', 36),
('WESROC', '3', 'RTM', 36),
('WESROC', '3', 'UTM', 60),
('WESROC', '3', 'UTM-GPS', 60),
('WESROC', '3', 'UTM-GPS-RLS', 60),
('WESROC', '3', 'UTM-GPS-HDP', 60),
('WESROC', '3', 'UTM-OTHER', 60),
('WESROC', '3', 'UTM-HDP', 60),
('WESROC', '3', 'STM', 36),
('WESROC', NULL, 'CTM', 60),
('WESROC', NULL, 'FTM', 60),
('WESROC', NULL, 'FTM-GPS', 60),
('WESROC', NULL, 'RTM-BC', 36),
('WESROC', NULL, 'RTM', 36),
('WESROC', NULL, 'UTM', 60),
('WESROC', NULL, 'UTM-GPS', 60),
('WESROC', NULL, 'UTM-GPS-RLS', 60),
('WESROC', NULL, 'UTM-GPS-HDP', 60),
('WESROC', NULL, 'UTM-OTHER', 60),
('WESROC', NULL, 'UTM-HDP', 60),
('WESROC', NULL, 'STM', 36),
('XFLUID', '888', 'CTM', 60),
('XFLUID', '888', 'FTM', 60),
('XFLUID', '888', 'FTM-GPS', 60),
('XFLUID', '888', 'RTM-BC', 36),
('XFLUID', '888', 'RTM', 60),
('XFLUID', '888', 'UTM', 60),
('XFLUID', '888', 'UTM-GPS', 60),
('XFLUID', '888', 'UTM-GPS-RLS', 60),
('XFLUID', '888', 'UTM-GPS-HDP', 60),
('XFLUID', '888', 'UTM-OTHER', 60),
('XFLUID', '888', 'UTM-HDP', 60),
('XFLUID', '888', 'STM', 36),
('XFLUID', '418', 'CTM', 60),
('XFLUID', '418', 'FTM', 60),
('XFLUID', '418', 'FTM-GPS', 60),
('XFLUID', '418', 'RTM-BC', 36),
('XFLUID', '418', 'RTM', 60),
('XFLUID', '418', 'UTM', 60),
('XFLUID', '418', 'UTM-GPS', 60),
('XFLUID', '418', 'UTM-GPS-RLS', 60),
('XFLUID', '418', 'UTM-GPS-HDP', 60),
('XFLUID', '418', 'UTM-OTHER', 60),
('XFLUID', '418', 'UTM-HDP', 60),
('XFLUID', '418', 'STM', 36),
('XFLUID', '999', 'CTM', 60),
('XFLUID', '999', 'FTM', 60),
('XFLUID', '999', 'FTM-GPS', 60),
('XFLUID', '999', 'RTM-BC', 36),
('XFLUID', '999', 'RTM', 60),
('XFLUID', '999', 'UTM', 60),
('XFLUID', '999', 'UTM-GPS', 60),
('XFLUID', '999', 'UTM-GPS-RLS', 60),
('XFLUID', '999', 'UTM-GPS-HDP', 60),
('XFLUID', '999', 'UTM-OTHER', 60),
('XFLUID', '999', 'UTM-HDP', 60),
('XFLUID', '999', 'STM', 36),
('XFLUID', '123', 'CTM', 60),
('XFLUID', '123', 'FTM', 60),
('XFLUID', '123', 'FTM-GPS', 60),
('XFLUID', '123', 'RTM-BC', 36),
('XFLUID', '123', 'RTM', 36),
('XFLUID', '123', 'UTM', 120),
('XFLUID', '123', 'UTM-GPS', 120),
('XFLUID', '123', 'UTM-GPS-RLS', 120),
('XFLUID', '123', 'UTM-GPS-HDP', 120),
('XFLUID', '123', 'UTM-OTHER', 120),
('XFLUID', '123', 'UTM-HDP', 120),
('XFLUID', '123', 'STM', 36),
('XFLUID', '3', 'CTM', 60),
('XFLUID', '3', 'FTM', 60),
('XFLUID', '3', 'FTM-GPS', 60),
('XFLUID', '3', 'RTM-BC', 36),
('XFLUID', '3', 'RTM', 36),
('XFLUID', '3', 'UTM', 60),
('XFLUID', '3', 'UTM-GPS', 60),
('XFLUID', '3', 'UTM-GPS-RLS', 60),
('XFLUID', '3', 'UTM-GPS-HDP', 60),
('XFLUID', '3', 'UTM-OTHER', 60),
('XFLUID', '3', 'UTM-HDP', 60),
('XFLUID', '3', 'STM', 36),
('XFLUID', NULL, 'CTM', 60),
('XFLUID', NULL, 'FTM', 60),
('XFLUID', NULL, 'FTM-GPS', 60),
('XFLUID', NULL, 'RTM-BC', 36),
('XFLUID', NULL, 'RTM', 36),
('XFLUID', NULL, 'UTM', 60),
('XFLUID', NULL, 'UTM-GPS', 60),
('XFLUID', NULL, 'UTM-GPS-RLS', 60),
('XFLUID', NULL, 'UTM-GPS-HDP', 60),
('XFLUID', NULL, 'UTM-OTHER', 60),
('XFLUID', NULL, 'UTM-HDP', 60),
('XFLUID', NULL, 'STM', 36);

-- COMMAND ----------

CREATE OR REPLACE VIEW finance.stag.warranty_report_data_feed as
select distinct
  d.platform as Platform,
  d.Company_Name as `Company Name` ,
  d.Company_ID as `Company ID` ,
  d.Serial_Number as `Serial Number`,
  d.Part_Number as `Part Number`,
  d.Set_Number  as `Set Number`,
  d.Shipping_Date as `Shipping Date`,
  d.RMA_Counter as `RMA Counter`,
  d.RMA_Status as `RMA Status`,
  d.Order,
  d.Bill_Date_Month as `Billing Month`,
  d.Bill_Date_Year as `Billing Year`,
  d.Invoice_Date as `Invoice Date`,
  d.Invoice_PO as `Invoice PO`,
  d.Order_Date as `Order Date`,
  d.Flag_GL_Status as `Flag GL Status`,
  d.Demand_Group as `Demand Group`,
   case
    when ws.warranty_period is not null then ws.warranty_period
    when d.demand_group IN ('RTM', 'RTM-BC', 'STM') THEN 36
    else coalesce(w.warranty_period, 60) end as `Warranty Period Months`,
    CASE
      WHEN d.Shipping_Date IS NOT NULL THEN d.Shipping_Date
      WHEN d.Invoice_Date IS NOT NULL AND d.Invoice_Date != 'N/A' THEN try_cast(d.Invoice_Date AS DATE)
      WHEN d.Order_Date IS NOT NULL AND d.Order_Date != 'N/A' THEN try_cast(d.Order_Date AS DATE)
      ELSE NULL
    END AS `Warranty Initial Date`,
  to_date(
    date_add(MONTH, `Warranty Period Months`, `Warranty Initial Date`), 'yyyy-MM-dd'
  ) as `Warranty End Date`,
  case
    when
      `Warranty End Date` >= current_date
    then
      ceil(months_between(`Warranty End Date`, current_date))
    else null
  end as `Warranty Remaining Months`,
  case
    when
      `Warranty End Date` >= current_date
    then
      'Y'
    else 'N'
  end as `In Warranty Flag`,
  case
    when `Warranty Remaining Months` > 60 then '60 - 120'
    when `Warranty Remaining Months` > 36 then '36 - 60'
    when `Warranty Remaining Months` > 24 then '24 - 36'
    when `Warranty Remaining Months` > 12 then '12 - 24'
    when `Warranty Remaining Months` >= 0 then '0 - 12'
    when `Warranty Initial Date` is null then 'N/A - No Shipping Date'
    else "Warranty Expired" end as `Warranty Remaining Months Cohort`,
    case
    when `Warranty Initial Date` is null then 7
    when `Warranty Remaining Months` > 60 then 6
    when `Warranty Remaining Months` > 36 then 5
    when `Warranty Remaining Months` > 24 then 4
    when `Warranty Remaining Months` > 12 then 3
    when `Warranty Remaining Months` > 0 then 2
    else 1 end as `Warranty Remaining Months Sort`
from
  finance.prod.erp_master_unit_billing_report_feed d
    left join finance.stag.product_warranty_terms ws --specific warranty
      on lower(d.platform) = lower(ws.platform)
      and d.Company_ID = ws.Company_ID
      and d.Demand_Group = ws.Demand_Group
    left join finance.stag.product_warranty_terms w --standard warranty
      on lower(d.platform) = lower(w.platform)
      and d.Demand_Group = w.Demand_Group
      and w.Company_ID IS NULL
where
  d.Platform in ('Wesroc', 'xFluid')
 and d.Bill_Date_Month IN (
                          SELECT MAX(bill_date_month)
                            FROM finance.prod.erp_master_unit_billing_report_feed
                            WHERE platform = 'Wesroc'

                            UNION

                            SELECT MAX(bill_date_month)
                            FROM finance.prod.erp_master_unit_billing_report_feed
                            WHERE platform = 'xFluid'
                        );
