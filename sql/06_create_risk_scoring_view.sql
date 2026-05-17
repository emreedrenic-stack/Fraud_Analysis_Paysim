-- ============================================================
-- 06 Create Risk Scoring View
-- Project: PaySim Fraud Detection & Risk Analytics
-- Purpose:
-- Combine individual fraud rule flags into a transparent
-- transaction-level risk score and risk category.
--
-- This is not a machine learning model.
-- It is a rule-based fraud analytics scoring framework designed
-- for:
-- - monitoring
-- - investigation prioritization
-- - dashboarding
-- - business explainability
--
-- Weighting logic:
-- Rules with stronger fraud concentration in the rule evaluation
-- receive higher weights. Broader rules that capture many
-- transactions receive lower weights.
-- ============================================================


CREATE OR ALTER VIEW vw_transaction_risk_scoring AS
SELECT
    *,

    -- ========================================================
    -- Risk Score
    -- ========================================================
    -- Updated rule weights based on rule evaluation:
    --
    -- High Risk Hour: strong fraud concentration
    -- Transfer to Zero-Balance Destination: strong fraud concentration
    -- Account Draining: captures most confirmed fraud cases
    -- Very High Amount: useful high-value transaction signal
    -- Balance Draining Ratio: useful but broader supporting signal
    -- Suspicious Type: captures all fraud but is very broad
    -- High Amount: broadest amount-based signal, therefore lowest weight
    -- ========================================================

    (
        suspicious_type_flag * 10
        + high_amount_flag * 5
        + very_high_amount_flag * 20
        + account_draining_flag * 25
        + balance_draining_ratio_flag * 15
        + high_risk_hour_flag * 25
        + transfer_to_zero_balance_dest_flag * 25
    ) AS risk_score,


    -- ========================================================
    -- Risk Category
    -- ========================================================
    -- High Risk:
    -- Transactions with multiple strong fraud indicators.
    --
    -- Medium Risk:
    -- Transactions with some suspicious behavior, but fewer
    -- high-confidence indicators.
    --
    -- Low Risk:
    -- Transactions with limited or no suspicious indicators.
    -- ========================================================

    CASE
        WHEN (
            suspicious_type_flag * 10
            + high_amount_flag * 5
            + very_high_amount_flag * 20
            + account_draining_flag * 25
            + balance_draining_ratio_flag * 15
            + high_risk_hour_flag * 25
            + transfer_to_zero_balance_dest_flag * 25
        ) >= 70 THEN 'High Risk'

        WHEN (
            suspicious_type_flag * 10
            + high_amount_flag * 5
            + very_high_amount_flag * 20
            + account_draining_flag * 25
            + balance_draining_ratio_flag * 15
            + high_risk_hour_flag * 25
            + transfer_to_zero_balance_dest_flag * 25
        ) >= 40 THEN 'Medium Risk'

        ELSE 'Low Risk'
    END AS risk_category

FROM vw_fraud_detection_rules;