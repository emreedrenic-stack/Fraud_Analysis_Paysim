-- =========================================
-- Row Count Validation
-- =========================================

SELECT COUNT(*) AS total_rows
FROM transactions_raw;


-- =========================================
-- Preview Imported Data
-- =========================================

SELECT TOP 10 *
FROM transactions_raw;


-- =========================================
-- Schema Validation
-- =========================================

EXEC sp_help 'transactions_raw';


-- =========================================
-- Fraud Distribution Validation
-- =========================================

SELECT 
    COUNT(*) AS total_transactions,
    SUM(CAST(isFraud AS INT)) AS fraud_transactions,
    SUM(CAST(isFlaggedFraud AS INT)) AS flagged_fraud_transactions
FROM transactions_raw;


-- =========================================
-- Transaction Type Validation
-- =========================================

SELECT 
    type,
    COUNT(*) AS transaction_count,
    SUM(CAST(isFraud AS INT)) AS fraud_count
FROM transactions_raw
GROUP BY type
ORDER BY transaction_count DESC;