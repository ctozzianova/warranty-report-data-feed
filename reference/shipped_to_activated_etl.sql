-- Databricks notebook source
-- Added on 23/10/2025 by ctozzi - Epic:BI-219
--loads the configuration table for devices that will not activate
CREATE OR REPLACE TABLE finance.dev.will_not_active_devices AS
SELECT 
  CAST(TRIM (rule_type) AS STRING) AS rule_type,
  CAST(serial_number AS STRING) AS serial_number,
  CAST(TRIM(part_number) AS STRING) AS part_number,
  CAST(TRIM(company_name) AS STRING) AS company_name,
  CAST(reason AS STRING) AS reason,
  to_date(created_date, 'MM/dd/yyyy') AS created_date,
  CAST(inserted_by AS STRING) AS inserted_by
FROM read_files(
  '/Volumes/finance/dev/finance_dev_volume/will_not_active_devices.csv',
  format => 'csv',
  header => true,
  inferSchema => false
)

-- COMMAND ----------

CREATE OR REPLACE TEMP VIEW unify_active_devices as 

   select serialnumber, min(firstCommunication) as firstCommunication
      from (
            select  serialNumber , case when  min(firstCommunication) = 'N/A' then null else min(firstCommunication) end  firstCommunication
            from stag.raw_unify.devices_eu
        --   where owner = 'GASIB' 
            group by serialNumber
            union all
              select  serialNumber , case when  min(firstCommunication) = 'N/A' then null else min(firstCommunication) end  firstCommunication
            from stag.raw_unify.devices_us
        --   where owner = 'GASIB' 
            group by serialNumber
      ) b group by serialnumber



-- COMMAND ----------

CREATE OR REPLACE TEMP VIEW will_not_activate_rules as 
  select 
    rule_type
    , serial_number
    , part_number
    , company_name
  from finance.dev.will_not_active_devices



-- COMMAND ----------

CREATE OR REPLACE TEMP VIEW wesroc_devices as 
 select distinct serial_number
    , Base_ID
    , `Order`
    , part_number
    , Set_Number
    , 'Wesroc' as platform
    , Company_Name
    , Order_Date
    , Demand_Group
    , Forecast_Model
    , Report_Company_Name
    , Report_Group_Name
    , customer_segment
    , customer_sub_segment 
    , order_ship_to_country
    , order_ship_to_state
    , Ship_To_Zip
    , current_sales_rep
    , order_sales_rep 
    , coalesce(invoice_date,Shipping_Date) as Shipping_Date
    , Reporting_HaaS_SaaS
   -- , case when Shipping_Date is null then Order_Date else shipping_date end as Shipping_Date
    , First_Bill_Date
    , First_NonZero_Bill_Date
    , Flag_GL_Status
    
  
  from stag.curated_finance.wesroc_bills_pivot_total


-- COMMAND ----------

CREATE OR REPLACE TEMP VIEW  wesroc_comms as 
    select base_id
      , cast(min(communication_start_date) as date) as min_activation_date
  from   stag.raw_wesroc.communicationstartdate 
 -- where base_id = '992011327981'
  group by base_id



-- COMMAND ----------

--changed on 23/10/2025 by ctozzi - added data type casting
CREATE OR REPLACE TEMP view wesroc_combined as

 select case when Company_Name like '%GASLOG%' then 'Internal' 
            when company_name = 'DATA ONLINE LLC'  then 'Internal'
            else  'Wesroc' end as platform
    , d.serial_number as deviceid 
    , d.Company_Name as company_name
    , '' as device_create_date
    , CAST(Order_Date AS STRING) as order_date
    , case when d.Flag_GL_Status = 'Capitalized' then 'HaaS' else 'SaaS' end as Haas_Upfront
    , d.part_number
    , Demand_Group
    , Forecast_Model
    , Report_Company_Name
    , Report_Group_Name
    , customer_segment
    , customer_sub_segment
    , order_ship_to_country 
    , order_ship_to_state
    , Ship_To_Zip
    , current_sales_rep
    , order_sales_rep
    , Reporting_HaaS_SaaS
    , CAST(d.Shipping_Date AS STRING) as device_ship_date
    , case when c.min_activation_date is null then uac.firstCommunication else CAST(c.min_activation_date AS STRING) end as device_activate_date
   -- , d.max_date_activate as device_last_time_active
    , CAST(d.First_NonZero_Bill_Date AS STRING) as device_first_bill_date
  --  , b.max_bill_date as device_last_bill_date
    , 0 as exclude_from_analysis
    , date_diff( TRY_CAST(d.First_NonZero_Bill_Date AS DATE), TRY_CAST(d.Shipping_Date AS DATE))   as ship_to_bill
    -- , date_diff( c.min_activation_date, d.Shipping_Date) as ship_to_active
    , date_diff( case when c.min_activation_date is null then TRY_CAST(uac.firstCommunication AS DATE) else c.min_activation_date end, TRY_CAST(d.Shipping_Date AS DATE)) as ship_to_active
    , date_diff(TRY_CAST(d.First_NonZero_Bill_Date AS DATE),c.min_activation_date)   as active_to_bill
