# Financial Transaction Fraud Detection & Risk Analytics

![Executive Fraud Overview](images/1st_page.png)

## Project Overview

This project is an end-to-end fraud analytics case study built with **SQL Server** and **Power BI**. It analyzes more than **6.36 million synthetic financial transactions** from the PaySim dataset to identify fraud patterns, engineer explainable fraud rules, build a transparent rule-based risk score, and present the results through a four-page Power BI dashboard.

The goal of this project is not to build a black-box machine learning model. Instead, the focus is on **SQL-based fraud analysis**, **rule engineering**, **risk scoring**, and **investigation prioritization**. This makes the project closer to how a fraud/risk analytics team might use historical labeled data to understand fraud behavior and design review queues.

The final workflow follows this structure:

```text
Raw PaySim transaction data
        ↓
SQL Server import and schema standardization
        ↓
Data validation and exploratory data analysis
        ↓
Fraud rule engineering
        ↓
Rule evaluation: precision, capture, and workload
        ↓
Rule-based risk scoring
        ↓
Power BI reporting views
        ↓
Interactive fraud analytics dashboard
```

---

## Tools Used

- **SQL Server Express** — database storage and SQL analysis
- **Azure Data Studio** — SQL development and query execution
- **Power BI Desktop** — dashboard design and data visualization
- **DAX** — KPI and dashboard measures
- **GitHub** — project documentation and portfolio presentation

---

## Dataset

The project uses the **PaySim synthetic financial transaction dataset**.

Main source file:

```text
PS_20174392719_1491204439457_log.csv
```

The dataset contains simulated mobile money transactions. The `step` column represents simulated time, where **1 step = 1 hour**.

### Main Columns

| Column | Description |
|---|---|
| `step` | Simulated hourly time step. |
| `type` | Transaction type: CASH_IN, CASH_OUT, DEBIT, PAYMENT, or TRANSFER. |
| `amount` | Transaction amount. |
| `nameOrig` | Origin account identifier. |
| `oldbalanceOrg` | Origin account balance before the transaction. |
| `newbalanceOrig` | Origin account balance after the transaction. |
| `nameDest` | Destination account identifier. |
| `oldbalanceDest` | Destination account balance before the transaction. |
| `newbalanceDest` | Destination account balance after the transaction. |
| `isFraud` | Confirmed fraud label. |
| `isFlaggedFraud` | System-generated fraud flag in the original dataset. |

### Dataset Size

| Metric | Value |
|---|---:|
| Total transactions | 6,362,620 |
| Confirmed fraud transactions | 8,213 |
| Overall fraud rate | 0.13% |
| System-flagged fraud transactions | 16 |

The dataset is highly imbalanced, which is realistic for fraud analytics: confirmed fraud represents only a very small share of total activity.

---

## SQL Workflow

The SQL work was organized into sequential scripts. Each script represents one stage of the analytical process.

| File | Purpose |
|---|---|
| `01_schema_standardization.sql` | Standardizes imported column data types after CSV import. |
| `02_data_validation.sql` | Validates row counts, fraud counts, flagged fraud counts, and transaction type distribution. |
| `03_exploratory_analysis.sql` | Performs SQL-based EDA on fraud rate, transaction amount, time patterns, account behavior, and balance movement. |
| `04_create_fraud_rule_view.sql` | Creates transaction-level fraud rule flags based on EDA findings. |
| `05_rule_evaluation.sql` | Evaluates each rule by flagged transaction volume, fraud captured, and fraud rate within flagged transactions. |
| `06_create_risk_scoring_view.sql` | Builds a transparent rule-based risk score and assigns risk categories. |
| `07_risk_model_validation.sql` | Validates the risk scoring model against confirmed fraud labels. |
| `08_powerbi_support_views.sql` | Creates clean reporting views for Power BI. |

---

## 1. Schema Standardization

The raw CSV was imported into SQL Server as:

```sql
dbo.transactions_raw
```

After import, the schema was standardized to make the dataset reliable for analysis.

Key standardization decisions:

