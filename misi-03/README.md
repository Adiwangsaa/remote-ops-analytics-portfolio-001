# Case Study 03 — APAC Data Center Critical Infrastructure: Uptime, PUE & SLA Operations (Power BI + DAX + RAID)

> **Entity-Neutral Portfolio Project** | Role Simulated: *Junior Remote Operations Analyst & Technical Coordinator* — **Nusantara InfraEnergy Solutions (APAC)**  
> **Artifacts:** [Power BI Workbook (`.pbix`)](./APAC_DC_Ops_Dashboard.pbix)

---

## 1. Business Problem
Ahead of a Q3 2026 Quarterly Business Review (QBR) across **3 APAC Data Center facilities** (Jakarta, Batam, and Singapore), two major enterprise colocation clients escalated urgent commercial disputes:
1. Power bills at the **Batam Hyperscale Campus (`DC-BTM-02`)** surged in Q3, with the facilities vendor blaming "hotter seasonal weather" rather than deferred chiller maintenance.
2. A brief August power event at the **Singapore Tier-IV facility (`DC-SGP-03`)** triggered legal threats of a full service-credit penalty over an alleged breach of the strict **99.9950% Tier-IV Uptime SLA**.

Management needed an auditable, scalable **Power BI Star Schema & DAX Executive Pack** — paired with a **RAID Log** and **Post-Incident Root Cause Analysis (RCA)** — to separate isolated technical events from systemic vendor negligence.

---

## 2. Tools & Data Scope
- **Tools:** Power BI Desktop (Power Query ETL, Star Schema Data Modeling, DAX Measures, Time Intelligence), RAID Log & Post-Incident RCA Documentation (EN).
- **Dataset Scope (Q2–Q3 2026, Apr 1 – Sep 30, 2026 — 183 Days):**
  - `dim_facilities` (**3** APAC Data Center facilities: Tier-III Jakarta, Tier-III Batam, Tier-IV Singapore)
  - `dim_equipment` (**24** critical MEP assets: UPS, Backup Generators, Water-Cooled Chillers, CRAH/PDU)
  - `fact_power_daily` (**552** raw → **547** clean daily BMS power & cooling readings)
  - `fact_incidents` (**146** raw → **144** clean operational incident tickets across Sev-1 to Sev-4)
  - `fact_pm_schedule` (**108** monthly Preventive Maintenance records across 3 O&M vendors)
- **Raw Data Quality Traps Audited & Fixed in Power Query:**
  - Removed **3** exact duplicate power readings and **2** duplicate incident tickets.
  - Cleaned hidden leading/trailing whitespace and inconsistent casing on `facility_id` and `severity`.
  - Resolved `id-ID` vs `en-US` decimal locale parsing issues so energy and target metrics loaded accurately as numeric decimals.
  - Filtered out **2** IT load sensor glitches (`it_equipment_energy_kwh <= 0`) that would have corrupted PUE ratios.

---

## 3. Key Actions (How I Solved It)
1. **Pure Star Schema Data Modeling:**
   - Built a dedicated **`dim_date`** calendar table (Apr–Sep 2026, marked as Date Table with chronological month sorting) connected via clean `1-to-Many` single-direction relationships to all 3 fact tables.
   - Eliminated ambiguous diamond/snowflake filter paths by routing dimensions strictly through single-entry paths (`dim` → `fact`), removing any active `dim_facilities ↔ dim_equipment` shortcut.
2. **Core Operational DAX & AI-Augmented DAX Bug Audit:**
   - Created a centralized `_Measures` table containing `PUE`, `PUE Prior Month`, `PUE MoM Variance`, `Uptime %` (formatted to `0.0000%` for Tier-IV precision), `MTTR (Hrs)`, `MTBF (Hrs)`, `SLA Met %`, and `PM Compliance %`.
   - **AI DAX Verification:** Audited and fixed **3 planted subtle bugs** in AI-generated DAX drafts before deployment:
     1. *PUE Ratio-of-Sums Bug:* Replaced unweighted `AVERAGEX` daily ratio with energy-weighted `DIVIDE(SUM(total_facility_energy_kwh), SUM(it_equipment_energy_kwh))`.
     2. *SLA Filter & Denominator Leak:* Wrapped multi-column SLA comparison inside `FILTER(fact_incidents, ...)` and excluded `Open` tickets from both numerator and denominator (`140` Closed vs `144` Total).
     3. *Multi-Facility Uptime Context Bug:* Fixed hardcoded single-site period minutes (`COUNTROWS(dim_date) * 1440`) by multiplying by `COUNTROWS(dim_facilities)` so fleet-wide Uptime (`99.9736%`) remained accurate across all 3 sites.