from wesroc_devices d
  left join wesroc_comms c on c.base_id = d.Base_ID
  left join unify_active_devices uac on d.serial_number = uac.serialnumber
-- where d.Base_ID = '992011327981'

-- COMMAND ----------

--updated on 30/Oct/25 by ctozzi to add devices not billed
CREATE OR REPLACE TEMP view gaslog_combined as

WITH 
-- STEP 1: DEVICE SHIPPING RECORDS
-- Extract device shipping information from uwgaslog_ship_orders_archive
device_shipping AS (
    SELECT DISTINCT
        TRY_CAST(macola AS INT) AS Order_Number,
        TRIM(serial_no) AS Serial_Number,
        CASE WHEN set_no = 'NA' THEN NULL ELSE set_no END AS Set_Number,
        scan_date AS Shipping_Date,
        part_no AS Part_Number
    FROM prod.raw_gaslog.uwgaslog_ship_orders_archive
    WHERE macola IS NOT NULL 
        AND serial_no IS NOT NULL 
        AND TRY_CAST(macola AS INT) IS NOT NULL
        --                 AND scan_date >= '2025-01-01'
        -- and lower(customer) LIKE '%bergquist%'
),

-- STEP 2: MACOLA ORDER DETAILS
-- Get order metadata from curated Macola data
-- Includes sales rep and shipping location information
macola_order_details AS (
    SELECT 
        Order AS Order_Number,
        Order_Date AS Macola_Order_Date,
        Sales_Rep,
        Ship_To_Country,
        Ship_To_State,
        Ship_To_Zip
    FROM prod.curated_macola.macola_orders_curated
    WHERE Order IS NOT NULL
),

-- STEP 3: DEVICE ORDER HISTORY
-- Combine shipping records with Macola order data
device_order_history AS (
    SELECT DISTINCT
        ds.Order_Number,
        ds.Serial_Number,
        ds.Set_Number,
        ds.Shipping_Date,
        ds.Part_Number,
        COALESCE(CAST(mo.Macola_Order_Date AS STRING), CAST(ds.Shipping_Date AS STRING)) AS Order_Date,
        mo.Sales_Rep,
        mo.Ship_To_Country,
        mo.Ship_To_State,
        mo.Ship_To_Zip
    FROM device_shipping ds
    LEFT JOIN macola_order_details mo ON ds.Order_Number = mo.Order_Number
),

-- STEP 5: DEVICE ENRICHMENT AND METADATA
-- Join device order history with billing data and add platform classification
device_billing_enriched AS (
    SELECT 
        doh.Order_Number,
        doh.Serial_Number,
        doh.Part_Number,
        COALESCE(ub.Company_Name, UPPER(gs.name)) AS Company_Name,
        doh.Sales_Rep,
        doh.Ship_To_Country,
        doh.Ship_To_State,
        doh.Ship_To_Zip,
        CASE 
            WHEN gs.global_subscriber_id IN (50,1511,1684,1478,1477,1259,103,2,18,58,97,1434,1435) then 'Internal' --,1264,1641,1599
            WHEN gs.server_no = 4 THEN 'GasLog US' 
            ELSE 'GasLog RoW' 
        END AS Platform,
        CASE 
            WHEN doh.Order_Number IS NULL THEN '1970-01-01'
            ELSE doh.Order_Date
        END AS Final_Order_Date,
        CASE 
            WHEN sn.install_date IS NULL THEN uac.firstCommunication 
            ELSE CAST(sn.install_date AS STRING) 
        END AS Device_Activate_Date_Calc,
        sn.shipment_date AS Invoice_Date,
        doh.Shipping_Date,
        ub.Bill_End,
        DATEDIFF(TRY_CAST(ub.Bill_End AS DATE), TRY_CAST(doh.Shipping_Date AS DATE)) AS Ship_To_Bill,
        DATEDIFF(
            CASE 
                WHEN sn.install_date IS NULL THEN TRY_CAST(uac.firstCommunication AS DATE) 
                ELSE TRY_CAST(sn.install_date AS DATE)
            END, 
            TRY_CAST(doh.Shipping_Date AS DATE)
        ) AS Ship_To_Active,
        DATEDIFF(TRY_CAST(ub.Bill_End AS DATE), TRY_CAST(sn.install_date AS DATE)) AS Active_To_Bill,
        doh.Set_Number,
        -- Curated first bill dates
        ub.First_NonZero_Bill_Date,
        ub.First_Bill_Date,
        -- Demand group data
        COALESCE(ub.Demand_Group, idg.Demand_Group, 'N/A') AS Demand_Group,
        COALESCE(ub.Forecast_Model, idg.Fcst_Model, 'N/A') AS Forecast_Model,
        COALESCE(ub.Customer_Segment, idg.Customer_Segment, 'N/A') AS Customer_Segment,
        COALESCE(ub.Customer_Sub_Segment, idg.Customer_Sub_Segment, 'N/A') AS Customer_Sub_Segment,
        -- Master customer data
        COALESCE(mcl.Report_Company_Name, COALESCE(ub.Company_Name, UPPER(gs.name))) AS Report_Company_Name,
        COALESCE(mcl.Report_Group_Name, 'N/A') AS Report_Group_Name,
        mcl.Current_Sales_Rep AS Current_Sales_Rep
    FROM (
        SELECT 
            *,
            ROW_NUMBER() OVER (
                PARTITION BY Serial_Number, Order_Number, Set_Number
                ORDER BY TRY_CAST(Shipping_Date AS DATE) DESC
            ) AS rn
        FROM device_order_history
    ) doh
    LEFT JOIN (
        SELECT 
            Serial_Number,
            Bill_End,
            Company_Name,
            First_Bill_Date,
            First_NonZero_Bill_Date,
            Demand_Group,
            Forecast_Model,
            Customer_Segment,
            Customer_Sub_Segment,
            Report_Company_Name,
            Report_Group_Name,
            Current_Sales_Rep,
            ROW_NUMBER() OVER (
              PARTITION BY Serial_Number
              ORDER BY TRY_CAST(Bill_End AS DATE) ASC
            ) AS bill_rn
        FROM prod.curated_finance.gaslog_bills_unpivoted
    ) ub ON doh.Serial_Number = ub.Serial_Number
        AND doh.rn = 1
        AND (
            (TRY_CAST(ub.Bill_End AS DATE) > TRY_CAST(doh.Order_Date AS DATE)
            )
            OR TRY_CAST(doh.Order_Date AS DATE) IS NULL
        )
        AND ub.bill_rn = 1
    LEFT JOIN prod.raw_gaslog.producttracker_dbo_device sn ON sn.serial_no = doh.Serial_Number
    LEFT JOIN prod.raw_gaslog.devicelog_dbo_device_subscriber ds ON ds.equip_id = sn.equip_id
    LEFT JOIN prod.raw_gaslog.devicelog_dbo_global_subscriber gs ON gs.global_subscriber_id = ds.global_subscriber_id
    LEFT JOIN unify_active_devices uac ON doh.Serial_Number = uac.serialnumber
    LEFT JOIN prod.raw_excel.item_demand_groups idg 
        ON doh.Set_Number = idg.Item_ID 
        AND idg.Site = 'ANE'
    LEFT JOIN prod.raw_excel.master_customer_list mcl 
        ON UPPER(COALESCE(ub.Company_Name, UPPER(gs.name))) = mcl.Company_Name
),