- `step` was converted to an integer because it represents hourly simulation steps.
- `amount` and balance columns were converted to decimal numeric types.
- `isFraud` and `isFlaggedFraud` were standardized as binary fields.
- Account identifiers and transaction type were kept as text fields.

This step was important because raw CSV imports can create inconsistent data types, especially for large files. Standardizing the schema made later aggregations, fraud-rate calculations, and Power BI reporting more reliable.

---

## 2. Data Validation

The first SQL validation stage checked whether the import was complete and whether the core fraud labels matched expectations.

Validation queries checked:

- Total row count
- Fraud transaction count
- System-flagged fraud count
- Transaction type distribution
- Fraud distribution by transaction type

### Transaction Type Validation

| Transaction Type | Total Transactions | Fraud Transactions |
|---|---:|---:|
| CASH_OUT | 2,237,500 | 4,116 |
| PAYMENT | 2,151,495 | 0 |
| CASH_IN | 1,399,284 | 0 |
| TRANSFER | 532,909 | 4,097 |
| DEBIT | 41,432 | 0 |

### Main Validation Finding

Confirmed fraud appears only in:

```text
TRANSFER
CASH_OUT
```

This was one of the most important findings in the project. It became the foundation for the first rule flag, `Suspicious Type`, and it also shaped the Power BI dashboard design.

---

## 3. SQL Exploratory Data Analysis

The EDA stage was performed entirely in SQL. The goal was to understand what separates fraudulent transactions from normal activity before building any risk rules.

The EDA focused on:

- Overall fraud rate
- Fraud by transaction type
- Fraud vs non-fraud transaction amounts
- Largest fraud transactions
- Fraud activity over simulated time
- Fraud by hour of day
- Fraud by amount range
- Account-draining behavior
- Repeated origin and destination accounts
- Balance consistency checks

---

### 3.1 Overall Fraud Rate

Fraud is extremely rare in the dataset:

| Metric | Value |
|---|---:|
| Total transactions | 6,362,620 |
| Fraud transactions | 8,213 |
| Overall fraud rate | 0.13% |

### Interpretation

The dataset is highly imbalanced. A simple review strategy would be inefficient because almost all transactions are non-fraud. This supports the need for risk scoring and investigation prioritization rather than reviewing transactions randomly or using a single broad rule.

---

### 3.2 Fraud by Transaction Type

Fraud appears only in `TRANSFER` and `CASH_OUT` transactions.

| Transaction Type | Total Transactions | Fraud Transactions | Interpretation |
|---|---:|---:|---|
| CASH_OUT | 2,237,500 | 4,116 | High fraud relevance by count. |
| TRANSFER | 532,909 | 4,097 | Higher fraud concentration than CASH_OUT. |
| PAYMENT | 2,151,495 | 0 | No confirmed fraud. |
| CASH_IN | 1,399,284 | 0 | No confirmed fraud. |
| DEBIT | 41,432 | 0 | No confirmed fraud. |

### Interpretation

This finding shows that transaction type is a strong initial risk signal. However, transaction type alone is too broad because both `TRANSFER` and `CASH_OUT` include many non-fraud transactions. Therefore, transaction type should be used as a supporting rule, not as the only fraud detection logic.

---

### 3.3 Fraud vs Non-Fraud Transaction Amounts

Fraudulent transactions had a much higher average transaction amount than non-fraudulent transactions.

| Group | Average Transaction Amount |
|---|---:|
| Non-fraud transactions | ~178K |
| Fraud transactions | ~1.47M |

### Interpretation

Transaction amount is a meaningful risk signal. Higher transaction values are more common among fraud cases, especially at very large values. However, amount alone is not enough because high-value non-fraud transactions also exist. This supported the creation of both `High Amount` and `Very High Amount` rule flags.

---

### 3.4 Fraud by Amount Range

Fraud concentration increased in larger amount ranges.

| Amount Range | Fraud Rate |
|---|---:|
| 1M+ | 2.07% |
| 100K-1M | 0.14% |
| 10K-100K | 0.06% |
| Under 1K | 0.05% |
| 1K-10K | 0.02% |

### Interpretation

Large transactions are more fraud-prone than smaller transactions. The `1M+` range has the highest fraud concentration. This justified a stronger `Very High Amount` rule in the risk score.

