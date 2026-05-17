ALTER TABLE transactions_raw
ALTER COLUMN step INT NOT NULL;

ALTER TABLE transactions_raw
ALTER COLUMN type VARCHAR(20) NOT NULL;

ALTER TABLE transactions_raw
ALTER COLUMN amount DECIMAL(18,2) NOT NULL;

ALTER TABLE transactions_raw
ALTER COLUMN nameOrig VARCHAR(50) NOT NULL;

ALTER TABLE transactions_raw
ALTER COLUMN oldbalanceOrg DECIMAL(18,2) NOT NULL;

ALTER TABLE transactions_raw
ALTER COLUMN newbalanceOrig DECIMAL(18,2) NOT NULL;

ALTER TABLE transactions_raw
ALTER COLUMN nameDest VARCHAR(50) NOT NULL;

ALTER TABLE transactions_raw
ALTER COLUMN oldbalanceDest DECIMAL(18,2) NOT NULL;

ALTER TABLE transactions_raw
ALTER COLUMN newbalanceDest DECIMAL(18,2) NOT NULL;

ALTER TABLE transactions_raw
ALTER COLUMN isFraud BIT NOT NULL;

ALTER TABLE transactions_raw
ALTER COLUMN isFlaggedFraud BIT NOT NULL;