-- STEP 7: MSA PLAN AND DEVICE DATES
-- Add MSA plan data and calculate device dates
msa_plan_and_dates AS (
    SELECT 
        cde.Serial_Number,
        cde.Part_Number,
        cde.Company_Name,
         cde.Sales_Rep,
        cde.Ship_To_Country,
        cde.Ship_To_State,
        cde.Ship_To_Zip,
        cde.Platform,
        cde.Final_Order_Date,
        cde.Order_Number,
        cde.Demand_Group,
        cde.Forecast_Model,
        cde.Customer_Segment,
        cde.Customer_Sub_Segment,
        cde.Report_Company_Name,
        cde.Report_Group_Name,
        cde.Current_Sales_Rep,
        CASE 
            WHEN wc.activation_fee IS NOT NULL THEN 'HaaS'
            ELSE 'SaaS' 
        END AS Haas_Upfront,
        CAST(COALESCE(cde.Invoice_Date, cde.Shipping_Date) AS STRING) AS Device_Ship_Date,
        COALESCE(cde.Device_Activate_Date_Calc, CAST(cde.Shipping_Date AS STRING)) AS Device_Activate_Date,
        CAST(COALESCE(cde.First_NonZero_Bill_Date, cde.First_Bill_Date) AS STRING) AS Device_First_Bill_Date,
        CASE 
            WHEN wc.activation_fee IS NOT NULL THEN 'haas'
            ELSE 'saas'
        END AS Reporting_HaaS_SaaS,
        cde.Ship_To_Bill,
        cde.Ship_To_Active,
        cde.Active_To_Bill
    FROM (
        SELECT 
            dbe.*,
            ROW_NUMBER() OVER (
                PARTITION BY dbe.Serial_Number
                ORDER BY TRY_CAST(dbe.Final_Order_Date AS DATE) DESC
            ) AS rn
        FROM device_billing_enriched dbe
    ) cde
    LEFT JOIN (
        SELECT DISTINCT
            macola,
            set_number,
            activation_fee
        FROM prod.raw_gaslog.mediation_ship_wesroc_contract
        WHERE TRY_CAST(macola AS INT) IS NOT NULL
    ) wc ON cde.Order_Number = wc.macola AND cde.Set_Number = wc.set_number
    WHERE cde.rn = 1
)

