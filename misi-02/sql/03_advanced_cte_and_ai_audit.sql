-- ============================================================================
-- Case Study 02: APAC Solar & BESS Fleet Anomaly & SLA Investigation (Q3 2026)
-- Script 03: CTE Trend Analysis, Site Ranking & AI Query Audit Fix (PostgreSQL 17)
-- Role: Remote Operations & Energy Analyst
-- ============================================================================

-- 3A. Month-over-Month PR Degradation Analysis on INV-KLM02-02 (CTE + LAG)
WITH monthly_pr AS (
    SELECT
        DATE_TRUNC('month', ts_utc_plus7)::DATE AS month_start,
        ROUND(100.0 * SUM(actual_output_kwh) / NULLIF(SUM(expected_output_kwh), 0), 2) AS pr_pct
    FROM fact_generation_hourly
    WHERE asset_id = 'INV-KLM02-02'
    GROUP BY month_start
)
SELECT
    month_start,
    pr_pct,
    LAG(pr_pct) OVER (ORDER BY month_start) AS prev_month_pr_pct,
    ROUND(pr_pct - LAG(pr_pct) OVER (ORDER BY month_start), 2) AS mom_change_pct
FROM monthly_pr
ORDER BY month_start ASC;

-- 3B. Worst-Performing Solar Inverter per Site (CTE + ROW_NUMBER)
WITH asset_pr AS (
    SELECT
        s.site_id,
        s.site_name,
        s.om_vendor,
        a.asset_id,
        ROUND(100.0 * SUM(g.actual_output_kwh) / NULLIF(SUM(g.expected_output_kwh), 0), 2) AS pr_pct
    FROM fact_generation_hourly g
    INNER JOIN dim_assets a ON g.asset_id = a.asset_id
    INNER JOIN dim_sites s  ON a.site_id = s.site_id
    WHERE a.asset_type = 'Solar Inverter'
    GROUP BY s.site_id, s.site_name, s.om_vendor, a.asset_id
),
ranked_assets AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY site_id ORDER BY pr_pct ASC) AS site_rank
    FROM asset_pr
)
SELECT site_id, site_name, om_vendor, asset_id, pr_pct
FROM ranked_assets
WHERE site_rank = 1
ORDER BY pr_pct ASC;

-- 3C. Corrected Executive Vendor Summary (Post-AI Audit Fix)
-- Resolves 3 bugs from an AI-generated draft:
--   1) Many-to-many row fan-out between fact_generation_hourly & fact_maintenance_tickets
--   2) Global Solar Inverter filter dropping all BESS maintenance costs
--   3) Missing ticket_status = 'Closed' leaking open tickets into SLA denominator
WITH solar_by_vendor AS (
    SELECT
        s.om_vendor AS vendor_name,
        ROUND(SUM(g.actual_output_kwh) / 1000.0, 2) AS total_solar_mwh
    FROM fact_generation_hourly g
    INNER JOIN dim_assets a ON g.asset_id = a.asset_id
    INNER JOIN dim_sites s  ON a.site_id = s.site_id
    WHERE a.asset_type = 'Solar Inverter'
    GROUP BY s.om_vendor
),
tickets_by_vendor AS (
    SELECT
        vendor_name,
        COUNT(*) AS closed_tickets,
        ROUND(SUM(repair_cost_usd), 2) AS total_repair_cost_usd,
        ROUND(
            100.0 * SUM(
                CASE
                    WHEN EXTRACT(EPOCH FROM (resolved_at - opened_at)) / 3600.0 <= sla_target_hours
                    THEN 1 ELSE 0
                END
            ) / COUNT(*),
            2
        ) AS sla_compliance_pct
    FROM fact_maintenance_tickets
    WHERE ticket_status = 'Closed'
    GROUP BY vendor_name
)
SELECT
    t.vendor_name,
    COALESCE(s.total_solar_mwh, 0) AS total_solar_mwh,
    t.closed_tickets,
    t.total_repair_cost_usd,
    t.sla_compliance_pct
FROM tickets_by_vendor t
LEFT JOIN solar_by_vendor s ON t.vendor_name = s.vendor_name
ORDER BY t.sla_compliance_pct ASC;
