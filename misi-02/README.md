# Case Study 02 — APAC Solar & BESS Fleet Anomaly & Vendor SLA Audit (PostgreSQL)

> **Role Simulated:** Junior Remote Operations & Energy Analyst  
> **Domain:** Renewable Energy — Utility-Scale Solar PV & Battery Energy Storage Systems (BESS) *(100% Entity-Neutral Synthetic Dataset)*  
> **Primary Stack:** PostgreSQL 17, pgAdmin 4, Relational SQL (`SELECT`, `WHERE`, `GROUP BY`, `HAVING`, `CASE WHEN`, Multi-Table `INNER`/`LEFT JOIN`, `CTE (WITH)`, `LAG`, `ROW_NUMBER`, AI SQL Query Auditing)  
> **SQL Deliverables:** [`01_anomaly_triage.sql`](./sql/01_anomaly_triage.sql) | [`02_kpi_sla_scorecard.sql`](./sql/02_kpi_sla_scorecard.sql) | [`03_advanced_cte_and_ai_audit.sql`](./sql/03_advanced_cte_and_ai_audit.sql)

---

## 1. Business Problem

Q3 2026 regional renewable generation revenue underperformed forecast across a 6-site APAC Solar & BESS portfolio, yet two third-party O&M contractors (**HelioGrid O&M** and **VoltCore Services**) continued submitting clean monthly slides claiming "98%+ availability." Operations leadership lacked verifiable, raw database evidence ahead of a Q3 O&M vendor contract review to answer three questions:

- **Hidden Outages & Safety Risks:** Are inverters experiencing silent zero-output periods masked by SCADA status tags, and are BESS racks breaching thermal/SOC warranty limits?
- **True Fleet & Vendor Accountability:** How do site-level Performance Ratio (PR), Capacity Factor, Availability %, and Closed-Ticket SLA Compliance compare across all 4 O&M vendors?
- **Analytical Governance (AI Audit):** Can AI-generated executive SQL summaries be trusted without manual verification against many-to-many join fan-out and filter leaks?

---

## 2. Tools & Data Scope

- **Database Engine:** PostgreSQL 17 (`infraenergy_solar_bess`) managed via pgAdmin 4 & `psql`
- **Reporting Window:** Full Q3 2026 (`2026-07-01 00:00` to `2026-09-30 23:00` — 92 days / 2,208 hourly intervals per asset)
- **Relational Schema (4 Tables, 53,218 Total Rows):**
  - `dim_sites` (`6` rows): 6 APAC sites across Indonesia, Malaysia, Vietnam, and the Philippines (`4` Hybrid Solar+BESS, `1` Solar Only, `1` Standalone BESS) managed by 4 O&M vendors.
  - `dim_assets` (`24` rows): `16` Solar Inverters + `8` BESS Battery Racks with rated kW/kWh specs and warranty dates.
  - `fact_generation_hourly` (`52,992` rows): Hourly irradiance (W/m²), actual vs. expected kWh output, BESS SOC (%), BESS temperature (°C), and SCADA operating status.
  - `fact_maintenance_tickets` (`196` rows): P1–P4 incident & preventive maintenance tickets with `opened_at`, `resolved_at`, `sla_target_hours`, downtime hours, and USD repair costs.

---

## 3. Key Actions

1. **Level 1 Anomaly & Data-Quality Triage (`01_anomaly_triage.sql`):**
   - Filtered `52,992` hourly telemetry rows to isolate daytime zero-output events (`irradiance_wm2 >= 500 AND actual_output_kwh = 0`), silent "Ghost Faults" falsely tagged `'ONLINE'`, BESS thermal excursions (`> 45.0°C`), deep-discharge warranty violations (`< 10.0%` SOC), physically impossible sensor glitches (`irradiance < 0` or `SOC > 100%`), and unresolved maintenance backlog (`resolved_at IS NULL`).
2. **Multi-Table Fleet KPI & Vendor SLA Scorecard (`02_kpi_sla_scorecard.sql`):**
   - Built 2-table and 3-table `INNER JOIN` aggregations (`fact_generation_hourly` → `dim_assets` → `dim_sites`) using `GROUP BY`, `HAVING`, `CASE WHEN`, `NULLIF`, and `EXTRACT(EPOCH ...)` to quantify Site PR %, Capacity Factor %, Availability %, underperforming inverters (`PR < 75%`), and Closed-Ticket Vendor SLA Compliance %.
3. **Trend Analysis, Ranking & AI-Augmented SQL Audit (`03_advanced_cte_and_ai_audit.sql`):**
   - Used `CTE (WITH)` + `LAG()` to quantify month-over-month PR degradation on `INV-KLM02-02` (Jul → Aug → Sep), and `ROW_NUMBER() OVER (PARTITION BY site_id ORDER BY pr_pct ASC)` to benchmark the worst inverter per site.
   - **Audited a buggy AI-generated Executive Vendor Summary query** that ran without syntax errors but corrupted KPIs via 3 subtle bugs: (1) **Many-to-Many Row Fan-Out** from joining two fact tables directly on `asset_id`, (2) a global `asset_type = 'Solar Inverter'` filter silently dropping all BESS repair costs, and (3) missing `ticket_status = 'Closed'` leaking open tickets into the SLA denominator. Rebuilt the query cleanly using **two pre-aggregated vendor-level CTEs + `LEFT JOIN`**.