SELECT DISTINCT
    Platform,
    Serial_Number AS DeviceID,
    Company_Name,
    '' AS device_create_date,
    Final_Order_Date AS order_date,
    Haas_Upfront,
    Part_Number,
    Demand_Group,
    Forecast_Model,
    Report_Company_Name,
    Report_Group_Name,
    Customer_Segment,
    Customer_Sub_Segment,
    Ship_To_Country AS Order_Ship_To_Country,
    Ship_To_State AS Order_Ship_To_State,
    Ship_To_Zip,
    Current_Sales_Rep,
    Sales_Rep AS Order_Sales_Rep,
    Reporting_HaaS_SaaS,
    Device_Ship_Date,
    Device_Activate_Date,
    Device_First_Bill_Date,
    0 AS exclude_from_analysis,
    Ship_To_Bill,
    Ship_To_Active,
    Active_To_Bill
FROM msa_plan_and_dates
WHERE Serial_Number IS NOT NULL

-- COMMAND ----------

CREATE OR REPLACE TEMP view epicor_ship_dates as 
  SELECT orderhed.OrderNum ,
    OrderHed.OrderDate,
    ShipHead.ShipDate AS ShipDate,
    sn.serialnumber as serialnumber
  FROM stag.raw_epicor.ShipHead AS ShipHead
    left join stag.raw_epicor.Customer AS Customer ON ShipHead.CustNum = Customer.CustNum
    left join stag.raw_epicor.ShipDtl AS ShipDtl ON ShipHead.PackNum = ShipDtl.PackNum
    left join stag.raw_epicor.OrderHed AS OrderHed ON ShipDtl.OrderNum = OrderHed.OrderNum
    left join stag.raw_epicor.serialno sn on sn.PackNum = shipdtl.PackNum
  WHERE ShipHead.Company = '205'
  AND ShipDtl.Company = '205'
  AND OrderHed.Company = '205'
 -- and orderhed.OrderNum = '89704'
 -- and sn.SerialNumber = 'E800213C'

-- COMMAND ----------

CREATE OR REPLACE TEMP view dolv3_devices as 

  select distinct  
 sn.SerialNumber
    , sn.OrderNum
    , sn.PartNum
    , null as Set_Number
    , 'DOLv3' as Platform
    , case when c.name is null then bills.company_name else c.name end as Company_Name
    , ship.orderdate as order_date
    , ifnull(bills.Demand_Group, dg.Demand_Group) as Demand_Group
    , ifnull(bills.Forecast_Model, dg.Fcst_Model) as Forecast_Model
    , bills.Report_Company_Name
    , bills.Report_Group_Name
    , bills.Reporting_HaaS_SaaS
    , ifnull(bills.customer_segment,dg.customer_segment) as customer_segment
    , ifnull(bills.customer_sub_segment ,dg.customer_sub_segment) as customer_sub_segment
    , order_ship_to_country       
    , bills.order_ship_to_state
    , bills.Ship_To_Zip  
    , current_sales_rep
    , order_sales_rep
    , ifnull(ship.shipdate,bills.invoice_date) as Shipping_Date
    , bills.First_Bill_Date
    , bills.First_NonZero_Bill_Date
    , bills.Flag_GL_Status
  from stag.raw_epicor.serialno sn 
    left join stag.raw_excel.item_demand_groups dg on dg.Item_ID = sn.PartNum and dg.Site = 'ANJ'
    left join stag.raw_epicor.customer c on c.CustNum  = sn.CustNum
    left join stag.curated_finance.dolv3_bills_pivoted bills on bills.Serial_Number = sn.SerialNumber
    left join epicor_ship_dates ship on ship.ordernum = sn.OrderNum and sn.SerialNumber = ship.serialnumber
  where sn.OrderNum <> 0

-- COMMAND ----------

CREATE OR REPLACE TEMP view dol_comms as 


   select  c.DeviceId
      , c.first_DataChannelCreatedDate
      , case when c.exclude_domain_dol = 1 or c.exclude_domain_epicor = 1 then 1 else 0 end as exclude_from_analysis
  from(
     select  d.DomainName as dol_domain_name
          , case when d.DomainName in ('DOL_OLDRTU_CLEANUP','DOLTEST','DOL_TEMPORARY_RTU','dolv3qa','TestAutomation','TestAutomation-AP','dolv3qa-uk','DOL_RMA','DemoHelium','TestDecember4APCI','DOL_TempRemovals','dol-scheduler-demo','TestDecember4Core','DataOnline','DOLV3QA_MIKE_Site_test','DOMAIN_TEMPLATE_CHEMICAL')  then 1 else 0 end as exclude_domain_dol

          , d.DomainName as epicor_domain_name
          , case when d.DomainName in ('DOL_OLDRTU_CLEANUP','DOLTEST','DOL_TEMPORARY_RTU','dolv3qa','TestAutomation','TestAutomation-AP','dolv3qa-uk','DOL_RMA','DemoHelium','TestDecember4APCI','DOL_TempRemovals','dol-scheduler-demo','TestDecember4Core','DataOnline','DOLV3QA_MIKE_Site_test','DOMAIN_TEMPLATE_CHEMICAL','Exception')  then 1 else 0 end as exclude_domain_epicor
          
          , rtu.DeviceId 
          , rtu.CreateDate as first_DataChannelCreatedDate
       from   stag.raw_epicor.csgrtu rtu 
            left join  stag.raw_epicor.csgdomain d on d.DomainID = rtu.DomainID and rtu.billingref1 = d.billingref1 and rtu.billingref2 = d.billingref2 and rtu.billingref3 = d.billingref3 and  rtu.billingref4 = d.billingref4
        left join  stag.raw_epicor.customer c on c.CustID = d.CustomerID
) c

