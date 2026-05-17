-- ============================================================
-- 08 Power BI Support Views
-- Project: PaySim Fraud Detection & Risk Analytics
-- Purpose:
-- Create clean, dashboard-ready SQL views for Power BI.
--
-- These views simplify the Power BI data model by preparing:
-- - transaction-level analytical data
-- - KPI summaries
-- - fraud trends
-- - risk category summaries
-- - rule performance metrics
--
-- Power BI should connect mainly to these views rather than
-- directly to the raw imported table.
-- ============================================================


-- ============================================================
-- 1. Main Power BI Transaction View
-- ============================================================
-- This is the main fact table for Power BI.
--
-- It includes transaction details, derived time fields, fraud
-- labels, rule flags, risk score, and risk category.
--
-- Use this view for transaction-level visuals, slicers, drilldowns,
-- and most DAX measures.
-- ============================================================

CREATE OR ALTER VIEW vw_powerbi_transactions AS
SELECT
    step,
    hour_of_day,
    simulated_day,

    type,
    amount,
    nameOrig,
    nameDest,

    oldbalanceOrg,
    newbalanceOrig,
    oldbalanceDest,
    newbalanceDest,

    isFraud,
    isFlaggedFraud,

    suspicious_type_flag,
    high_amount_flag,
    very_high_amount_flag,
    account_draining_flag,
    balance_draining_ratio_flag,
    high_risk_hour_flag,
    transfer_to_zero_balance_dest_flag,

    risk_score,
    risk_category

FROM vw_transaction_risk_scoring;
GO



-- ============================================================
-- 2. KPI Summary View
-- ============================================================
-- Creates high-level project KPIs.
--
-- This view is useful for validating Power BI measures and can
-- also support KPI cards if you want pre-aggregated metrics.
-- ============================================================

CREATE OR ALTER VIEW vw_powerbi_kpi_summary AS
SELECT
    COUNT(*) AS total_transactions,
    SUM(CAST(isFraud AS INT)) AS fraud_transactions,
    ROUND(
        100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*),
        4
    ) AS fraud_rate_pct,
    SUM(amount) AS total_transaction_amount,
    SUM(CASE WHEN isFraud = 1 THEN amount ELSE 0 END) AS fraud_amount,
    AVG(risk_score) AS avg_risk_score,
    SUM(CASE WHEN risk_category = 'High Risk' THEN 1 ELSE 0 END) AS high_risk_transactions,
    SUM(CASE WHEN risk_category = 'Medium Risk' THEN 1 ELSE 0 END) AS medium_risk_transactions,
    SUM(CASE WHEN risk_category = 'Low Risk' THEN 1 ELSE 0 END) AS low_risk_transactions
FROM vw_transaction_risk_scoring;
GO



-- ============================================================
-- 3. Risk Category Summary View
-- ============================================================
-- Summarizes transaction volume, fraud count, fraud rate, and
-- transaction amount by risk category.
--
-- This is useful for visuals showing whether the risk model
-- successfully concentrates fraud in higher-risk groups.
-- ============================================================

CREATE OR ALTER VIEW vw_powerbi_risk_category_summary AS
SELECT
    risk_category,
    COUNT(*) AS transaction_count,
    SUM(CAST(isFraud AS INT)) AS fraud_transactions,
    ROUND(
        100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*),
        4
    ) AS fraud_rate_pct,
    SUM(amount) AS total_transaction_amount,
    AVG(amount) AS avg_transaction_amount,
    AVG(risk_score) AS avg_risk_score
FROM vw_transaction_risk_scoring
GROUP BY risk_category;
GO



-- ============================================================
-- 4. Fraud by Transaction Type View
-- ============================================================
-- Summarizes fraud behavior by transaction type.
--
-- This supports visuals such as:
-- - fraud count by transaction type
-- - fraud rate by transaction type
-- - total amount by transaction type
-- ============================================================

CREATE OR ALTER VIEW vw_powerbi_fraud_by_type AS
SELECT
    type,
    COUNT(*) AS total_transactions,
    SUM(CAST(isFraud AS INT)) AS fraud_transactions,
    ROUND(
        100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*),
        4
    ) AS fraud_rate_pct,
    SUM(amount) AS total_transaction_amount,
    SUM(CASE WHEN isFraud = 1 THEN amount ELSE 0 END) AS fraud_amount,
    AVG(amount) AS avg_transaction_amount
FROM vw_transaction_risk_scoring
GROUP BY type;
GO



-- ============================================================
-- 5. Fraud by Hour of Day View
-- ============================================================
-- Summarizes fraud by simulated hour of day.
--
-- This supports time-based fraud visuals and can show whether
-- certain simulated hours have higher fraud concentration.
-- ============================================================

CREATE OR ALTER VIEW vw_powerbi_fraud_by_hour AS
SELECT
    hour_of_day,
    COUNT(*) AS total_transactions,
    SUM(CAST(isFraud AS INT)) AS fraud_transactions,
    ROUND(
        100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*),
        4
    ) AS fraud_rate_pct,
    SUM(CASE WHEN isFraud = 1 THEN amount ELSE 0 END) AS fraud_amount,
    AVG(risk_score) AS avg_risk_score
