-- ============================================================
-- 04 Create Fraud Rule View
-- Project: PaySim Fraud Detection & Risk Analytics
-- Purpose:
-- Create a transaction-level fraud rule view using patterns
-- discovered during exploratory data analysis.
--
-- This view does not classify fraud by itself. Instead, it
-- creates transparent rule-based indicators that can later be
-- combined into a risk scoring model.
--
-- Key EDA findings used:
-- - Fraud appears only in TRANSFER and CASH_OUT transactions
-- - Fraud transactions tend to be higher-value
-- - Large transactions show higher fraud concentration
-- - Most fraud cases drain the origin account balance
-- - Fraud activity is concentrated in specific simulated hours
-- ============================================================


CREATE OR ALTER VIEW vw_fraud_detection_rules AS
SELECT
    step,

    -- PaySim uses simulated time steps.
    -- 1 step = 1 simulated hour.
    step % 24 AS hour_of_day,
    (step / 24) + 1 AS simulated_day,

    type,
    amount,
    nameOrig,
    oldbalanceOrg,
    newbalanceOrig,
    nameDest,
    oldbalanceDest,
    newbalanceDest,
    isFraud,
    isFlaggedFraud,


    -- ========================================================
    -- Rule 1: Suspicious Transaction Type
    -- ========================================================
    -- EDA showed that confirmed fraud appears only in TRANSFER
    -- and CASH_OUT transactions. This rule identifies transaction
    -- types that are relevant for fraud monitoring.
    -- ========================================================

    CASE
        WHEN type IN ('TRANSFER', 'CASH_OUT') THEN 1
        ELSE 0
    END AS suspicious_type_flag,


    -- ========================================================
    -- Rule 2: High-Value Transaction
    -- ========================================================
    -- Fraudulent transactions had a much higher average amount
    -- than non-fraud transactions. This rule flags transactions
    -- above a moderate high-value threshold.
    -- ========================================================

    CASE
        WHEN amount >= 100000 THEN 1
        ELSE 0
    END AS high_amount_flag,


    -- ========================================================
    -- Rule 3: Very High-Value Transaction
    -- ========================================================
    -- EDA showed that 1M+ transactions had noticeably higher
    -- fraud concentration. This rule captures extreme values.
    -- ========================================================

    CASE
        WHEN amount >= 1000000 THEN 1
        ELSE 0
    END AS very_high_amount_flag,


    -- ========================================================
    -- Rule 4: Origin Account Drained
    -- ========================================================
    -- Most confirmed fraud cases leave the origin account balance
    -- at zero after the transaction. This is one of the strongest
    -- fraud indicators in this dataset.
    -- ========================================================

    CASE
        WHEN oldbalanceOrg > 0
         AND newbalanceOrig = 0
        THEN 1
        ELSE 0
    END AS account_draining_flag,


    -- ========================================================
    -- Rule 5: Balance Draining Ratio
    -- ========================================================
    -- This rule captures transactions that remove at least 90%
    -- of the origin account's previous balance.
    --
    -- It is slightly broader than account_draining_flag because
    -- it also captures near-draining behavior.
    -- ========================================================

    CASE
        WHEN oldbalanceOrg > 0
         AND amount >= oldbalanceOrg * 0.90
        THEN 1
        ELSE 0
    END AS balance_draining_ratio_flag,


    -- ========================================================
    -- Rule 6: High-Risk Simulated Hour
    -- ========================================================
    -- EDA showed that fraud rates were concentrated in specific
    -- simulated hours. This rule adds a time-based risk signal.
    -- ========================================================

    CASE
        WHEN step % 24 IN (3, 4, 5, 6)
        THEN 1
        ELSE 0
    END AS high_risk_hour_flag,


    -- ========================================================
    -- Rule 7: Transfer to Zero-Balance Destination
    -- ========================================================
    -- Potentially suspicious because fraud transfer destinations
    -- may be newly used, empty, or temporary receiving accounts.
    --
    -- This is a weaker supporting signal and should not be used
    -- alone to classify fraud.
    -- ========================================================

    CASE
        WHEN type = 'TRANSFER'
         AND oldbalanceDest = 0
        THEN 1
        ELSE 0
    END AS transfer_to_zero_balance_dest_flag

FROM transactions_raw;