-- COMMAND ----------

--changed on 23/10/2025 by ctozzi - added data type casting
CREATE OR REPLACE TEMP view dolv3_combined as
  select 'DOLv3' as platform
    , d.SerialNumber as deviceid 
    , d.Company_Name as company_name
    , '' as device_create_date
    , CAST(Order_Date AS STRING) as order_date
    , case when d.Flag_GL_Status = 'Capitalized' then 'HaaS' else 'SaaS' end as Haas_Upfront
    , d.PartNum as part_number
    , d.Demand_Group
    , d.Forecast_Model
    , d.Report_Company_Name
    , d.Report_Group_Name
    , d.customer_segment
    , d.customer_sub_segment 
    , d.order_ship_to_country 
    , d.order_ship_to_state
    , d.Ship_To_Zip
    , d.current_sales_rep
    , d.order_sales_rep
    , d.reporting_haas_saas
    , CAST(d.Shipping_Date AS STRING) as device_ship_date
    , case when c.first_DataChannelCreatedDate is null then uac.firstcommunication else CAST(c.first_DataChannelCreatedDate AS STRING) end  as device_activate_date  
   -- , d.max_date_activate as device_last_time_active
    , CAST(d.First_NonZero_Bill_Date AS STRING) as device_first_bill_date
  --  , b.max_bill_date as device_last_bill_date
    , c.exclude_from_analysis
    , date_diff( TRY_CAST(d.First_NonZero_Bill_Date AS DATE), TRY_CAST(d.Shipping_Date AS DATE))   as ship_to_bill
    -- , date_diff( c.first_DataChannelCreatedDate , d.Shipping_Date) as ship_to_active
    , date_diff( case when c.first_DataChannelCreatedDate is null then TRY_CAST(uac.firstcommunication AS DATE) else c.first_DataChannelCreatedDate end, TRY_CAST(d.Shipping_Date AS DATE)) as ship_to_active
    , date_diff(TRY_CAST(d.First_NonZero_Bill_Date AS DATE),c.first_DataChannelCreatedDate )   as active_to_bill
   -- , date_diff(b.max_bill_date,d.max_date_activate ) as days_to_churn
from dolv3_devices d
  left join dol_comms c on c.deviceid = d.SerialNumber
  left join unify_active_devices uac on d.SerialNumber = uac.serialnumber
--where d.serial_number = 'E100A92C'

-- COMMAND ----------

CREATE OR REPLACE TEMP view xfluid_devices as 
  select distinct serial_number as serial_number
    , `Order`
    , part_number
   -- , base_id
    , Set_Number
    , Platform
    , Company_Name
    , Order_Date
    , Demand_Group
    , Forecast_Model
    , bills.Report_Company_Name
    , bills.Report_Group_Name
    , customer_segment
    , customer_sub_segment 
    , order_ship_to_country 
    , bills.order_ship_to_state
    , bills.Ship_To_Zip
    , bills.Reporting_HaaS_SaaS
    , current_sales_rep
    , order_sales_rep
    , coalesce(invoice_date,Shipping_Date) as Shipping_Date
    , First_Bill_Date
    , First_NonZero_Bill_Date
    , Flag_GL_Status
  from stag.curated_finance.xfluid_bills_pivoted bills
  --where base_id = '990000472145'

-- COMMAND ----------

--changed on 23/10/2025 by ctozzi - updated table sources from 'dev' to 'stag'
CREATE OR REPLACE TEMP view xfluid_comms as
select
  case
    when len(d.serial_number) = 11 then substring(d.serial_number, 3, length(d.serial_number))
    when
      len(d.serial_number) = 10
    then
      concat('0', cast(substring(d.serial_number, 3, length(d.serial_number)) as string))
    else concat('00', cast(substring(d.serial_number, 3, length(d.serial_number)) as string))
  end as serial_number,
  cast(comms.created_at as date) as min_activation_date
from
  stag.raw_xfluid.devices d
    left join (
      select
        cst.device_id,
        max(cst.created_at) as created_at
      from
        stag.raw_xfluid.communicationstartdate cst
      group by
        all
    ) comms
      on comms.device_id = d.id

-- COMMAND ----------

