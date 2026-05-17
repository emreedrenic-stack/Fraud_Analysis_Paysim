-- ============================================================
-- 07 Risk Model Validation
-- Project: PaySim Fraud Detection & Risk Analytics
-- Purpose:
-- Validate the rule-based risk scoring model by comparing risk
-- categories against known fraud labels.
--
-- The goal is to check whether the High Risk and Medium Risk
-- groups contain a much higher fraud rate than the overall
-- dataset baseline fraud rate.
--
-- This file supports:
-- - model evaluation
-- - README findings
-- - Power BI KPI design
-- - discussion of false positives and missed fraud cases
-- ============================================================


-- ============================================================
-- 1. Preview Highest-Risk Transactions
-- ============================================================
-- Displays the highest-scoring transactions for manual inspection.
--
-- This helps verify whether the scoring model prioritizes
-- transactions with multiple suspicious indicators such as:
-- - suspicious transaction type
-- - high transaction amount
-- - account draining
-- - high-risk simulated hour
-- - transfer to zero-balance destination
-- ============================================================

SELECT TOP 50
    step,
    hour_of_day,
    simulated_day,
    type,
    amount,
    nameOrig,
    nameDest,
    isFraud,
    isFlaggedFraud,
    risk_score,
    risk_category,
    suspicious_type_flag,
    high_amount_flag,
    very_high_amount_flag,
    account_draining_flag,
    balance_draining_ratio_flag,
    high_risk_hour_flag,
    transfer_to_zero_balance_dest_flag
FROM vw_transaction_risk_scoring
ORDER BY risk_score DESC, amount DESC;



-- ============================================================
-- 2. Risk Category Distribution
-- ============================================================
-- Compares transaction volume, confirmed fraud count, fraud rate,
-- total amount, and average amount across Low, Medium, and High
-- Risk categories.
--
-- A useful risk scoring model should show increasing fraud
-- concentration as risk category increases.
--
-- Compare each category's fraud_rate_pct with the overall dataset
-- fraud rate identified during EDA.
-- ============================================================

SELECT
    risk_category,
    COUNT(*) AS transaction_count,
    SUM(CAST(isFraud AS INT)) AS actual_fraud_count,
    ROUND(
        100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*),
        4
    ) AS fraud_rate_pct,
    SUM(amount) AS total_transaction_amount,
    AVG(amount) AS avg_transaction_amount
FROM vw_transaction_risk_scoring
GROUP BY risk_category
ORDER BY fraud_rate_pct DESC;

-- Finding:
-- The High Risk category has a much higher fraud rate than the overall dataset
-- baseline. High Risk contains 10,768 transactions and captures 5,749 confirmed
-- fraud cases, with a fraud rate of approximately 53.74%.
--
-- This shows that the rule-based scoring model successfully concentrates fraud
-- into a small high-priority investigation group.


-- ============================================================
-- 3. Risk Model Fraud Capture Summary
-- ============================================================
-- Measures how many confirmed fraud cases were captured by:
-- - High Risk only
-- - Medium Risk + High Risk combined
--
-- This helps evaluate whether the scoring model is useful for
-- investigation prioritization.
--
-- Example interpretation:
-- If Medium + High Risk captures most confirmed fraud cases, the
-- model is useful as a fraud-monitoring filter even if High Risk
-- alone does not capture every fraud case.
-- ============================================================

SELECT
    COUNT(*) AS total_actual_fraud,

    SUM(CASE 
            WHEN risk_category = 'High Risk' 
            THEN 1 ELSE 0 
        END) AS fraud_in_high_risk,

    SUM(CASE 
            WHEN risk_category IN ('High Risk', 'Medium Risk') 
            THEN 1 ELSE 0 
        END) AS fraud_in_medium_or_high_risk,

    ROUND(
        100.0 * SUM(CASE 
                        WHEN risk_category = 'High Risk' 
                        THEN 1 ELSE 0 
                    END) / COUNT(*),
        2
    ) AS high_risk_capture_rate_pct,

    ROUND(
        100.0 * SUM(CASE 
                        WHEN risk_category IN ('High Risk', 'Medium Risk') 
                        THEN 1 ELSE 0 
                    END) / COUNT(*),
        2
    ) AS medium_high_capture_rate_pct

FROM vw_transaction_risk_scoring
WHERE isFraud = 1;

-- Finding:
-- The High Risk category captures approximately 70.00% of all confirmed fraud.
-- Medium Risk + High Risk together capture approximately 99.49% of confirmed
-- fraud cases.
--
-- This suggests the model is useful for investigation prioritization:
-- High Risk can be treated as the urgent review queue, while Medium Risk can be
-- used as a broader monitoring queue.