3. **2-Page Actionable Dashboard & Remote Ops Coordination:**
   - Built **Page 1 (`Executive Reliability Overview`)** for VP/client QBR decisions and **Page 2 (`Facility, Equipment & Vendor PM Drill-Down`)** for root-cause and vendor compliance audits.
   - Authored an executive **RAID Log** and **Post-Incident RCA (EN)** plus defended QBR commercial recommendations in a simulated VP Q&A.

---

## 4. Key Insights & Business Recommendations

| Facility | Tier | Actual PUE (Target) | 6-Mo Uptime % (SLA Target) | MTTR / MTBF (Hrs) | SLA Met % | PM Compliance % |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **DC-JKT-01 (Jakarta)** | Tier-III | **1.474** (1.45) | **99.9932%** (99.9820% ✅) | 19.05 / 97.59 | 88.37% | 83.33% |
| **DC-BTM-02 (Batam)** | Tier-III | **1.469** (1.38 ❌) | **99.9359%** (99.9820% ❌) | 24.50 / 65.51 | **56.72%** | **55.56%** |
| **DC-SGP-03 (Singapore)** | Tier-IV | **1.314** (1.32 ✅) | **99.9917%** (99.9950% ❌) | 15.58 / 137.24 | **93.33%** | **94.44%** |
| **Fleet Total (3 Sites)** | — | **1.418** | **99.9736%** | **20.92 / 91.48** | **74.29%** | **77.78%** |

1. **Disproved Vendor "Weather Excuse" at Batam (`DC-BTM-02`):**
   - All three APAC sites share the same tropical climate, yet during Aug–Sep Jakarta's PUE rose only `+0.019` (`1.467 → 1.486`) and Singapore stayed flat (`1.311–1.312`), whereas Batam surged **`+0.235`** (`1.387 → 1.622`).
   - **Root Cause:** *CoolWave Thermal Ops* delivered only **55.56% PM Compliance**, repeatedly skipping/delaying Chiller PMs since June. This directly caused condenser tube fouling and **two Sev-1 outages on `EQ-BTM-CHL02`** (`78 min` + `54 min` IT downtime), pushing 6-month Uptime to **99.9359%** (`169 min` total downtime).
   - **Recommendation (30-Day Recovery Plan):** Enforce Week 1 emergency chiller descaling & formal SLA penalty notice, Week 2–3 weekly internal PM sign-off audits, and Week 4 PUE recovery verification with backup MEP vendor readiness.
2. **Framed Singapore Tier-IV Breach (`DC-SGP-03`) as Isolated Event to Protect Client Margin:**
   - Singapore breached its strict **99.9950%** Tier-IV SLA (**99.9917%** actual; `22 min` IT downtime vs `~13.2 min` 6-month budget) due to a **single isolated Sev-1 event** on Aug 14 (`INC-2026-0001`, `EQ-SGP-UPS01` Static Transfer Switch Transient, resolved in 195 min).
   - **Recommendation:** Because `DC-SGP-03` is otherwise the fleet's top performer (`1.314` PUE, `94.44%` PM Compliance, `93.33%` SLA Met, `137.24h` MTBF), transparently present the UPS01 firmware/hardware corrective plan at QBR and negotiate a **pro-rated service credit** instead of a full monthly penalty.
3. **Jakarta Baseline Optimization (`DC-JKT-01`):**
   - Jakarta passed its Tier-III Uptime SLA (**99.9932%**, `18 min` downtime), but PUE (**1.474**) sits slightly above its `1.45` design target. Recommend targeted cooling setpoint tuning and tightening ApexCritical MEP's PM compliance from `83.33%` to `>90%`.

---

## 5. Visual Proof

### Page 1 — Executive Reliability, PUE & SLA Overview
![Page 1 Executive Overview](./images/page1_executive_overview.png)

### Page 2 — Facility, Equipment & Vendor PM Drill-Down (Singapore Sev-1 Isolation)
![Page 2 Drill-Down](./images/page2_drilldown_sgp.png)