--changed on 23/10/2025 by ctozzi - added data type casting
CREATE OR REPLACE TEMP view xfluid_combined as
  select case when Company_Name like '%GASLOG%' then 'Internal' else  'xFluid' end as platform
    , d.serial_number as deviceid 
    , d.Company_Name as company_name
    , '' as device_create_date
    , CAST(Order_Date AS STRING) as order_date
    , case when d.Flag_GL_Status = 'Capitalized' then 'HaaS' else 'SaaS' end as Haas_Upfront
    , d.part_number
    , Demand_Group
    , Forecast_Model
    , Report_Company_Name
    , Report_Group_Name
    , customer_segment
    , customer_sub_segment
    , order_ship_to_country  
    , order_ship_to_state
    , Ship_To_Zip
    , current_sales_rep
    , order_sales_rep
    , reporting_haas_saas
    , CAST(d.Shipping_Date AS STRING) as device_ship_date
    , case when c.min_activation_date is null then uac.firstcommunication else CAST(c.min_activation_date AS STRING) end as device_activate_date
   -- , d.max_date_activate as device_last_time_active
    , CAST(d.First_NonZero_Bill_Date AS STRING) as device_first_bill_date
  --  , b.max_bill_date as device_last_bill_date
    , 0 as exclude_from_analysis
    , date_diff( TRY_CAST(d.First_NonZero_Bill_Date AS DATE), TRY_CAST(d.Shipping_Date AS DATE))   as ship_to_bill
    -- , date_diff( c.min_activation_date, d.Shipping_Date) as ship_to_active
    , date_diff( case when c.min_activation_date is null then TRY_CAST(uac.firstcommunication AS DATE) else c.min_activation_date end, TRY_CAST(d.Shipping_Date AS DATE)) as ship_to_active
    , date_diff(TRY_CAST(d.First_NonZero_Bill_Date AS DATE),c.min_activation_date)   as active_to_bill
   -- , date_diff(b.max_bill_date,d.max_date_activate ) as days_to_churn
from xfluid_devices d
  left join xfluid_comms c on c.serial_number = d.serial_number
   left join unify_active_devices uac on d.serial_number = uac.serialnumber
--where d.serial_number = '000463290'

-- COMMAND ----------

CREATE OR REPLACE TEMP view prognos_shipscans as 

   SELECT distinct tracking.Entidade as company_id
    , tracking.nome  as company_name
    , tracking.Artigo as part_num 
    , cast(tracking.numserie as string) as serial_number
    , cast(tracking.data as date) as Shipping_Date
  FROM stag.raw_primavera_v10.tracking_num_serie_por_docs tracking
     left join  stag.raw_primavera_v10.cabecdoc d on   d.tipodoc  = tracking.TipoDoc and d.Serie = tracking.Serie and d.NumDoc = tracking.NumDoc
  where  tracking.TipoDoc in ('TRG','GT','GTH')
      and tracking.data >= '2021-01-01'
      and d.IdCabecEstorno is null
     -- and d.Referencia is not null

-- COMMAND ----------

CREATE OR REPLACE TEMP VIEW  prognos_comms as 
select Reference as serial_number 
  , FirstCommunicationTimestamp
  , IsHaas
from stag.raw_prognos.devices 

-- COMMAND ----------

--changed on 23/10/2025 by ctozzi - added data type casting
CREATE OR REPLACE TEMP VIEW prognos_combined_pre as 


select  a.company_id
  ,  a.serial_number as deviceid
  , a.company_name
  , '' as device_create_date
  , '' as order_date
  , case when p.IsHaas is true then 'HaaS' else 'SaaS' end as Haas_Upfront
  , a.part_num as part_number
  , 'N/A' as Demand_Group
  , 'N/A' as Forecast_Model
  , c.Report_Company_Name as Report_Company_Name
  , c.report_group_name as Report_Group_Name
  , 'LPG F&L' as customer_segment
  , 'LPG' as customer_sub_segment
  , 'N/A' as order_ship_to_country 
  , 'N/A' as order_ship_to_state
  , 'N/A' as Ship_To_Zip
  , 'N/A' as Reporting_HaaS_SaaS
  , c.current_sales_rep as current_sales_rep
  , 'N/A' as order_sales_rep
  , CAST(a.Shipping_Date AS STRING) as device_ship_date
  , case   when p.FirstCommunicationTimestamp < a.shipping_date then null  
    when p.FirstCommunicationTimestamp is null then uac.firstcommunication  else CAST(p.FirstCommunicationTimestamp AS STRING) end   as device_activate_date
  , '' as device_first_bill_date
   , 0 as exclude_from_analysis
  , null   as ship_to_bill
  , date_diff( case when p.FirstCommunicationTimestamp < a.shipping_date then null when p.FirstCommunicationTimestamp is null then TRY_CAST(uac.firstcommunication AS DATE) else p.FirstCommunicationTimestamp end, TRY_CAST(a.Shipping_Date AS DATE)) as ship_to_active
  , null  as active_to_bill
from prognos_shipscans a
  left join prognos_comms p on p.serial_number = a.serial_number
  left join stag.raw_excel.master_customer_list c on lower(c.company_name) = lower(a.company_name)
   left join unify_active_devices uac on a.serial_number = uac.serialnumber
 -- left join prognos_platform plat on plat.company_id = a.company_id

-- COMMAND ----------