4. **Remote Operations Communication:**
   - Delivered BLUF async triage updates, countered vendor pushback on misleading availability figures, and drafted a formal Vendor Escalation Email (EN) demanding a SCADA audit and 14-day Corrective Action Plan (CAP).

---

## 4. Key Insights & Business Recommendations

### Headline Vendor SLA Scorecard (Q3 2026 | 193 Closed Tickets)
| O&M Vendor | Closed Tickets | On-Time | Breached | SLA Compliance | Total Downtime | Repair Cost (USD) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **HelioGrid O&M** | 91 | 53 | 38 | **58.24%** | 917.66 hrs | **$136,831.05** |
| **VoltCore Services** | 37 | 24 | 13 | **64.86%** | 356.97 hrs | **$70,718.97** |
| **PacificGrid Tech** | 47 | 44 | 3 | **93.62%** | 319.94 hrs | $47,467.04 |
| **Meridian RenewOps** | 18 | 18 | 0 | **100.00%** | 123.49 hrs | $21,963.12 |

### 3 Core Operational Findings
1. **Misleading Availability Masked "Ghost Faults" (`HelioGrid O&M`):** Despite reporting **98.31%–98.73%** availability at `SOL-NSR-01` and `SOL-DNG-04`, SQL triage exposed **70 peak-sunshine zero-output hours falsely tagged `ONLINE`** exclusively on `INV-NSR01-03` (`68.84%` PR) and `INV-DNG04-02` (`70.96%` PR), alongside **58.24%** SLA compliance and 2 open P2 tickets.
2. **Severe BESS Warranty Risk & Progressive Solar Degradation (`VoltCore Services`):** `BESS-BTM06-R2` (Batam) logged **109 overheat hours (`> 45°C`, peaking above `52°C`)**, **58 deep-discharge hours (`< 10%` SOC)**, and 1 P1-Critical HVAC ticket still `Pending Parts`. Meanwhile, `INV-KLM02-02` (Kalimantan) suffered a steady **-13.94 percentage-point MoM PR drop** (`74.72%` Jul → `68.52%` Aug → `60.78%` Sep) due to unaddressed soiling/derating.
3. **Clear Fleet Benchmarks & Data Hygiene:** `PacificGrid Tech` (`SOL-JHR-03`, **82.82% PR**) and `Meridian RenewOps` (`SOL-LZN-05`, **82.97% PR**) maintained >82.6% PR even on their lowest-ranked inverters and >93% SLA compliance. Audit also flagged **9 physically impossible SCADA records** (5 negative irradiance, 4 SOC > 100%) requiring sensor recalibration.

### Business Recommendations
- **HelioGrid O&M:** Enforce contractual SLA service credits, mandate a **SCADA status/alarm audit within 14 days** to eliminate false `ONLINE` tags, and close both open P2 tickets.
- **VoltCore Services:** Issue a formal **14-day Corrective Action Plan (CAP)** prioritizing emergency HVAC parts dispatch for `BESS-BTM06-R2` (cell warranty protection) and immediate cleaning/derating inspection on `INV-KLM02-02`.
- **Internal Ops Governance:** Adopt pre-aggregated CTE templates as the mandatory SQL standard for cross-fact executive reporting to prevent AI-assisted row fan-out errors.

---

## 5. Architecture & Visual Proof

```mermaid
flowchart LR
    S["dim_sites (6)"] --> A["dim_assets (24)"]
    A --> G["fact_generation_hourly (52,992)"]
    A --> T["fact_maintenance_tickets (196)"]

    G --> CTE1["CTE 1: solar_by_vendor<br/>Filter: Solar Inverter<br/>Grain: 1 row / vendor"]
    T --> CTE2["CTE 2: tickets_by_vendor<br/>Filter: Closed (Solar + BESS)<br/>Grain: 1 row / vendor"]

    CTE1 --> JOIN["LEFT JOIN on vendor_name<br/>(Zero Row Fan-Out!)"]
    CTE2 --> JOIN

    JOIN --> OUT["Verified Executive Scorecard<br/>& Vendor Escalation Pack"]
```

- **Clean Production SQL Scripts:**
  - [`sql/01_anomaly_triage.sql`](./sql/01_anomaly_triage.sql)
  - [`sql/02_kpi_sla_scorecard.sql`](./sql/02_kpi_sla_scorecard.sql)
  - [`sql/03_advanced_cte_and_ai_audit.sql`](./sql/03_advanced_cte_and_ai_audit.sql)

### Site-Level Solar KPI Scorecard (PR %, Capacity Factor & Availability)
![Site Solar KPI Scorecard](./images/site_solar_kpi_scorecard.png)

### Vendor SLA Compliance & Repair Cost Scorecard (Q3 2026)
![Vendor SLA Scorecard](./images/vendor_sla_scorecard.png)

### Verified Executive Vendor Summary (Post-AI Row Fan-Out Audit via Pre-Aggregated CTEs)
![Verified Executive Vendor Summary](./images/cte_ai_audit_summary.png)
