-- ============================================================================
-- Case Study 02: APAC Solar & BESS Fleet Anomaly & SLA Investigation (Q3 2026)
-- Script 02: Fleet KPI & Vendor SLA Compliance Scorecard (PostgreSQL 17)
-- Role: Remote Operations & Energy Analyst
-- ============================================================================

-- 2A. Vendor SLA Compliance Scorecard (Closed Tickets Only)
SELECT
    vendor_name,
    COUNT(*) AS closed_tickets,
    SUM(CASE WHEN EXTRACT(EPOCH FROM (resolved_at - opened_at)) / 3600.0 <= sla_target_hours THEN 1 ELSE 0 END) AS on_time_tickets,
    SUM(CASE WHEN EXTRACT(EPOCH FROM (resolved_at - opened_at)) / 3600.0 > sla_target_hours THEN 1 ELSE 0 END) AS breached_tickets,
    ROUND(
        100.0 * SUM(CASE WHEN EXTRACT(EPOCH FROM (resolved_at - opened_at)) / 3600.0 <= sla_target_hours THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS sla_compliance_pct,
    ROUND(SUM(downtime_hours), 2) AS total_downtime_hrs,
    ROUND(SUM(repair_cost_usd), 2) AS total_repair_cost_usd
FROM fact_maintenance_tickets
WHERE ticket_status = 'Closed'
GROUP BY vendor_name
ORDER BY sla_compliance_pct ASC;

-- 2B. Site-Level Solar Fleet KPI Scorecard (3-Table INNER JOIN)
SELECT
    s.site_id,
    s.site_name,
    s.om_vendor,
    ROUND(SUM(g.actual_output_kwh) / 1000.0, 2) AS total_actual_mwh,
    ROUND(100.0 * SUM(g.actual_output_kwh) / NULLIF(SUM(g.expected_output_kwh), 0), 2) AS pr_pct,
    ROUND(100.0 * SUM(g.actual_output_kwh) / NULLIF(SUM(a.rated_capacity_kw), 0), 2) AS capacity_factor_pct,
    ROUND(100.0 * SUM(CASE WHEN g.operating_status IN ('ONLINE', 'STANDBY') THEN 1 ELSE 0 END) / COUNT(*), 2) AS availability_pct
FROM fact_generation_hourly g
INNER JOIN dim_assets a ON g.asset_id = a.asset_id
INNER JOIN dim_sites s  ON a.site_id = s.site_id
WHERE a.asset_type = 'Solar Inverter'
GROUP BY s.site_id, s.site_name, s.om_vendor
ORDER BY pr_pct ASC;

-- 2C. Underperforming Solar Inverters (PR < 75%)
SELECT
    a.asset_id,
    a.site_id,
    a.equipment_model,
    ROUND(100.0 * SUM(g.actual_output_kwh) / NULLIF(SUM(g.expected_output_kwh), 0), 2) AS pr_pct
FROM fact_generation_hourly g
INNER JOIN dim_assets a ON g.asset_id = a.asset_id
WHERE a.asset_type = 'Solar Inverter'
GROUP BY a.asset_id, a.site_id, a.equipment_model
HAVING ROUND(100.0 * SUM(g.actual_output_kwh) / NULLIF(SUM(g.expected_output_kwh), 0), 2) < 75
ORDER BY pr_pct ASC;
