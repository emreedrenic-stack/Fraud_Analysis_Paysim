-- ============================================================
-- 05 Rule Evaluation
-- Project: PaySim Fraud Detection & Risk Analytics
-- Purpose:
-- Evaluate each fraud rule created in vw_fraud_detection_rules
-- against the known fraud labels in the PaySim dataset.
--
-- Since the dataset includes confirmed fraud labels, we can test
-- whether each rule captures actual fraud and whether the fraud
-- rate inside each flagged group is higher than the overall fraud
-- rate.
--
-- Important:
-- These rules are not expected to be perfect individually.
-- The goal is to understand which signals are strong enough to
-- include in the final risk scoring model.
-- ============================================================


-- ============================================================
-- 1. Preview Rule-Based View
-- ============================================================
-- Quick inspection of transaction-level fraud flags.
-- ============================================================

SELECT TOP 20
    step,
    hour_of_day,
    simulated_day,
    type,
    amount,
    nameOrig,
    nameDest,
    isFraud,
    isFlaggedFraud,
    suspicious_type_flag,
    high_amount_flag,
    very_high_amount_flag,
    account_draining_flag,
    balance_draining_ratio_flag,
    high_risk_hour_flag,
    transfer_to_zero_balance_dest_flag
FROM vw_fraud_detection_rules;



-- ============================================================
-- 2. Rule Flag Distribution
-- ============================================================
-- Shows how many transactions are flagged by each rule.
--
-- This helps identify whether a rule is:
-- - too broad, flagging too many transactions
-- - too narrow, flagging very few transactions
-- - useful as a standalone or supporting signal
-- ============================================================

SELECT
    SUM(suspicious_type_flag) AS suspicious_type_count,
    SUM(high_amount_flag) AS high_amount_count,
    SUM(very_high_amount_flag) AS very_high_amount_count,
    SUM(account_draining_flag) AS account_draining_count,
    SUM(balance_draining_ratio_flag) AS balance_draining_ratio_count,
    SUM(high_risk_hour_flag) AS high_risk_hour_count,
    SUM(transfer_to_zero_balance_dest_flag) AS transfer_to_zero_balance_dest_count
FROM vw_fraud_detection_rules;

-- Finding:
-- Some rules are broad and flag a large number of transactions, especially
-- Suspicious Type and High Amount. These rules are useful as supporting signals
-- but should not receive the highest weights in the final risk score.
--
-- More concentrated rules, such as High Risk Hour and Transfer To Zero Balance
-- Destination, are stronger precision-oriented signals and should receive
-- higher weights.


-- ============================================================
-- 3. Rule Performance Against Confirmed Fraud Labels
-- ============================================================
-- For each rule, this query calculates:
-- - number of flagged transactions
-- - number of confirmed fraud cases captured
-- - fraud rate within the flagged group
--
-- A useful rule should generally have a fraud rate meaningfully
-- above the dataset's overall fraud rate.
-- ============================================================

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
WHERE transfer_to_zero_balance_dest_flag = 1

ORDER BY fraud_rate_within_flagged_pct DESC;

-- Finding:
-- All individual rules produce a fraud rate above the overall dataset baseline
-- fraud rate of approximately 0.13%, meaning each rule adds some fraud signal.
--
-- However, rule strength varies significantly:
-- - High Risk Hour has the strongest fraud concentration at approximately 15.94%.
-- - Transfer To Zero Balance Destination is also strong at approximately 6.28%.
-- - Very High Amount is useful as a supporting signal at approximately 2.07%.
-- - Account Draining captures most confirmed fraud cases but also flags many
--   non-fraud transactions, so it is strong for recall but weaker for precision.
-- - Suspicious Type captures all confirmed fraud cases, but it is very broad
--   because it flags all TRANSFER and CASH_OUT transactions.
--
-- These results justify using a weighted risk scoring model rather than relying
-- on any single rule alone.