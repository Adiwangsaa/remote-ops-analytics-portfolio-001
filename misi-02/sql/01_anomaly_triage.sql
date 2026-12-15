-- ============================================================================
-- Case Study 02: APAC Solar & BESS Fleet Anomaly & SLA Investigation (Q3 2026)
-- Script 01: Level 1 Anomaly & Data-Quality Triage (PostgreSQL 17)
-- Role: Remote Operations & Energy Analyst
-- ============================================================================

-- 1A. Solar Daytime Zero-Output Hours (irradiance >= 500 W/m2 & output = 0)
SELECT COUNT(*) AS daytime_zero_output_hours
FROM fact_generation_hourly
WHERE irradiance_wm2 >= 500
  AND actual_output_kwh = 0;

-- 1A-2. "Ghost Faults" — Daytime Zero-Output Falsely Tagged ONLINE
SELECT COUNT(*) AS ghost_fault_hours
FROM fact_generation_hourly
WHERE irradiance_wm2 >= 500
  AND actual_output_kwh = 0
  AND operating_status = 'ONLINE';

-- 1A-3. Affected Assets Experiencing Ghost Faults
SELECT DISTINCT asset_id
FROM fact_generation_hourly
WHERE irradiance_wm2 >= 500
  AND actual_output_kwh = 0
  AND operating_status = 'ONLINE'
ORDER BY asset_id;

-- 1B. BESS Critical Thermal Alerts (> 45.0 C)
SELECT COUNT(*) AS bess_overheat_hours
FROM fact_generation_hourly
WHERE bess_temp_c > 45.0;

-- 1B-2. Top 5 Highest BESS Temperature Readings
SELECT asset_id, ts_utc_plus7, bess_temp_c, bess_soc_pct, operating_status
FROM fact_generation_hourly
WHERE bess_temp_c > 45.0
ORDER BY bess_temp_c DESC
LIMIT 5;

-- 1B-3. BESS Deep Discharge Warranty Risk (< 10.0% SOC)
SELECT COUNT(*) AS deep_discharge_hours
FROM fact_generation_hourly
WHERE bess_soc_pct < 10.0;

SELECT DISTINCT asset_id
FROM fact_generation_hourly
WHERE bess_soc_pct < 10.0
ORDER BY asset_id;

-- 1C. SCADA Sensor Data Quality Audit (Physically Impossible Readings)
SELECT record_id, ts_utc_plus7, asset_id, irradiance_wm2, bess_soc_pct
FROM fact_generation_hourly
WHERE irradiance_wm2 < 0
   OR bess_soc_pct > 100
ORDER BY record_id;

-- 1D. Unresolved Maintenance Backlog (Open / Pending Parts)
SELECT ticket_id, asset_id, vendor_name, severity, issue_category, opened_at, ticket_status
FROM fact_maintenance_tickets
WHERE resolved_at IS NULL
ORDER BY severity ASC;
