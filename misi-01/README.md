# Case Study 01 — Multi-Rig Well Operations & NPT Analytics Pipeline

> **Role Simulated:** Remote Operations & Data Analyst  
> **Domain:** Upstream Oil & Gas Well Operations (100% Entity-Neutral Synthetic Dataset)  
> **Primary Stack:** Microsoft Excel (Power Query M/ETL, `XLOOKUP`, `IF`, `SUMIFS`/`COUNTIFS`, PivotTables, PivotCharts, Slicers, Data Validation, Conditional Formatting)  
> **Workbook Deliverable:** [`misi01_well_ops_npt.xlsx`](./misi01_well_ops_npt.xlsx)

---

## 1. Business Problem

Across multi-rig well operations, field crews submit weekly operational logs as separate raw CSV files. Without a centralized analytics pipeline, operations leadership faces three recurring bottlenecks:

- **Delayed Visibility:** Weekly CSV consolidation done manually delays Non-Productive Time (NPT) cost tracking and hides recurring equipment issues.
- **Dirty & Inconsistent Field Logs:** Logs contain exact duplicate entries, mixed date formats (`DD/MM/YYYY` vs. `YYYY-MM-DD`), inconsistent `en-US` decimal formatting on regional Windows locales, and unstandardized root-cause labels/casing.
- **No Accountability Loop:** Even when downtime is logged, there is no unified tracking linking root causes and rig hourly rates to prioritized corrective actions, owners, and due dates.

---

## 2. Tools & Data Scope

- **Reporting Window:** 8 weekly cycles (July–August 2026: `w1`–`w4` per month)
- **Fleet Coverage:** 5 rigs (`JACKUP-ALFA-01`, `JACKUP-BRAVO-02`, `BARGE-CHARLIE-03`, `LAND-DELTA-04`, `LAND-ECHO-05`) across 19 wells (`WELL-A01`–`WELL-E03`)
- **Inputs:**
  - `8` weekly operational CSV files (`234` raw records -> `218` clean records after deduplication)
  - `master_rig_specs.xlsx` (`Rig_Rates` hourly rig rates in USD/hr and `Pressure_Test_Standards` minimum test pressure in PSI and target slurry density in PPG)
- **Tools Used:** Excel Power Query (Folder Ingestion, Locale & Date Parsing, Deduplication, Conditional Column Mapping), Excel Tables, `XLOOKUP`, `IF`, `SUM`, `SUMIFS`, `COUNTIF`, `COUNTIFS`, `COUNTA`, PivotTables, PivotCharts, Slicers, Data Validation, Conditional Formatting.

---

## 3. Key Actions

1. **Automated Power Query Folder Pipeline (`Clean_Well_Ops`):**
   - Built a one-click `Refresh All` folder ingestion query combining all weekly CSV logs (`234` raw rows).
   - Handled regional decimal conflicts (`en-US` locale parsing) and dual-format date strings (`/` vs. `-`) cleanly without formula hacks.
   - Removed `16` exact duplicate records (`234` -> `218` clean rows) and standardized rig names and `5` clean NPT root-cause categories.
2. **Dynamic Master Lookup & Business Logic:**
   - Enriched each log via `XLOOKUP` against `master_rig_specs.xlsx` for rig hourly rates (`$1,850`–`$5,200/hr`) and minimum pressure test standards.
   - Computed per-job financial impact (`npt_cost_usd = npt_hours * rig_rate_usd_hr`) and automated QA flagging (`pt_compliance_status` via `IF` logic comparing actual `test_pressure_psi` vs. standard).
3. **Executive KPI Dashboard & Pivot Analysis (`Executive_Dashboard` & `Analysis_Pivot`):**
   - Designed a clean, gridline-free `Executive_Dashboard` displaying 4 dynamic headline KPIs, Rig Summary Table, Category Breakdown Table, and interactive charts connected via a Rig Type Slicer.
   - Verified pipeline resilience through an end-to-end 2-week data append simulation (`Refresh All` automatically scaled the model from `174` to `218` rows with zero broken references).
4. **Actionable Operations Governance (`Weekly_Action_Tracker`):**
   - Built a structured `Weekly_Action_Tracker` table (`Issue ID`, `Rig / Well`, `Root Cause`, `Action Item`, `Owner`, `Due Date`, `Priority`, `Status`) with dynamic `COUNTA`/`COUNTIF` counters, dropdown Data Validation, and priority Conditional Formatting.

---

## 4. Key Insights & Business Recommendations

### Headline Metrics (Jul–Aug 2026 | 218 Clean Logs)
| Metric | Value | Notes |
| :--- | :--- | :--- |
| **Total NPT Hours** | **305.3 hrs** | Across 5 rigs over 8 weekly cycles |
| **Total NPT Cost Impact** | **$1,233,800** | Weighted by rig hourly operating rates |
| **Pressure Test Compliance** | **93.6%** | 204 Compliant / 14 Non-Compliant (6.4%) |