-- ============================================================
-- 4. False Positive Review
-- ============================================================
-- Shows non-fraud transactions classified as High Risk.
--
-- These are potential false positives based on the known PaySim
-- fraud label.
--
-- Reviewing false positives is important because fraud detection
-- systems must balance:
-- - catching actual fraud
-- - avoiding excessive investigation workload
-- - reducing unnecessary customer friction
-- ============================================================

SELECT TOP 50
    step,
    hour_of_day,
    simulated_day,
    type,
    amount,
    nameOrig,
    nameDest,
    isFraud,
    risk_score,
    risk_category,
    suspicious_type_flag,
    high_amount_flag,
    very_high_amount_flag,
    account_draining_flag,
    balance_draining_ratio_flag,
    high_risk_hour_flag,
    transfer_to_zero_balance_dest_flag
FROM vw_transaction_risk_scoring
WHERE risk_category = 'High Risk'
  AND isFraud = 0
ORDER BY risk_score DESC, amount DESC;



-- ============================================================
-- 5. Confirmed Fraud Missed by High Risk
-- ============================================================
-- Shows confirmed fraud transactions that were not classified
-- as High Risk.
--
-- This helps identify weaknesses in the rule-based model and
-- shows whether some fraud cases require:
-- - adjusted thresholds
-- - additional fraud rules
-- - different rule weights
-- - medium-risk investigation queues
-- ============================================================

SELECT TOP 50
    step,
    hour_of_day,
    simulated_day,
    type,
    amount,
    nameOrig,
    nameDest,
    isFraud,
    risk_score,
    risk_category,
    suspicious_type_flag,
    high_amount_flag,
    very_high_amount_flag,
    account_draining_flag,
    balance_draining_ratio_flag,
    high_risk_hour_flag,
    transfer_to_zero_balance_dest_flag
FROM vw_transaction_risk_scoring
WHERE isFraud = 1
  AND risk_category <> 'High Risk'
ORDER BY risk_score ASC, amount DESC;



-- ============================================================
-- 6. Average Risk Score by Fraud Label
-- ============================================================
-- Compares average risk scores between confirmed fraud and
-- non-fraud transactions.
--
-- A useful scoring model should assign a higher average risk
-- score to confirmed fraud transactions than to non-fraud
-- transactions.
-- ============================================================

SELECT
    isFraud,
    COUNT(*) AS transaction_count,
    AVG(risk_score) AS avg_risk_score,
    MIN(risk_score) AS min_risk_score,
    MAX(risk_score) AS max_risk_score
FROM vw_transaction_risk_scoring
GROUP BY isFraud;

-- Finding:
-- Confirmed fraud transactions receive a much higher average risk score than
-- non-fraud transactions. This supports the effectiveness of the scoring logic
-- in separating suspicious transactions from normal activity.


-- ============================================================
-- 7. Risk Score Distribution
-- ============================================================
-- Shows how transactions are distributed across exact risk score
-- values.
--
-- This is useful for checking whether the score is too compressed
-- or whether risk scores meaningfully separate transaction groups.
-- ============================================================

SELECT
    risk_score,
    COUNT(*) AS transaction_count,
    SUM(CAST(isFraud AS INT)) AS actual_fraud_count,
    ROUND(
        100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*),
        4
    ) AS fraud_rate_pct
FROM vw_transaction_risk_scoring
GROUP BY risk_score
ORDER BY risk_score DESC;

-- Finding:
-- Higher risk scores show stronger fraud concentration. This confirms that
-- combining multiple rule-based indicators creates better fraud separation than
-- relying on any single rule alone.


-- ============================================================
-- 8. Risk Category by Transaction Type
-- ============================================================
-- Shows how risk categories are distributed across transaction
-- types.
--
-- This helps confirm whether TRANSFER and CASH_OUT transactions
-- dominate higher-risk categories, which aligns with EDA findings.
-- ============================================================

SELECT
    type,
    risk_category,
    COUNT(*) AS transaction_count,
    SUM(CAST(isFraud AS INT)) AS actual_fraud_count,
    ROUND(
        100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*),
        4
    ) AS fraud_rate_pct
FROM vw_transaction_risk_scoring
GROUP BY type, risk_category
ORDER BY type, fraud_rate_pct DESC;

-- Finding:
-- High Risk transactions are concentrated mainly in TRANSFER and CASH_OUT
-- activity, which aligns with the EDA finding that confirmed fraud appears only
-- in these transaction types.