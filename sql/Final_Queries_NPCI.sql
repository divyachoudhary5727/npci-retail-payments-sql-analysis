/* FINAL QUERIES - ANALYSIS OF INDIA'S RETAIL DIGITAL PAYMENTS ECOSYSTEM USING NPCI DATA
   Scope: NPCI-operated retail payment systems only (excludes RTGS, NEFT, card networks and wallets).
   Tables: npci_statistics (quarterly, FY2022-23 to FY2025-26) and upi_growth (monthly, Apr 2016 to Sep 2026).
   Filter used on npci_statistics to avoid double counting the hierarchy:
   level = 'system' AND txn_class = 'Financial' AND period_type = 'Quarter' */
   
create database ncpi_research;

use ncpi_research;

describe upi_growth;

describe npci_statistics;

alter table upi_growth
add column date_new date;

update upi_growth
set date_new=str_to_date(date,'%d-%m-%Y');

-- 1. HOW MUCH HAS INDIA'S DIGITAL PAYMENT ECOSYSTEM GROWN --

select fiscal_year, quarter,
       sum(volume_mn) as Total_volume_mn,
       sum(value_bn)  as Total_value_bn
from npci_statistics
where level = 'system'
  and txn_class = 'Financial'
  and period_type = 'Quarter'
group by fiscal_year, quarter
order by fiscal_year, quarter;

-- 2. IS GROWTH SLOWING (QUARTER-ON-QUARTER) --

select fiscal_year, quarter,
       sum(volume_mn) as Total_volume_mn,
       round(
       (sum(volume_mn) - lag(sum(volume_mn)) over (order by fiscal_year, quarter))
       / lag(sum(volume_mn)) over (order by fiscal_year, quarter) * 100, 2) as volume_growth_pct
from npci_statistics
where level = 'system'
  and txn_class = 'Financial'
  and period_type = 'Quarter'
group by fiscal_year, quarter
order by fiscal_year, quarter;

-- 2A. IS GROWTH SLOWING (YEAR-ON-YEAR, REMOVES SEASONALITY) --

select fiscal_year, quarter,
       sum(volume_mn) as Total_volume_mn,
       round(
       (sum(volume_mn) - lag(sum(volume_mn), 4) over (order by fiscal_year, quarter))
       / lag(sum(volume_mn), 4) over (order by fiscal_year, quarter) * 100, 2) as volume_yoy_pct
from npci_statistics
where level = 'system'
  and txn_class = 'Financial'
  and period_type = 'Quarter'
group by fiscal_year, quarter
order by fiscal_year, quarter;

-- 3. WHICH PAYMENT SYSTEM ACTUALLY DRIVES THE ECOSYSTEM --

select system_name,
       sum(volume_mn) as Total_volume_mn,
       round(
       sum(volume_mn) / sum(sum(volume_mn)) over () * 100, 2) as volume_share_pct
from npci_statistics
where level = 'system'
  and txn_class = 'Financial'
  and period_type = 'Quarter'
group by system_name
order by Total_volume_mn desc;

-- 4. DOES VOLUME LEADERSHIP MEAN VALUE LEADERSHIP --

select system_name,
       round(sum(volume_mn), 2) as Total_volume_mn,
       round(sum(value_bn), 2)  as Total_value_bn,
       round(
       sum(volume_mn) / sum(sum(volume_mn)) over () * 100, 2) as volume_share_pct,
       round(
       sum(value_bn) / sum(sum(value_bn)) over () * 100, 2) as value_share_pct
from npci_statistics
where level = 'system'
  and txn_class = 'Financial'
  and period_type = 'Quarter'
group by system_name
order by Total_value_bn desc;

-- 5. WHAT IS THE TYPICAL TRANSACTION SIZE ON EACH PAYMENT RAIL --

select system_name,
       round(sum(volume_mn), 2) as Total_volume_mn,
       round(sum(value_bn), 2)  as Total_value_bn,
       round(sum(value_bn) * 1000 / sum(volume_mn), 2) as Avg_transaction_value_rs