### Fleet & Root-Cause Breakdown
- **Top Rig Cost Driver — `JACKUP-BRAVO-02`:** Accounts for **50.8% of total NPT cost** (`$627,120` / `120.6` hrs across `57` jobs), driven largely by repeated `Equipment Failure` on `WELL-B01` and `WELL-B04` (`$431,600` / `83.0` hrs).
- **Top Root Cause — `Equipment Failure`:** Drives **54.1% of total fleet NPT cost** (`$667,105` / `155.4` hrs), followed by `Rig / Operational Wait` (`$212,460` / `56.7` hrs) and `Material Delay` (`$180,720` / `42.6` hrs).
- **Weekly Spike Pattern:** Peak downtime occurred in `2026_08_w2` (`64.1` hrs) and `2026_07_w2` (`50.7` hrs), correlating directly with `CU-02` hydraulic manifold valve and high-pressure triplex pump failures on `JACKUP-BRAVO-02`.

### Action Plan Implemented in `Weekly_Action_Tracker`
1. **`ACT-001` (Critical — Maintenance Lead):** Mechanical audit & preventive overhaul of `CU-02` hydraulic manifold and primary triplex pumps on `JACKUP-BRAVO-02` (`$431,600` exposure).
2. **`ACT-002` (High — Fleet Reliability Engineer):** Standardize pre-job pressure transducer calibration (`CU-01`) and bulk compressor inspections (`JACKUP-ALFA-01` & `LAND-ECHO-05`).
3. **`ACT-003` (High — QA/QC & Well Testing Lead):** Mandate pre-job hold-time & minimum pressure verification checklist across all 5 rigs to eliminate the `14` non-compliant tests (`6.4%` failure rate).
4. **`ACT-004` (Medium — Operations Coordinator):** Synchronize casing circulation and mud conditioning readiness 4 hours prior to cementing jobs (`$212,460` operational wait exposure).
5. **`ACT-005` (Medium — Supply Chain / Logistics Lead):** Align supply vessel schedules with 7-day job plans and maintain safety buffer stock for bulk cement and retarder additives (`$180,720` delay exposure).

---

## 5. Visual Proof & Interview Assets

### System Logic & Closed-Loop Control Flow

```mermaid
flowchart LR
    CSV["INPUT 1: 8 Weekly CSVs<br/>234 raw rows | mixed / &amp; - dates | en-US ."] --> MERGE(("⊕<br/>MERGE"))
    SPECS["INPUT 2: master_rig_specs.xlsx<br/>rig_rate_usd_hr | min_test_pressure_psi | target_slurry_ppg"] --> MERGE

    MERGE --> PQ["POWER QUERY ETL (Clean_Well_Ops)<br/>1. Folder.Files Combine (234 rows)<br/>2. en-US Locale &amp; Dual Date Parse<br/>3. Remove 16 Duplicates -> 218 Clean Rows<br/>4. Standardize 5 Rigs &amp; 5 Categories + Merge Specs"]

    PQ -->|218 Clean Rows| COST["COST GAIN (Col S)<br/>npt_hours * rig_rate_usd_hr<br/>$1,233,800 Total"]
    PQ -->|218 Clean Rows| QA{"QA COMPARATOR (Col T)<br/>IF test_pressure >= min_psi<br/>93.6% (204 OK / 14 Error)"}
    PQ -->|218 Clean Rows| DEV["DEVIATION (Col U)<br/>slurry_ppg - target_ppg"]

    COST --> DASH["MONITOR (Analysis_Pivot &amp; Executive_Dashboard)<br/>3 PivotCharts + Slicer | SORT(UNIQUE) + XLOOKUP + SUMIFS<br/>Outliers: BRAVO-02 (50.8%) &amp; Equip. Failure (54.1%)"]
    QA --> DASH
    DEV --> DASH

    DASH -->|Risk &amp; KPI Signals| ACT["ACTUATOR (Weekly_Action_Tracker &amp; BLUF)<br/>ACT-001..005 | COUNTA/COUNTIF + Dropdowns + CF<br/>BLUF Executive Email -> Operations Director"]

    ACT -.->|"Closed-Loop Feedback: Field Corrective Actions"| CSV
    ACT -.->|"One-Click Trigger: Data -> Refresh All (Tested 174 -> 218)"| PQ
```

- **Interactive Workbook:** [`misi01_well_ops_npt.xlsx`](./misi01_well_ops_npt.xlsx) (includes `Clean_Well_Ops`, `Analysis_Pivot`, `Executive_Dashboard`, and `Weekly_Action_Tracker`)

### Executive NPT & Compliance Dashboard
![Executive Dashboard](./images/executive_dashboard.png)

### Weekly Operations Action Tracker
![Weekly Action Tracker](./images/weekly_action_tracker.png)
