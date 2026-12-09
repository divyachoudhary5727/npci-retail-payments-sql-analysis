# Analysis of India's Retail Digital Payments Ecosystem Using NPCI Data

A SQL research project that measures how India's NPCI-operated retail payment systems have grown, which systems dominate, and how large a role UPI plays.

> **Research question:** *How have India's NPCI-run retail payment systems grown, and what role does UPI play?*

**Tech:** SQL (MySQL 8.0+, run in MySQL Workbench; window functions) · NPCI public statistics · PowerPoint

---

## Key findings

| # | Finding | Evidence |
|---|---------|----------|
| 1 | Quarterly volume grew **3.1×** (22,990 mn → 71,191 mn, +209.7%) while value grew **1.96×** (₹75,383 bn → ₹148,126 bn, +96.5%) | SQL 1 |
| 2 | Growth is **slowing but positive**. Year-on-year Q4 volume growth fell from 46.7% → 31.7% → 22.7%. Latest QoQ growth is 2.60%, the lowest in the series | SQL 2, 2A |
| 3 | UPI handles **86.75%** of all NPCI retail transactions over the period. No other system exceeds 3.5% | SQL 3 |
| 4 | Volume leadership is not value leadership. Cheque clearing (CTS) has 0.34% of volume but 16.34% of value. CTS + IMPS carry 31.67% of value on 3.34% of volume | SQL 4 |
| 5 | Average ticket size ranges from **₹170 (NETC)** to **₹1.13 lakh (CTS)**. UPI averages ₹1,423 | SQL 5 |
| 6 | UPI's share rose from 75.69% to **90.94%** of volume and from 40.32% to **57.18%** of value (Q1 FY23 → Q4 FY26) | SQL 6 |
| 7 | UPI grew from 0.09 mn transactions in Jul 2016 to **24,068 mn** in Sep 2026. Average ticket went from about ₹42 to ₹1,220 | SQL 7, 7A |
| 8 | Q4 FY23 vs Q4 FY26: 4 systems declined (IMPS, RuPay eCom, CTS, NFS), 4 grew (UPI, BBPS, NETC, NACH), 2 were flat (AEPS, RuPay POS) | SQL 8 |

These are observed changes. The data does not explain *why* a system's volume fell, so no causes are claimed.

---

## Data

| Dataset | Table | Granularity | Period | Units |
|---------|-------|-------------|--------|-------|
| NPCI Retail Payments Statistics (`npci_retail_payments_final.csv`) | `npci_statistics` | Quarterly, by payment system | FY2022-23 to FY2025-26 (16 quarters) | Volume in million, value in ₹ billion |
| NPCI UPI Product Statistics (`UPI-growth.csv`) | `upi_growth` | Monthly | Apr 2016 to Sep 2026 (126 rows) | Volume in million, value in ₹ crore |

**Source:** [NPCI](https://www.npci.org.in/) public statistics. The original files are kept untouched in `data/raw/`, and the cleaned CSVs used by the queries are in `data/cleaned/`.

**Scope:** NPCI-operated retail payment systems only. RTGS, NEFT, card networks and wallets are out of scope. Fraud, failures and profitability are not covered by this data.

### Cleaning and validation
- The raw NPCI Excel and UPI statistics files were reshaped into the two cleaned CSVs above (one row per system and period).
- `npci_statistics` is hierarchical, so every query filters `level = 'system' AND txn_class = 'Financial' AND period_type = 'Quarter'` to avoid double counting. This leaves 172 rows across 11 systems.
- The system-level rows add up to NPCI's own Financial total in all 16 quarters.
- UPI Q1 FY2022-23 volume was cross-checked between both sources (17,401 mn in each).
- USSD 1.0 has zero volume in all of its 12 quarters and is excluded from ratio-based results.
- The first 3 months of the UPI file (Apr to Jun 2016) are zero. UPI's start is taken as the first non-zero month (Jul 2016).
- The two datasets keep their own units and periods and are never mixed in one calculation.

---

## SQL techniques used

- `GROUP BY` with `SUM` for totals
- `LAG()` window function for quarter-on-quarter and year-on-year growth
- `SUM() OVER ()` for percentage shares
- `CASE WHEN` for UPI share and the Q4-vs-Q4 comparison
- Scalar subqueries with `ORDER BY ... LIMIT 1` for first and latest values
- Average ticket size: `value_bn * 1000 / volume_mn` (₹) and `value_cr * 10 / volume_mn` (₹)

---

## Queries

| Query | Question answered | Output file |
|-------|-------------------|-------------|
| 1 | How much has the ecosystem grown? | `SQL1_Ecosystem_Growth.csv` |
| 2 | Is growth slowing (quarter-on-quarter)? | `SQL2_Ecosystem_Growth_Rate.csv` |
| 2A | Is growth slowing (year-on-year, removes seasonality)? | `SQL2A_Ecosystem_YoY_Growth.csv` |
| 3 | Which payment system drives the ecosystem? | `SQL3_Payment_System_Volume_Share.csv` |
| 4 | Does volume leadership mean value leadership? | `SQL4_Volume_vs_Value_Share.csv` |
| 5 | What is the typical transaction size on each rail? | `SQL5_Avg_Transaction_Value_by_System.csv` |
| 6 | How dominant has UPI become? | `SQL6_UPI_Share_Trend.csv` |
| 7 | How has UPI evolved since 2016? | `SQL7_UPI_Growth_2016_2026.csv` |
| 7A | UPI average ticket, first vs latest month | `SQL7A_UPI_Avg_Ticket_Change.csv` |
| 8 | Which systems are shrinking (Q4 vs Q4, ±5% = flat)? | `SQL8_Payment_System_Volume_Change.csv` |

---

## Repository structure

```
.
├── README.md
├── sql/
│   └── Final_Queries_NPCI.sql
├── data/
│   ├── raw/
│   │   ├── npci_retail_payments.xlsx
│   │   └── UPI-Statistics-2016-2026.pdf
│   └── cleaned/
│       ├── npci_retail_payments_final.csv
│       └── UPI-growth.csv
├── outputs/
│   └── SQL1_...SQL8_*.csv        (query results)
└── presentation/
    └── NPCI_RESEARCH_PROJECT_DIVYA_FINAL.pptx
```

## How to reproduce

1. Create a database in MySQL 8.0+ (for example in MySQL Workbench). Window functions such as `LAG()` need version 8.0 or later.
2. Import `data/cleaned/npci_retail_payments_final.csv` as table `npci_statistics` and `data/cleaned/UPI-growth.csv` as table `upi_growth` (Workbench: right-click the schema, then *Table Data Import Wizard*).
3. Run `sql/Final_Queries_NPCI.sql`. Each query is numbered and commented.
4. Compare your results with the files in `outputs/`.

---

## Limitations

- Query 8 compares only two points in time (Q4 FY23 and Q4 FY26). A fall in volume does not mean a system is failing.
- UPI's starting average ticket (about ₹42) is built from very small first-month figures and is a rounded estimate.
- Average ticket values are weighted averages over the full period, not point-in-time figures.
- The quarterly file covers 16 quarters, while the UPI file covers about 10 years. Conclusions about the longer UPI history rely on the monthly file only.

## Possible extensions

- Add financial vs non-financial transaction analysis
- Add rolling averages and month-over-month seasonality for UPI
- Build a dashboard (Power BI or Streamlit) on top of the same tables

---

**Author:**
Divya Choudhary
[LinkedIn](https://www.linkedin.com/in/divya-choudhary-bb411434a/)· [GitHub](https://github.com/divyachoudhary5727)