CREATE OR REPLACE TEMP VIEW prognos_platform as 
select company_id
  , case when counts = 0 then 'Internal'
  
    when company_id in (
  '1014','1095','2290','2292','2293','2294','2295','2296','2297','2298','2299','2300','2301','2303','2304','2306','2307','2310','2311','2314','2317','2318','2319','2320','2321','2322','2323','2324','2327','2328','2329','2331','2333','2337','2338','2339','2341','2345','2347','2352','2354','2355','2357','2362','2364','2385','2387','2390','2399','2417','2421','2422','2463','3147','3149','3152','3167') then 'GDC - LPG'
  when company_id in ('0','529','2220') then 'Internal' else 'Prognos' end as platform
from (
  select company_id
  , count(distinct case when device_activate_date  is null then null else deviceid end ) as counts
from prognos_combined_pre
group by 1
) a 

-- COMMAND ----------

CREATE OR REPLACE TEMP VIEW prognos_combined as 

select pp.platform
  , pc.deviceid
  , pc.company_name
  , pc.device_create_date
  , pc.order_date
  , pc.Haas_Upfront
  , pc.part_number
  , demand_group
  , forecast_model
  , Report_Company_Name
  , Report_Group_Name
  , customer_segment
  , customer_sub_segment
  , order_ship_to_country 
  , order_ship_to_state
  , Ship_To_Zip
  , current_sales_rep
  , order_sales_rep
  , 'n/a' as reporting_haas_saas
  , pc.device_ship_date
  , pc.device_activate_date
  , pc.device_first_bill_date
  , pc.exclude_from_analysis
  , pc.ship_to_bill
  , pc.ship_to_active
  , pc.active_to_bill
from prognos_combined_pre pc 
left join prognos_platform  pp on pp.company_id = pc.company_id

-- COMMAND ----------

CREATE OR REPLACE TEMP VIEW all_platforms as 
  select distinct * from wesroc_combined 
  union all
  select distinct * from gaslog_combined 
  union all
  select distinct * from dolv3_combined 
  union all
  select distinct * from xfluid_combined 
  union all
  select distinct * from prognos_combined

-- COMMAND ----------

-- Added on 23/10/2025 by ctozzi - Epic:BI-219 to handle will_not_activate logic
CREATE OR REPLACE TEMP VIEW platforms_with_flags as 
  select 
    a.*
    , case 
        when wnap.part_number is not null and  (a.device_activate_date IS NULL OR a.device_activate_date = 'None') then 1
        when wnas.serial_number is not null and  (a.device_activate_date IS NULL OR a.device_activate_date = 'None') then 1
        else 0 
      end as will_not_activate
  from all_platforms a
  left join will_not_activate_rules wnap 
    on wnap.rule_type = 'PART_NUMBER' 
    and wnap.part_number = a.part_number
  left join will_not_activate_rules wnas
    on wnas.rule_type = 'SERIAL_CUSTOMER'
    and wnas.serial_number = a.deviceid
    and wnas.company_name = a.company_name


-- COMMAND ----------

--changed on 23/10/2025 by ctozzi - added type casting and will_not_activate logic
 CREATE OR REPLACE TABLE finance.dev.ship_to_activate AS

select * 
  , cast(dateadd(year,batery_life,TRY_CAST(device_ship_date as date)) as date) as device_batery_date_end
  , year(dateadd(year,batery_life,TRY_CAST(device_ship_date as date))) as device_batery_year_date_end
