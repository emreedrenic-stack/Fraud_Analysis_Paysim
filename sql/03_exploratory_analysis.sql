-- ============================================================
-- 03 Exploratory Data Analysis
-- Project: PaySim Fraud Detection & Risk Analytics
-- Purpose:
-- Explore transaction behavior, fraud distribution, amount
-- patterns, time-based activity, and account-level signals
-- before building rule-based fraud detection logic.
-- ============================================================


-- ============================================================
-- 1. Overall Fraud Rate
-- ============================================================
-- Calculates the total number of transactions, confirmed fraud
-- transactions, and the overall fraud rate.
--
-- This establishes the baseline fraud rate of the dataset and
-- shows whether the dataset is class-imbalanced.
-- ============================================================

SELECT 
    COUNT(*) AS total_transactions,
    SUM(CAST(isFraud AS INT)) AS fraud_transactions,
    ROUND(
        100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*),
        4
    ) AS fraud_rate_pct
FROM transactions_raw;

-- Finding:
-- Fraud represents a very small share of total transactions.
-- This confirms that the dataset is highly imbalanced, which is common
-- in fraud detection problems. Fraud analysis should therefore focus on
-- identifying high-risk patterns rather than broad transaction filtering.



-- ============================================================
-- 2. Fraud Distribution by Transaction Type
-- ============================================================
-- Compares fraud activity across transaction types.
--
-- This helps identify which transaction categories are most
-- associated with confirmed fraud and whether some transaction
-- types can be considered higher-risk.
-- ============================================================

SELECT
    type,
    COUNT(*) AS total_transactions,
    SUM(CAST(isFraud AS INT)) AS fraud_transactions,
    ROUND(
        100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*),
        4
    ) AS fraud_rate_pct,
    SUM(amount) AS total_transaction_amount,
    SUM(CASE WHEN isFraud = 1 THEN amount ELSE 0 END) AS fraud_amount
FROM transactions_raw
GROUP BY type
ORDER BY fraud_transactions DESC;

-- Finding:
-- Confirmed fraud appears only in TRANSFER and CASH_OUT transactions.
-- This makes transaction type one of the strongest initial indicators
-- for rule-based fraud detection in this dataset.



-- ============================================================
-- 3. Fraud vs Non-Fraud Amount Analysis
-- ============================================================
-- Compares transaction value statistics between fraudulent and
-- non-fraudulent transactions.
--
-- This helps determine whether transaction amount is a useful
-- indicator for fraud detection.
-- ============================================================

SELECT
    isFraud,
    COUNT(*) AS transaction_count,
    AVG(amount) AS avg_transaction_amount,
    MIN(amount) AS min_transaction_amount,
    MAX(amount) AS max_transaction_amount,
    SUM(amount) AS total_transaction_amount
FROM transactions_raw
GROUP BY isFraud;

-- Finding:
-- Fraudulent transactions have a much higher average transaction amount
-- than non-fraudulent transactions. This suggests that transaction size
-- can be used as an important fraud risk signal.



-- ============================================================
-- 4. Largest Confirmed Fraud Transactions
-- ============================================================
-- Displays the highest-value confirmed fraud transactions.
--
-- This is useful for manually inspecting extreme fraud cases
-- and understanding whether large transaction values are common
-- among fraud records.
-- ============================================================

SELECT TOP 20
    step,
    type,
    amount,
    nameOrig,
    nameDest,
    oldbalanceOrg,
    newbalanceOrig,
    isFraud
FROM transactions_raw
WHERE isFraud = 1
ORDER BY amount DESC;

-- Finding:
-- The largest confirmed fraud transactions are concentrated at very high
-- transaction values. These records support the use of high-value transaction
-- thresholds in the fraud detection logic.



-- ============================================================
-- 5. Fraud Activity Over Simulated Time
-- ============================================================
-- Aggregates fraud activity by PaySim step.
--
-- In PaySim, the step column represents simulated time in hours:
-- 1 step = 1 simulated hour.
--
-- This query supports time-series analysis and later dashboard
-- visuals showing fraud trends across the simulation period.
-- ============================================================

SELECT
    step,
    COUNT(*) AS total_transactions,
    SUM(CAST(isFraud AS INT)) AS fraud_transactions,
    SUM(CASE WHEN isFraud = 1 THEN amount ELSE 0 END) AS fraud_amount
FROM transactions_raw
GROUP BY step
ORDER BY step;

-- Finding:
-- Fraud activity varies across the simulated timeline. This makes step-level
-- analysis useful for identifying fraud spikes and building time-based
-- monitoring visuals in Power BI.



-- ============================================================
-- 6. Average Transaction Amount by Type
-- ============================================================
-- Calculates transaction amount statistics for each transaction
-- type.
--
-- This helps compare normal transaction behavior across payment
-- categories and supports later threshold-based fraud rules.
-- ============================================================

SELECT
    type,
    AVG(amount) AS avg_transaction_amount,
    MIN(amount) AS min_transaction_amount,
    MAX(amount) AS max_transaction_amount
FROM transactions_raw
GROUP BY type
ORDER BY avg_transaction_amount DESC;

-- Finding:
-- Transaction amount behavior differs significantly by transaction type.
-- This supports treating transaction type and amount together when building
-- fraud rules instead of using one global threshold for all transactions.