---

### 3.5 Account Draining Behavior

EDA showed that most confirmed fraud transactions reduce the origin account balance to zero or use most of the origin account balance.

This supported two behavioral rules:

| Rule | Logic |
|---|---|
| Account Draining | Origin account balance becomes zero after the transaction. |
| Balance Draining Ratio | Transaction amount uses at least 90% of the origin account balance. |

### Interpretation

Account-draining behavior is important because it captures the logic of funds being emptied from the sending account. These rules are more behavior-based than simply checking transaction type or transaction amount.

---

### 3.6 Fraud by Hour of Day

Fraud was concentrated during specific simulated hours. The highest-risk window was around hours **3–6**.

Examples from the hourly fraud-rate analysis:

| Hour of Day | Fraud Rate |
|---|---:|
| Hour 5 | ~22.30% |
| Hour 4 | ~22.08% |
| Hour 3 | ~16.24% |
| Hour 6 | ~10.47% |

### Interpretation

The fraud rate by hour measures the percentage of transactions during that hour that were fraud. For example, a fraud rate of 22.08% at hour 4 means that 22.08% of transactions occurring during that simulated hour were confirmed fraud.

This finding supported the `High Risk Hour` rule.

---

### 3.7 Origin and Destination Account Behavior

The EDA also checked whether the same accounts repeatedly appeared in fraud cases.

Findings:

- Fraudulent origin accounts rarely repeated.
- Some destination accounts appeared more than once, but repetition was limited.

### Interpretation

Repeated origin-account behavior was not a strong signal in this dataset. Destination repetition was somewhat informative but not strong enough to become a major scoring component. This helped avoid overengineering rules that were not strongly supported by the data.

---

### 3.8 Balance Consistency Check

A balance consistency check compared expected origin-account movement with the transaction amount:

```text
oldbalanceOrg - newbalanceOrig ≈ amount
```

The check showed that balance inconsistency was more common in non-fraud transactions than confirmed fraud transactions.

### Interpretation

This was an important negative finding. Not every suspicious-looking pattern is useful. Since balance inconsistency did not separate fraud well, it was not heavily weighted in the scoring model.

---

## 4. Fraud Rule Engineering

After the EDA, a SQL view was created to convert fraud patterns into transaction-level rule flags:

```sql
vw_fraud_detection_rules
```

The purpose of this view was to make the fraud logic transparent and reusable.

### Rule Flags Created

| Rule Flag | Business Meaning | SQL Logic Summary |
|---|---|---|
| `suspicious_type_flag` | Transaction is in a fraud-relevant type. | `type IN ('TRANSFER', 'CASH_OUT')` |
| `high_amount_flag` | Transaction value is high. | `amount >= 100000` |
| `very_high_amount_flag` | Transaction value is very high. | `amount >= 1000000` |
| `account_draining_flag` | Origin account is emptied. | `oldbalanceOrg > 0 AND newbalanceOrig = 0` |
| `balance_draining_ratio_flag` | Transaction uses most of origin balance. | `amount >= 90% of oldbalanceOrg` |
| `high_risk_hour_flag` | Transaction occurs in a high-risk time window. | `hour_of_day IN (3, 4, 5, 6)` |
| `transfer_to_zero_balance_dest_flag` | Transfer goes to destination with no previous balance. | `type = 'TRANSFER' AND oldbalanceDest = 0` |

### Why This Matters

The rules are explainable. A reviewer can understand why a transaction received risk points. This is valuable in fraud and risk analytics because explainability matters for investigation, compliance, and business decision-making.

---

## 5. Rule Evaluation

Each rule was evaluated against the confirmed fraud labels. The goal was to understand three things:

1. **Precision** — how concentrated fraud is among transactions flagged by the rule.
2. **Capture** — how many confirmed fraud cases the rule identifies.
3. **Workload** — how many transactions the rule sends for review.

### Rule Evaluation Results