from (
  select *
    , case 
          when platform in ('GDC - LPG','Prognos') then '10. Data Not Available'
          when will_not_activate = 1 then '11. will not activate'
          when device_first_bill_date is null then '08. not billed'
          when  a.ship_to_bill between 0 and 15 then '01. 00-15'
          when a.ship_to_bill between 16 and 30 then '02. 16-30'       
          when a.ship_to_bill between 31 and 45 then '03. 31-45'       
          when a.ship_to_bill between 46 and 60 then '04. 46-60'       
          when a.ship_to_bill between 61 and 120 then '05. 61-120'       
          when a.ship_to_bill between 121 and 180 then '06. 121-180'   
          when a.ship_to_bill between 181 and 100000 then '07. 180+'    else '09. bill_before_shipping' end ship_to_bill_cohorts
    , case 
          when will_not_activate = 1 then '10. will not activate'
          when device_activate_date is null then '08. not activated'
            when a.ship_to_active between 0 and 15 then '01. 00-15'
          when a.ship_to_active between 16 and 30 then '02. 16-30'       
          when a.ship_to_active between 31 and 45 then '03. 31-45'       
          when a.ship_to_active between 46 and 60 then '04. 46-60'       
          when a.ship_to_active between 61 and 120 then '05. 61-120'       
          when a.ship_to_active between 121 and 180 then '06. 121-180'   
          when a.ship_to_active between 181 and 100000 then '07. 180+'    else '09. active before shipping' end ship_to_active_cohorts
    , case 
          when platform in ('GDC - LPG','Prognos') then '10. Data Not Available'
          when will_not_activate = 1 then '11. will not activate'
          when device_activate_date is null then '08. not activated'
          when device_first_bill_date is null then '09. not billed'
          when a.active_to_bill between 0 and 15 then '01. 00-15'
          when a.active_to_bill between 16 and 30 then '02. 16-30'       
          when a.active_to_bill between 31 and 45 then '03. 31-45'       
          when a.active_to_bill between 46 and 60 then '04. 46-60'       
          when a.active_to_bill between 61 and 120 then '05. 61-120'       
          when a.active_to_bill between 121 and 180 then '06. 121-180'   
          when a.active_to_bill between 181 and 100000 then '07. 180+'    else '10. active before shipping' end active_to_bill_cohorts
  
    , case when device_create_date is null or device_create_date = ''  then 1 else 0 end as is_null_device_create_date
    , case when device_ship_date is null or device_ship_date = ''then 1 else 0 end as device_ship_date_is_null
    , case when device_activate_date is null or device_activate_date = ''then 1 else 0 end as device_activate_date_is_null
    --, case when device_last_time_active is null or device_last_time_active = ''then 1 else 0 end as is_null_device_last_time_active
    , case when device_first_bill_date is null or device_first_bill_date = '' then 1 else 0 end as device_first_bill_date_is_null
  -- , case when device_last_bill_date is null or device_last_bill_date = ''then 1 else 0 end as is_null_last_bill_date
  -- , case when days_to_churn is null or days_to_churn = '' then 1 else 0 end as is_null_days_to_churn
  , case when len(month(TRY_CAST(order_date as date)))=1 then concat(year(TRY_CAST(order_date as date)),"-0",month(TRY_CAST(order_date as date)) ) else concat(year(TRY_CAST(order_date as date)),"-",month(TRY_CAST(order_date as date)) ) end as order_date_year_month
  , case when len(month(TRY_CAST(device_ship_date as date)))=1 then concat(year(TRY_CAST(device_ship_date as date)),"-0",month(TRY_CAST(device_ship_date as date)) ) else concat(year(TRY_CAST(device_ship_date as date)),"-",month(TRY_CAST(device_ship_date as date)) ) end as shipping_date_year_month
  , case when len(month(TRY_CAST(device_first_bill_date as date)))=1 then concat(year(TRY_CAST(device_first_bill_date as date)),"-0",month(TRY_CAST(device_first_bill_date as date)) ) else concat(year(TRY_CAST(device_first_bill_date as date)),"-",month(TRY_CAST(device_first_bill_date as date)) ) end as device_first_bill_date_year_month
    , case when len(month(TRY_CAST(device_activate_date as date)))=1 then concat(year(TRY_CAST(device_activate_date as date)),"-0",month(TRY_CAST(device_activate_date as date)) ) else concat(year(TRY_CAST(device_activate_date as date)),"-",month(TRY_CAST(device_activate_date as date)) ) end as device_activate_date_year_month
    , case when a.order_ship_to_country in ( 'UNITED STATES','CANADA','MEXICO') then 'N/A' else 'ROW' end as order_ship_to_region
    , concat(case when order_date is null or order_date = '' then device_ship_date else order_date end,deviceid) as count_devices
    ,case when demand_group = 'DPS 9' then 2.5
        when demand_group = 'DPW451' then 2.5
        when demand_group = 'R-DPS 9' then 2.5
        when demand_group = 'R-DPW451' then 2.5
        when demand_group = 'BCX100/120' then 3
        when demand_group = 'DPW105/125' then 3
        when demand_group = 'DPW124' then 3
        when demand_group = 'DPW200/220' then 3
        when demand_group = 'R-DPW105/125' then 3
        when demand_group = 'R-DPW124' then 3
        when demand_group = 'R-DPW200/220' then 3
        when demand_group = 'STM' then 3
        when demand_group = 'DP4 FM' then 4
        when demand_group = 'R-DP4 FM' then 4
        when demand_group = 'RTM' then 4
        when demand_group = 'RTM-BC' then 4
        when demand_group = 'DPW 9' then 5
        when demand_group = 'FTM-GPS' then 5
        when demand_group = 'R-DPW 9' then 5
        when demand_group = 'UTM-GPS-RLS' then 5
        when demand_group = 'UTM-RLS' then 5
        when demand_group = 'DPW 5' then 6
        when demand_group = 'FTM' then 6
        when demand_group = 'R-DPW 5' then 6
        when demand_group = 'CTM' then 8
        when demand_group = '471-OTHER' then 10.5
        when demand_group = 'UTM' then 15
        when demand_group = 'UTM-GPS' then 15
        when demand_group = 'UTM-HDP' then 15
        when demand_group = 'UTM-R3D-645' then 15
        when demand_group = 'UTM-GPS-HDP' then 16
        when demand_group = 'UTM-GPS-R3D-645' then 16 else NULL end as batery_life

  from platforms_with_flags a
  where device_ship_date between '2021-01-01' and '2025-12-31'
    and platform <> 'Internal'
) batery     