-- ============================================================
-- 7. Account Draining Fraud Pattern
-- ============================================================
-- Counts confirmed fraud transactions where the origin account
-- balance becomes zero after the transaction.
--
-- This tests whether account draining is a strong fraud pattern
-- in the dataset.
-- ============================================================

SELECT
    COUNT(*) AS draining_transactions
FROM transactions_raw
WHERE isFraud = 1
  AND newbalanceOrig = 0;

-- Finding:
-- Most confirmed fraud transactions leave the origin account balance at zero.
-- This makes account draining one of the strongest fraud indicators in the
-- dataset and a key rule for the risk scoring model.



-- ============================================================
-- 8. Fraud Rate by Transaction Size
-- ============================================================
-- Groups transactions into amount ranges and calculates the fraud
-- rate within each range.
--
-- This helps identify whether fraud becomes more concentrated as
-- transaction size increases.
-- ============================================================

SELECT
    CASE
        WHEN amount < 1000 THEN 'Under 1K'
        WHEN amount < 10000 THEN '1K-10K'
        WHEN amount < 100000 THEN '10K-100K'
        WHEN amount < 1000000 THEN '100K-1M'
        ELSE '1M+'
    END AS amount_range,

    COUNT(*) AS transaction_count,
    SUM(CAST(isFraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*),
        4
    ) AS fraud_rate_pct

FROM transactions_raw
GROUP BY
    CASE
        WHEN amount < 1000 THEN 'Under 1K'
        WHEN amount < 10000 THEN '1K-10K'
        WHEN amount < 100000 THEN '10K-100K'
        WHEN amount < 1000000 THEN '100K-1M'
        ELSE '1M+'
    END
ORDER BY fraud_rate_pct DESC;

-- Finding:
-- Larger transaction ranges show higher fraud concentration.
-- This confirms that transaction amount is not only different on average,
-- but also useful as a risk segmentation variable.



-- ============================================================
-- 9. Fraud Activity by Hour of Day
-- ============================================================
-- Converts the PaySim step column into a simulated hour of day
-- using step % 24.
--
-- This helps detect whether fraud is concentrated during specific
-- simulated hours, which can support time-based risk rules.
-- ============================================================

SELECT
    step % 24 AS hour_of_day,
    COUNT(*) AS total_transactions,
    SUM(CAST(isFraud AS INT)) AS fraud_transactions,
    
    ROUND(
        100.0 * SUM(CAST(isFraud AS INT)) / COUNT(*),
        4
    ) AS fraud_rate_pct

FROM transactions_raw
GROUP BY step % 24
ORDER BY fraud_rate_pct DESC;

-- Finding:
-- Fraud is concentrated in specific simulated hours, especially during
-- the highest-risk hour windows identified in the results. This supports
-- adding a time-based risk indicator to the fraud scoring logic.



-- ============================================================
-- 10. Top Fraudulent Origin Accounts
-- ============================================================
-- Identifies origin accounts involved in confirmed fraud.
--
-- This checks whether the same sending accounts appear repeatedly
-- in fraud cases or whether fraud is mostly one-time account
-- activity.
-- ============================================================

SELECT TOP 20
    nameOrig,
    COUNT(*) AS fraud_transaction_count,
    SUM(amount) AS fraud_amount,
    AVG(amount) AS avg_fraud_amount
FROM transactions_raw
WHERE isFraud = 1
GROUP BY nameOrig
ORDER BY fraud_transaction_count DESC;

-- Finding:
-- Fraudulent origin accounts rarely repeat across multiple confirmed fraud
-- transactions. Therefore, repeated origin-account activity is not a strong
-- fraud signal in this dataset.



-- ============================================================
-- 11. Top Fraudulent Destination Accounts
-- ============================================================
-- Identifies destination accounts that received confirmed fraud
-- transactions.
--
-- This checks whether fraudulent funds concentrate in repeated
-- receiving accounts, which may indicate possible mule-account
-- behavior or short transaction chains.
-- ============================================================

SELECT TOP 20
    nameDest,
    COUNT(*) AS fraud_received_count,
    SUM(amount) AS fraud_received_amount
FROM transactions_raw
WHERE isFraud = 1
GROUP BY nameDest
ORDER BY fraud_received_count DESC;

-- Finding:
-- Some fraudulent destination accounts appear more than once, but the
-- repetition is limited. This suggests that destination-account repetition
-- is somewhat informative, but not one of the strongest fraud signals in
-- this specific dataset.



-- ============================================================
-- 12. Balance Consistency Check
-- ============================================================
-- Tests whether the origin account balance movement matches the
-- transaction amount:
--
-- expected movement = oldbalanceOrg - newbalanceOrig
--
-- If the difference between expected movement and transaction
-- amount is greater than 1, the transaction is treated as balance
-- inconsistent.
--
-- This helps evaluate whether balance inconsistency is a useful
-- fraud signal in this dataset.
-- ============================================================

SELECT
    isFraud,
    COUNT(*) AS transaction_count
FROM transactions_raw
WHERE ABS((oldbalanceOrg - newbalanceOrig) - amount) > 1
GROUP BY isFraud;

-- Finding:
-- Balance inconsistency appears much more frequently in non-fraud transactions
-- than in confirmed fraud transactions. Therefore, this pattern is not a strong
-- fraud indicator for this dataset and should not be heavily weighted in the
-- risk scoring model.