| Rule | Flagged Transactions | Fraud Captured | Fraud Rate Within Flagged |
|---|---:|---:|---:|
| High Amount | 2,837K | 6,506 | 0.23% |
| Suspicious Type | 2,770K | 8,213 | 0.30% |
| Balance Draining Ratio | 2,036K | 8,036 | 0.39% |
| Account Draining | 1,521K | 8,012 | 0.53% |
| Very High Amount | 131K | 2,706 | 2.07% |
| Transfer to Zero-Balance Destination | 65K | 4,092 | 6.28% |
| High Risk Hour | 8K | 1,324 | 15.94% |

### Rule Interpretation

#### High Risk Hour

`High Risk Hour` was the most precise rule, with a fraud rate of approximately **15.94%** among flagged transactions.

This means it flags a small number of transactions, but those transactions are much more likely to be fraud.

#### Suspicious Type

`Suspicious Type` captured all **8,213** confirmed fraud cases because all confirmed fraud appears in `TRANSFER` and `CASH_OUT`.

However, this rule also creates a large workload because it flags millions of transactions. It is useful for capture but too broad to use alone.

#### Balance Draining and Account Draining

Balance-based rules captured most confirmed fraud cases, but they also flagged large numbers of transactions.

These rules are useful because they add behavioral context, but they still need to be combined with other signals to avoid excessive review workload.

#### Transfer to Zero-Balance Destination

This rule had strong precision compared with broader rules. It also explains why many high-risk transactions are concentrated in `TRANSFER` transactions.

### Main Rule Evaluation Finding

No single rule is enough. A useful fraud scoring model must combine rules to balance:

- fraud capture
- precision
- investigation workload

This directly led to the risk scoring model.

---

## 6. Rule-Based Risk Scoring

A second SQL view was created to combine the rule flags into a risk score:

```sql
vw_transaction_risk_scoring
```

The scoring model assigns different weights to each rule. Stronger precision rules and important behavioral rules receive higher weights, while broad rules receive lower weights.

### Risk Score Logic

```sql
risk_score =
      suspicious_type_flag * 10
    + high_amount_flag * 5
    + very_high_amount_flag * 20
    + account_draining_flag * 25
    + balance_draining_ratio_flag * 15
    + high_risk_hour_flag * 25
    + transfer_to_zero_balance_dest_flag * 25
```

### Risk Categories

| Risk Category | Logic |
|---|---|
| High Risk | `risk_score >= 70` |
| Medium Risk | `risk_score >= 40 AND risk_score < 70` |
| Low Risk | `risk_score < 40` |

### Why This Approach Was Used

This model is intentionally transparent. It does not try to hide the logic behind a black-box algorithm. Instead, it creates a practical investigation-prioritization framework where every risk score can be traced back to rule triggers.

---

## 7. Risk Model Validation

The risk scoring model was validated by comparing the assigned risk categories to the known fraud labels.

### Risk Category Performance

| Risk Category | Transactions | Fraud Transactions | Fraud Rate | Average Risk Score |
|---|---:|---:|---:|---:|
| High Risk | 109,768 | 5,749 | 5.24% | 80.88 |
| Medium Risk | 1,413,839 | 2,422 | 0.17% | 50.59 |
| Low Risk | 4,839,013 | 42 | 0.00% | 7.13 |
| Total | 6,362,620 | 8,213 | 0.13% | 18.06 |

### Key Validation Results

| Metric | Result |
|---|---:|
| High Risk share of all transactions | 1.7% |
| Fraud captured in High Risk | 70.00% |
| Fraud captured in Medium + High Risk | 99.49% |
| Fraud cases left in Low Risk | 42 |
| High Risk fraud rate | 5.24% |
| Overall fraud rate | 0.13% |

### Interpretation

The model successfully concentrates confirmed fraud into higher-risk categories.

High Risk transactions represent only **1.7%** of all transactions but capture **70.0%** of confirmed fraud. Medium and High Risk together capture **99.49%** of confirmed fraud, while Low Risk contains only **42** fraud cases.

This means the model is useful for investigation prioritization:

- **High Risk** can be used as an urgent review queue.
- **Medium Risk** can be used as a broader monitoring queue.
- **Low Risk** can be treated as low priority.

---

## 8. Power BI Reporting Views

To support the dashboard, additional SQL views were created for Power BI.