FROM vw_transaction_risk_scoring
GROUP BY hour_of_day;
GO



-- ============================================================
-- 6. Fraud by Simulated Day View
-- ============================================================
-- Summarizes fraud by simulated day.
--
-- PaySim step is measured in hours, and simulated_day was derived
-- as (step / 24) + 1.
--
-- This view supports fraud trend visuals over the 31-day simulation.
-- ============================================================

CREATE OR ALTER VIEW vw_powerbi_fraud_by_day AS
SELECT
    simulated_day,
    COUNT(*) AS total_transactions,
    SUM(CAST(isFraud AS INT)) AS fraud_transactions,
    ROUND(
        100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*),
        4
    ) AS fraud_rate_pct,
    SUM(CASE WHEN isFraud = 1 THEN amount ELSE 0 END) AS fraud_amount,
    AVG(risk_score) AS avg_risk_score
FROM vw_transaction_risk_scoring
GROUP BY simulated_day;
GO



-- ============================================================
-- 7. Rule Performance View
-- ============================================================
-- Converts the rule evaluation logic into a Power BI-ready view.
--
-- This allows Power BI to show:
-- - which rules flag the most transactions
-- - which rules capture the most fraud
-- - which rules have the highest fraud rate
-- ============================================================

CREATE OR ALTER VIEW vw_powerbi_rule_performance AS

SELECT
    'Suspicious Type' AS rule_name,
    COUNT(*) AS flagged_transactions,
    SUM(CAST(isFraud AS INT)) AS actual_fraud_captured,
    ROUND(100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*), 4) AS fraud_rate_within_flagged_pct
FROM vw_fraud_detection_rules
WHERE suspicious_type_flag = 1

UNION ALL

SELECT
    'High Amount' AS rule_name,
    COUNT(*) AS flagged_transactions,
    SUM(CAST(isFraud AS INT)) AS actual_fraud_captured,
    ROUND(100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*), 4) AS fraud_rate_within_flagged_pct
FROM vw_fraud_detection_rules
WHERE high_amount_flag = 1

UNION ALL

SELECT
    'Very High Amount' AS rule_name,
    COUNT(*) AS flagged_transactions,
    SUM(CAST(isFraud AS INT)) AS actual_fraud_captured,
    ROUND(100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*), 4) AS fraud_rate_within_flagged_pct
FROM vw_fraud_detection_rules
WHERE very_high_amount_flag = 1

UNION ALL

SELECT
    'Account Draining' AS rule_name,
    COUNT(*) AS flagged_transactions,
    SUM(CAST(isFraud AS INT)) AS actual_fraud_captured,
    ROUND(100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*), 4) AS fraud_rate_within_flagged_pct
FROM vw_fraud_detection_rules
WHERE account_draining_flag = 1

UNION ALL

SELECT
    'Balance Draining Ratio' AS rule_name,
    COUNT(*) AS flagged_transactions,
    SUM(CAST(isFraud AS INT)) AS actual_fraud_captured,
    ROUND(100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*), 4) AS fraud_rate_within_flagged_pct
FROM vw_fraud_detection_rules
WHERE balance_draining_ratio_flag = 1

UNION ALL

SELECT
    'High Risk Hour' AS rule_name,
    COUNT(*) AS flagged_transactions,
    SUM(CAST(isFraud AS INT)) AS actual_fraud_captured,
    ROUND(100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*), 4) AS fraud_rate_within_flagged_pct
FROM vw_fraud_detection_rules
WHERE high_risk_hour_flag = 1

UNION ALL

SELECT
    'Transfer To Zero Balance Destination' AS rule_name,
    COUNT(*) AS flagged_transactions,
    SUM(CAST(isFraud AS INT)) AS actual_fraud_captured,
    ROUND(100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*), 4) AS fraud_rate_within_flagged_pct
FROM vw_fraud_detection_rules
WHERE transfer_to_zero_balance_dest_flag = 1;
GO



-- ============================================================
-- 8. Risk Score Distribution View
-- ============================================================
-- Summarizes fraud concentration by exact risk score.
--
-- This supports visuals that show whether higher scores have
-- higher fraud concentration.
-- ============================================================

CREATE OR ALTER VIEW vw_powerbi_risk_score_distribution AS
SELECT
    risk_score,
    COUNT(*) AS transaction_count,
    SUM(CAST(isFraud AS INT)) AS fraud_transactions,
    ROUND(
        100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*),
        4
    ) AS fraud_rate_pct
FROM vw_transaction_risk_scoring
GROUP BY risk_score;
GO



-- ============================================================
-- 9. Validate Power BI Views
-- ============================================================
-- These checks confirm that the views were created correctly.
-- Run these after the CREATE OR ALTER VIEW statements.
-- ============================================================

SELECT TOP 10 *
FROM vw_powerbi_transactions;

SELECT *
FROM vw_powerbi_kpi_summary;

SELECT *
FROM vw_powerbi_risk_category_summary;

SELECT *
FROM vw_powerbi_rule_performance;

SELECT *
FROM vw_powerbi_risk_score_distribution;