from npci_statistics
where level = 'system'
  and txn_class = 'Financial'
  and period_type = 'Quarter'
group by system_name
order by Avg_transaction_value_rs desc;

-- 6. HOW DOMINANT HAS UPI BECOME OVER THE ECOSYSTEM --

select fiscal_year, quarter,
       round(
       sum(case
           when system_name like 'UPI%' then volume_mn else 0
           end) / sum(volume_mn) * 100, 2) as upi_volume_share_pct,
       round(
       sum(case
           when system_name like 'UPI%' then value_bn else 0
           end) / sum(value_bn) * 100, 2) as upi_value_share_pct
from npci_statistics
where level = 'system'
  and txn_class = 'Financial'
  and period_type = 'Quarter'
group by fiscal_year, quarter
order by fiscal_year, quarter;

-- 7. HOW UPI HAS EVOLVED SINCE 2016 --

select
   (select volume_mn
    from upi_growth
    where volume_mn > 0
    order by date
    limit 1) as Starting_Volume_mn,
   (select volume_mn
    from upi_growth
    where volume_mn > 0
    order by date desc
    limit 1) as Latest_Volume_mn,
   (select value_cr
    from upi_growth
    where value_cr > 0
    order by date
    limit 1) as Starting_Value_cr,
   (select value_cr
    from upi_growth
    where value_cr > 0
    order by date desc
    limit 1) as Latest_Value_cr;

-- 7A. UPI AVERAGE TRANSACTION VALUE, FIRST VS LATEST MONTH --

select
    (select month
     from upi_growth
     where volume_mn > 0
     order by date
     limit 1) as Starting_Month,
    round(
        (select (value_cr * 10) / volume_mn
         from upi_growth
         where volume_mn > 0
         order by date
         limit 1),
        2
    ) as Starting_Avg_Transaction_Value_Rs,
    (select month
     from upi_growth
     where volume_mn > 0
     order by date desc
     limit 1) as Latest_Month,
    round(
        (select (value_cr * 10) / volume_mn
         from upi_growth
         where volume_mn > 0
         order by date desc
         limit 1),
        2
    ) as Latest_Avg_Transaction_Value_Rs;

-- 8. WHICH PAYMENT SYSTEMS ARE SHRINKING (Q4 FY2022-23 vs Q4 FY2025-26, SAME QUARTER TO AVOID SEASONALITY) --
-- trend label: within +/-5% is treated as flat

select
    system_name,
    round(sum(case
        when fiscal_year = 'FY2022-23' and quarter = 'Q4'
        then volume_mn else 0 end), 2) as starting_volume_mn,

    round(sum(case
        when fiscal_year = 'FY2025-26' and quarter = 'Q4'
        then volume_mn else 0 end), 2) as latest_volume_mn,

    round(
        (
            sum(case
                when fiscal_year = 'FY2025-26' and quarter = 'Q4'
                then volume_mn else 0 end)
            -
            sum(case
                when fiscal_year = 'FY2022-23' and quarter = 'Q4'
                then volume_mn else 0 end)
        )
        /
        sum(case
            when fiscal_year = 'FY2022-23' and quarter = 'Q4'
            then volume_mn else 0 end)
        * 100,
        2
    ) as volume_change_pct,

    case
        when (
            sum(case when fiscal_year = 'FY2025-26' and quarter = 'Q4' then volume_mn else 0 end)
            / sum(case when fiscal_year = 'FY2022-23' and quarter = 'Q4' then volume_mn else 0 end) - 1
        ) * 100 < -5 then 'Declined'
        when (
            sum(case when fiscal_year = 'FY2025-26' and quarter = 'Q4' then volume_mn else 0 end)
            / sum(case when fiscal_year = 'FY2022-23' and quarter = 'Q4' then volume_mn else 0 end) - 1
        ) * 100 > 5 then 'Grew'
        else 'Flat'
    end as trend

from npci_statistics
where level = 'system'
  and txn_class = 'Financial'
  and period_type = 'Quarter'
group by system_name
having starting_volume_mn > 0
order by volume_change_pct;