| View | Purpose |
|---|---|
| `vw_powerbi_transactions` | Main transaction-level reporting view with risk score, category, and rule flags. |
| `vw_powerbi_kpi_summary` | Overall KPI summary. |
| `vw_powerbi_risk_category_summary` | Risk category performance metrics. |
| `vw_powerbi_fraud_by_type` | Fraud metrics by transaction type. |
| `vw_powerbi_fraud_by_hour` | Fraud rate and count by hour of day. |
| `vw_powerbi_fraud_by_day` | Daily fraud trend over the simulated month. |
| `vw_powerbi_rule_performance` | Rule-level precision, capture, and workload. |
| `vw_powerbi_risk_score_distribution` | Fraud concentration by risk score. |

This kept the Power BI model cleaner because most business logic was already prepared in SQL.

---

# Power BI Dashboard

The final Power BI dashboard contains four pages.

---

## Page 1 — Executive Fraud Overview

This page provides a high-level summary of the dataset and fraud activity.

![Executive Fraud Overview](images/1st_page.png)

### What This Page Shows

- Total transaction volume
- Confirmed fraud count
- Overall fraud rate
- Fraud amount
- Fraud count by transaction type
- Transaction distribution by risk category
- Daily fraud activity trend
- Fraud rate by risk category

### Main Insights

- The dataset contains **6.36M transactions** and **8,213 confirmed fraud cases**.
- Fraud is rare, with an overall fraud rate of **0.13%**.
- Confirmed fraud appears only in **TRANSFER** and **CASH_OUT** transactions.
- Most transactions are Low Risk, while High Risk is a small investigation segment.

---

## Page 2 — Risk Scoring Performance

This page evaluates whether the rule-based risk score successfully separates suspicious transactions from lower-risk activity.

![Risk Scoring Performance](images/2nd_page.png)

### What This Page Shows

- High Risk transaction count
- High Risk fraud rate
- Low Risk fraud count
- Fraud capture in High Risk
- Fraud capture in Medium + High Risk
- Risk category performance table
- Fraud count and fraud rate by risk category

### Main Insights

- High Risk transactions represent only **1.7%** of all transactions but capture **70.0%** of confirmed fraud.
- The High Risk fraud rate is **5.24%**, around **40x higher** than the overall fraud rate of **0.13%**.
- Medium + High Risk categories capture **99.49%** of confirmed fraud.
- Low Risk contains only **42** fraud cases.

### Why This Page Matters

This page proves that the risk score is useful for prioritization. Instead of reviewing all 6.36M transactions, a fraud team could focus first on the High Risk queue and then monitor Medium Risk.

---

## Page 3 — Fraud Pattern Analysis

This page explains which rules drive the risk model and how each rule performs.

![Fraud Pattern Analysis](images/3rd_page.png)

### What This Page Shows

- Most precise rule
- Highest capture rule
- Highest-risk hour window
- Fraud transaction types
- Rule precision comparison
- Rule workload comparison
- Fraud captured by rule
- Fraud rate by hour of day

### Main Insights

- **High Risk Hour** is the most precise rule, with a **15.94%** fraud rate among flagged transactions.
- **Suspicious Type** is the highest-capture rule, identifying all **8,213** confirmed fraud cases.
- Fraud is concentrated in **TRANSFER** and **CASH_OUT** transactions.
- Rule workload shows that broad rules can flag very large numbers of transactions.
- Combining multiple rules balances precision, fraud capture, and review workload.

### Why This Page Matters

This page shows the reasoning behind the score. It explains why a combined rule-based score is more useful than any individual rule alone.

---

## Page 4 — Transaction Explorer

This page supports transaction-level exploration by combining risk category, transaction type, transaction amount, fraud amount, and risk score.

![Transaction Explorer](images/4th_page.png)

### What This Page Shows

- Selected transaction count
- Selected fraud count
- Average transaction amount
- Average risk score
- Transaction type risk summary
- High Risk transaction workload by type
- Risk category, transaction type, and risk score filters

### Transaction Type Risk Summary

| Transaction Type | Share of Transactions | Share of Fraud Cases | Share of Transaction Amount | Share of Fraud Amount | Fraud Rate | Avg. Risk Score |
|---|---:|---:|---:|---:|---:|---:|
| TRANSFER | 8.38% | 49.88% | 42.41% | 50.32% | 0.77% | 39.59 |
| CASH_OUT | 35.17% | 50.12% | 34.46% | 49.68% | 0.18% | 30.58 |
| CASH_IN | 21.99% | 0.00% | 20.65% | 0.00% | 0.00% | 8.33 |
| PAYMENT | 33.81% | 0.00% | 2.45% | 0.00% | 0.00% | 6.26 |
| DEBIT | 0.65% | 0.00% | 0.02% | 0.00% | 0.00% | 5.65 |

### Main Insights

- TRANSFER creates the largest High Risk investigation workload.
- CASH_OUT and TRANSFER together account for all confirmed fraud cases.
- Confirmed fraud amount is almost evenly split between TRANSFER and CASH_OUT.
- The Risk Score filter helps narrow the review queue from all 6.36M transactions to the most suspicious cases.

---

# Key Business Insights

## 1. Fraud is rare but highly concentrated

The overall fraud rate is only **0.13%**, so fraud investigation requires prioritization. Reviewing transactions without a risk score would be inefficient.

## 2. Fraud occurs only in two transaction types

Confirmed fraud appears only in **TRANSFER** and **CASH_OUT** transactions. This makes transaction type an important first-level signal.

## 3. Risk scoring creates a practical review queue

High Risk transactions represent only **1.7%** of all transactions but capture **70.0%** of confirmed fraud.

## 4. Medium + High Risk captures almost all fraud

Medium and High Risk categories together capture **99.49%** of confirmed fraud, leaving only **42** fraud cases in Low Risk.

## 5. Rule workload matters

Some rules capture many fraud cases but flag millions of transactions. This creates operational workload. A useful fraud model must balance precision, capture, and review volume.

## 6. TRANSFER dominates High Risk workload

TRANSFER transactions create most of the High Risk investigation workload, partly because transfer-specific rules increase their risk scores.

## 7. CASH_OUT and TRANSFER both matter financially

Fraud amount is almost evenly split between **TRANSFER** and **CASH_OUT**, so both transaction types remain important for investigation.

---

# Business Use Case

A fraud operations or risk analytics team could use this type of dashboard to:

- Monitor fraud concentration by transaction type.
- Prioritize High Risk transactions for urgent investigation.
- Use Medium Risk as a broader monitoring queue.
- Understand which rules are precise and which create workload.
- Identify transaction types contributing most to fraud value and review volume.
- Reduce manual review by focusing on higher-risk transaction groups.

---

# Project Structure

```text
Fraud_Analysis_Paysim/
│
├── sql/
│   ├── 01_schema_standardization.sql
│   ├── 02_data_validation.sql
│   ├── 03_exploratory_analysis.sql
│   ├── 04_create_fraud_rule_view.sql
│   ├── 05_rule_evaluation.sql
│   ├── 06_create_risk_scoring_view.sql
│   ├── 07_risk_model_validation.sql
│   └── 08_powerbi_support_views.sql
│
├── powerbi/
│   └── fraud_detection_dashboard.pbix
│
├── images/
│   ├── 1st_page.png
│   ├── 2nd_page.png
│   ├── 3rd_page.png
│   └── 4th_page.png
│
├── data/
│   └── PS_20174392719_1491204439457_log.csv
│
└── README.md
```

---

# Notes and Limitations

- This project uses a synthetic fraud dataset.
- The model is a transparent rule-based scoring framework, not a machine learning model.
- The goal is fraud investigation prioritization, not real-time production fraud blocking.
- Additional CASH_OUT-specific rules could be tested in future iterations to refine High Risk workload distribution.
- Future work could compare this rule-based approach with supervised machine learning models.

---

# Skills Demonstrated

- SQL Server data preparation
- Schema standardization
- Data validation
- SQL exploratory data analysis
- Fraud pattern analysis
- Rule engineering
- Rule evaluation
- Risk scoring logic
- Risk model validation
- Power BI dashboard design
- DAX measures
- Business insight communication
- Fraud/risk analytics storytelling

