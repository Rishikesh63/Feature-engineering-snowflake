-- =============================================
-- STEP 1: CREATE DATABASE AND SCHEMA
-- =============================================

-- Create a database for our project
CREATE DATABASE IF NOT EXISTS FEATURE_ENGINEERING_DB;

-- Use the database
USE DATABASE FEATURE_ENGINEERING_DB;

-- Create a schema (like a folder inside the database)
CREATE SCHEMA IF NOT EXISTS ML_FEATURES;

-- Use the schema
USE SCHEMA ML_FEATURES;

-- =============================================
-- STEP 2: CREATE SAMPLE DATA TABLE
-- =============================================

-- Create a table to store customer transactions
CREATE OR REPLACE TABLE CUSTOMER_TRANSACTIONS (
    CUSTOMER_ID INT,
    TRANSACTION_DATE DATE,
    TRANSACTION_AMOUNT DECIMAL(10,2),
    PRODUCT_CATEGORY STRING,
    PAYMENT_METHOD STRING,
    CUSTOMER_AGE INT,
    CUSTOMER_REGION STRING,
    LOAD_TIMESTAMP TIMESTAMP_LTZ DEFAULT CURRENT_TIMESTAMP()
);

-- =============================================
-- STEP 3: INSERT SAMPLE DATA
-- =============================================

-- Insert sample customer transaction data
INSERT INTO CUSTOMER_TRANSACTIONS (CUSTOMER_ID, TRANSACTION_DATE, TRANSACTION_AMOUNT, PRODUCT_CATEGORY, PAYMENT_METHOD, CUSTOMER_AGE, CUSTOMER_REGION) VALUES
(1, '2024-01-15', 150.00, 'Electronics', 'Credit Card', 35, 'North'),
(1, '2024-01-20', 75.50, 'Clothing', 'Debit Card', 35, 'North'),
(1, '2024-02-05', 200.00, 'Electronics', 'Credit Card', 35, 'North'),
(2, '2024-01-18', 300.00, 'Electronics', 'Credit Card', 28, 'South'),
(2, '2024-02-10', 45.00, 'Books', 'PayPal', 28, 'South'),
(3, '2024-01-22', 120.00, 'Clothing', 'Debit Card', 42, 'East'),
(3, '2024-02-15', 85.00, 'Clothing', 'Credit Card', 42, 'East'),
(4, '2024-01-30', 500.00, 'Electronics', 'Credit Card', 35, 'West'),
(4, '2024-02-18', 75.00, 'Books', 'Debit Card', 35, 'West'),
(5, '2024-02-01', 25.00, 'Books', 'PayPal', 29, 'North'),
(6, '2024-01-25', 180.00, 'Electronics', 'Credit Card', 31, 'South'),
(6, '2024-02-12', 95.00, 'Clothing', 'Debit Card', 31, 'South'),
(7, '2024-01-10', 60.00, 'Books', 'Credit Card', 45, 'East'),
(7, '2024-01-25', 140.00, 'Electronics', 'Debit Card', 45, 'East'),
(7, '2024-02-20', 90.00, 'Clothing', 'Credit Card', 45, 'East');

-- =============================================
-- STEP 4: VERIFY THE DATA
-- =============================================

-- Check if data was inserted correctly
SELECT * FROM CUSTOMER_TRANSACTIONS ORDER BY CUSTOMER_ID, TRANSACTION_DATE;

-- =============================================
-- STEP 5: DATA QUALITY CHECKS
-- =============================================

-- Create data quality monitoring table
CREATE OR REPLACE TABLE DATA_QUALITY_CHECKS AS
SELECT 
    'TRANSACTION_AMOUNT' AS CHECK_NAME,
    COUNT(*) AS TOTAL_RECORDS,
    SUM(CASE WHEN TRANSACTION_AMOUNT IS NULL THEN 1 ELSE 0 END) AS NULL_COUNT,
    SUM(CASE WHEN TRANSACTION_AMOUNT <= 0 THEN 1 ELSE 0 END) AS INVALID_AMOUNT_COUNT,
    MIN(TRANSACTION_AMOUNT) AS MIN_AMOUNT,
    MAX(TRANSACTION_AMOUNT) AS MAX_AMOUNT
FROM CUSTOMER_TRANSACTIONS
UNION ALL
SELECT 
    'CUSTOMER_AGE',
    COUNT(*),
    SUM(CASE WHEN CUSTOMER_AGE IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN CUSTOMER_AGE < 18 OR CUSTOMER_AGE > 100 THEN 1 ELSE 0 END),
    MIN(CUSTOMER_AGE),
    MAX(CUSTOMER_AGE)
FROM CUSTOMER_TRANSACTIONS;

-- View data quality results
SELECT * FROM DATA_QUALITY_CHECKS;

-- =============================================
-- STEP 6: FEATURE ENGINEERING - CREATE FEATURES
-- =============================================

-- Create a new table with engineered features
CREATE OR REPLACE TABLE CUSTOMER_FEATURES AS
SELECT 
    CUSTOMER_ID,
    
    -- 1. Basic Aggregation Features
    COUNT(*) AS TOTAL_TRANSACTIONS,
    AVG(TRANSACTION_AMOUNT) AS AVG_TRANSACTION_AMOUNT,
    SUM(TRANSACTION_AMOUNT) AS TOTAL_SPENT,
    MAX(TRANSACTION_AMOUNT) AS MAX_TRANSACTION,
    MIN(TRANSACTION_AMOUNT) AS MIN_TRANSACTION,
    STDDEV(TRANSACTION_AMOUNT) AS STD_TRANSACTION_AMOUNT,
    
    -- 2. Time-Based Features
    DATEDIFF('day', MIN(TRANSACTION_DATE), MAX(TRANSACTION_DATE)) AS CUSTOMER_LIFESPAN_DAYS,
    MAX(TRANSACTION_DATE) AS LAST_TRANSACTION_DATE,
    MIN(TRANSACTION_DATE) AS FIRST_TRANSACTION_DATE,
    
    -- 3. Payment Method Features (One-Hot Encoding)
    SUM(CASE WHEN PAYMENT_METHOD = 'Credit Card' THEN 1 ELSE 0 END) AS CREDIT_CARD_COUNT,
    SUM(CASE WHEN PAYMENT_METHOD = 'Debit Card' THEN 1 ELSE 0 END) AS DEBIT_CARD_COUNT,
    SUM(CASE WHEN PAYMENT_METHOD = 'PayPal' THEN 1 ELSE 0 END) AS PAYPAL_COUNT,
    
    -- Payment method percentages
    CREDIT_CARD_COUNT / TOTAL_TRANSACTIONS AS CREDIT_CARD_PERCENTAGE,
    DEBIT_CARD_COUNT / TOTAL_TRANSACTIONS AS DEBIT_CARD_PERCENTAGE,
    PAYPAL_COUNT / TOTAL_TRANSACTIONS AS PAYPAL_PERCENTAGE,
    
    -- 4. Product Category Features
    SUM(CASE WHEN PRODUCT_CATEGORY = 'Electronics' THEN 1 ELSE 0 END) AS ELECTRONICS_PURCHASES,
    SUM(CASE WHEN PRODUCT_CATEGORY = 'Clothing' THEN 1 ELSE 0 END) AS CLOTHING_PURCHASES,
    SUM(CASE WHEN PRODUCT_CATEGORY = 'Books' THEN 1 ELSE 0 END) AS BOOKS_PURCHASES,
    
    -- Category percentages
    ELECTRONICS_PURCHASES / TOTAL_TRANSACTIONS AS ELECTRONICS_PERCENTAGE,
    CLOTHING_PURCHASES / TOTAL_TRANSACTIONS AS CLOTHING_PERCENTAGE,
    BOOKS_PURCHASES / TOTAL_TRANSACTIONS AS BOOKS_PERCENTAGE,
    
    -- 5. Customer Demographics
    MAX(CUSTOMER_AGE) AS CUSTOMER_AGE,
    MAX(CUSTOMER_REGION) AS CUSTOMER_REGION,
    
    -- 6. Behavioral Features
    COUNT(DISTINCT PRODUCT_CATEGORY) AS UNIQUE_CATEGORIES_PURCHASED,
    COUNT(DISTINCT PAYMENT_METHOD) AS UNIQUE_PAYMENT_METHODS,
    
    -- 7. Advanced Statistical Features
    TOTAL_SPENT / NULLIF(CUSTOMER_LIFESPAN_DAYS, 0) AS DAILY_SPENDING_RATE,
    MAX_TRANSACTION - MIN_TRANSACTION AS TRANSACTION_RANGE,
    
    -- 8. Feature Version and Timestamp
    CURRENT_TIMESTAMP() AS FEATURE_CREATION_TIMESTAMP,
    'v1.0' AS FEATURE_VERSION

FROM CUSTOMER_TRANSACTIONS
GROUP BY CUSTOMER_ID;

-- =============================================
-- STEP 7: VIEW THE ENGINEERED FEATURES
-- =============================================

-- Check our feature engineering results
SELECT * FROM CUSTOMER_FEATURES ORDER BY CUSTOMER_ID;

-- =============================================
-- STEP 8: CREATE ENHANCED FEATURES
-- =============================================

-- Add more advanced features
CREATE OR REPLACE TABLE ENHANCED_CUSTOMER_FEATURES AS
SELECT 
    *,
    
    -- Recency Feature (days since last transaction)
    DATEDIFF('day', LAST_TRANSACTION_DATE, CURRENT_DATE()) AS DAYS_SINCE_LAST_TRANSACTION,
    
    -- Customer Segmentation Features
    CASE 
        WHEN TOTAL_TRANSACTIONS >= 3 THEN 'High_Frequency'
        WHEN TOTAL_TRANSACTIONS = 2 THEN 'Medium_Frequency' 
        ELSE 'Low_Frequency'
    END AS FREQUENCY_SEGMENT,
    
    CASE
        WHEN TOTAL_SPENT >= 400 THEN 'High_Spender'
        WHEN TOTAL_SPENT >= 150 THEN 'Medium_Spender'
        ELSE 'Low_Spender'
    END AS SPENDING_SEGMENT,
    
    -- Age Group Feature
    CASE
        WHEN CUSTOMER_AGE < 30 THEN 'Young'
        WHEN CUSTOMER_AGE BETWEEN 30 AND 40 THEN 'Adult'
        ELSE 'Senior'
    END AS AGE_GROUP,
    
    -- Behavioral Segments
    CASE
        WHEN ELECTRONICS_PERCENTAGE > 0.6 THEN 'Electronics_Enthusiast'
        WHEN CLOTHING_PERCENTAGE > 0.6 THEN 'Fashion_Shopper'
        WHEN BOOKS_PERCENTAGE > 0.6 THEN 'Book_Lover'
        ELSE 'Mixed_Shopper'
    END AS SHOPPING_PREFERENCE,
    
    -- Payment Preference
    CASE
        WHEN CREDIT_CARD_PERCENTAGE > 0.7 THEN 'Credit_Card_Preferred'
        WHEN DEBIT_CARD_PERCENTAGE > 0.7 THEN 'Debit_Card_Preferred'
        WHEN PAYPAL_PERCENTAGE > 0.7 THEN 'PayPal_Preferred'
        ELSE 'Mixed_Payment'
    END AS PAYMENT_PREFERENCE,
    
    -- Create target variable for machine learning
    CASE WHEN TOTAL_SPENT > 300 THEN 1 ELSE 0 END AS IS_HIGH_VALUE_CUSTOMER,
    
    -- Additional target variables
    CASE WHEN DAYS_SINCE_LAST_TRANSACTION > 30 THEN 1 ELSE 0 END AS IS_CHURN_RISK,
    CASE WHEN TOTAL_TRANSACTIONS >= 3 THEN 1 ELSE 0 END AS IS_FREQUENT_CUSTOMER

FROM CUSTOMER_FEATURES;

-- =============================================
-- STEP 9: VIEW ENHANCED FEATURES
-- =============================================

SELECT * FROM ENHANCED_CUSTOMER_FEATURES ORDER BY TOTAL_SPENT DESC;

-- =============================================
-- STEP 10: CREATE FEATURE STORE
-- =============================================

-- Create a feature store registry table
CREATE OR REPLACE TABLE FEATURE_STORE_REGISTRY (
    FEATURE_SET_NAME STRING,
    FEATURE_NAME STRING,
    FEATURE_DESCRIPTION STRING,
    DATA_TYPE STRING,
    FEATURE_VERSION STRING,
    CREATED_TIMESTAMP TIMESTAMP_LTZ,
    ENTITY_TYPE STRING,
    IS_ACTIVE BOOLEAN
);

-- =============================================
-- STEP 11: REGISTER FEATURES IN FEATURE STORE
-- =============================================

-- Register all our engineered features
INSERT INTO FEATURE_STORE_REGISTRY VALUES
('CUSTOMER_PROFILE', 'TOTAL_TRANSACTIONS', 'Total number of transactions per customer', 'INTEGER', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_PROFILE', 'TOTAL_SPENT', 'Total amount spent by customer', 'DECIMAL', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_PROFILE', 'AVG_TRANSACTION_AMOUNT', 'Average transaction amount', 'DECIMAL', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_PROFILE', 'CUSTOMER_LIFESPAN_DAYS', 'Days between first and last transaction', 'INTEGER', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_PROFILE', 'DAYS_SINCE_LAST_TRANSACTION', 'Days since last transaction', 'INTEGER', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_BEHAVIOR', 'ELECTRONICS_PURCHASES', 'Number of electronics purchases', 'INTEGER', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_BEHAVIOR', 'FREQUENCY_SEGMENT', 'Transaction frequency segment', 'STRING', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_BEHAVIOR', 'SPENDING_SEGMENT', 'Spending behavior segment', 'STRING', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_BEHAVIOR', 'SHOPPING_PREFERENCE', 'Customer shopping preference based on categories', 'STRING', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_DEMOGRAPHICS', 'CUSTOMER_AGE', 'Customer age', 'INTEGER', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_DEMOGRAPHICS', 'AGE_GROUP', 'Customer age group', 'STRING', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_DEMOGRAPHICS', 'CUSTOMER_REGION', 'Customer geographic region', 'STRING', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_TARGETS', 'IS_HIGH_VALUE_CUSTOMER', 'Binary indicator for high value customers', 'INTEGER', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_TARGETS', 'IS_CHURN_RISK', 'Binary indicator for churn risk', 'INTEGER', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE),
('CUSTOMER_TARGETS', 'IS_FREQUENT_CUSTOMER', 'Binary indicator for frequent customers', 'INTEGER', 'v1.0', CURRENT_TIMESTAMP(), 'CUSTOMER', TRUE);

-- =============================================
-- STEP 12: VIEW FEATURE STORE
-- =============================================

-- Check our feature store registry
SELECT * FROM FEATURE_STORE_REGISTRY;

-- =============================================
-- STEP 13: CREATE FEATURE VIEW FOR ML MODELS
-- =============================================

-- Create a view that ML models can use to get features
CREATE OR REPLACE VIEW CUSTOMER_FEATURE_VIEW AS
SELECT 
    CUSTOMER_ID,
    TOTAL_TRANSACTIONS,
    TOTAL_SPENT,
    AVG_TRANSACTION_AMOUNT,
    STD_TRANSACTION_AMOUNT,
    CUSTOMER_LIFESPAN_DAYS,
    DAYS_SINCE_LAST_TRANSACTION,
    ELECTRONICS_PURCHASES,
    CLOTHING_PURCHASES,
    BOOKS_PURCHASES,
    ELECTRONICS_PERCENTAGE,
    CLOTHING_PERCENTAGE,
    BOOKS_PERCENTAGE,
    CREDIT_CARD_COUNT,
    DEBIT_CARD_COUNT,
    PAYPAL_COUNT,
    CREDIT_CARD_PERCENTAGE,
    DEBIT_CARD_PERCENTAGE,
    PAYPAL_PERCENTAGE,
    UNIQUE_CATEGORIES_PURCHASED,
    UNIQUE_PAYMENT_METHODS,
    DAILY_SPENDING_RATE,
    TRANSACTION_RANGE,
    FREQUENCY_SEGMENT,
    SPENDING_SEGMENT,
    SHOPPING_PREFERENCE,
    PAYMENT_PREFERENCE,
    CUSTOMER_AGE,
    AGE_GROUP,
    CUSTOMER_REGION,
    IS_HIGH_VALUE_CUSTOMER,
    IS_CHURN_RISK,
    IS_FREQUENT_CUSTOMER,
    FEATURE_CREATION_TIMESTAMP,
    FEATURE_VERSION
FROM ENHANCED_CUSTOMER_FEATURES;

-- =============================================
-- STEP 14: VIEW FINAL FEATURE SET
-- =============================================

SELECT * FROM CUSTOMER_FEATURE_VIEW;

-- =============================================
-- STEP 15: CREATE FEATURE MONITORING
-- =============================================

-- Create feature statistics for monitoring
CREATE OR REPLACE TABLE FEATURE_STATISTICS AS
SELECT 
    'NUMERIC_FEATURES' AS STAT_TYPE,
    FEATURE_NAME,
    AVG(FEATURE_VALUE) AS MEAN_VALUE,
    STDDEV(FEATURE_VALUE) AS STD_VALUE,
    MIN(FEATURE_VALUE) AS MIN_VALUE,
    MAX(FEATURE_VALUE) AS MAX_VALUE
FROM (
    SELECT 'TOTAL_SPENT' AS FEATURE_NAME, TOTAL_SPENT AS FEATURE_VALUE FROM CUSTOMER_FEATURE_VIEW
    UNION ALL SELECT 'AVG_TRANSACTION_AMOUNT', AVG_TRANSACTION_AMOUNT FROM CUSTOMER_FEATURE_VIEW
    UNION ALL SELECT 'TOTAL_TRANSACTIONS', TOTAL_TRANSACTIONS FROM CUSTOMER_FEATURE_VIEW
    UNION ALL SELECT 'CUSTOMER_AGE', CUSTOMER_AGE FROM CUSTOMER_FEATURE_VIEW
)
GROUP BY FEATURE_NAME;

-- View feature statistics
SELECT * FROM FEATURE_STATISTICS;

-- =============================================
-- STEP 16: CREATE SUMMARY FOR PRESENTATION
-- =============================================

-- Create summary statistics for your presentation
CREATE OR REPLACE TABLE PROJECT_SUMMARY AS
SELECT 
    'Total Customers Processed' AS METRIC,
    COUNT(*) AS VALUE
FROM CUSTOMER_FEATURE_VIEW
UNION ALL
SELECT 
    'Total Features Created',
    COUNT(*) 
FROM FEATURE_STORE_REGISTRY
WHERE IS_ACTIVE = TRUE
UNION ALL
SELECT 
    'High Value Customers',
    SUM(IS_HIGH_VALUE_CUSTOMER)
FROM CUSTOMER_FEATURE_VIEW
UNION ALL
SELECT 
    'Average Transaction Amount',
    ROUND(AVG(AVG_TRANSACTION_AMOUNT), 2)
FROM CUSTOMER_FEATURE_VIEW
UNION ALL
SELECT 
    'Churn Risk Customers',
    SUM(IS_CHURN_RISK)
FROM CUSTOMER_FEATURE_VIEW
UNION ALL
SELECT 
    'Frequent Customers',
    SUM(IS_FREQUENT_CUSTOMER)
FROM CUSTOMER_FEATURE_VIEW;

-- =============================================
-- STEP 17: VIEW PROJECT SUMMARY
-- =============================================

SELECT * FROM PROJECT_SUMMARY;

-- =============================================
-- STEP 18: CREATE ML TRAINING DATA VIEW
-- =============================================

-- Create a dedicated view for ML training (excluding identifiers and timestamps)
CREATE OR REPLACE VIEW ML_TRAINING_DATA AS
SELECT 
    TOTAL_TRANSACTIONS,
    TOTAL_SPENT,
    AVG_TRANSACTION_AMOUNT,
    STD_TRANSACTION_AMOUNT,
    CUSTOMER_LIFESPAN_DAYS,
    DAYS_SINCE_LAST_TRANSACTION,
    ELECTRONICS_PURCHASES,
    CLOTHING_PURCHASES,
    BOOKS_PURCHASES,
    ELECTRONICS_PERCENTAGE,
    CLOTHING_PERCENTAGE,
    BOOKS_PERCENTAGE,
    CREDIT_CARD_PERCENTAGE,
    DEBIT_CARD_PERCENTAGE,
    PAYPAL_PERCENTAGE,
    UNIQUE_CATEGORIES_PURCHASED,
    UNIQUE_PAYMENT_METHODS,
    DAILY_SPENDING_RATE,
    TRANSACTION_RANGE,
    CUSTOMER_AGE,
    IS_HIGH_VALUE_CUSTOMER,
    IS_CHURN_RISK,
    IS_FREQUENT_CUSTOMER
FROM CUSTOMER_FEATURE_VIEW;

-- =============================================
-- STEP 19: VIEW ML TRAINING DATA
-- =============================================

SELECT * FROM ML_TRAINING_DATA;

-- =============================================
-- STEP 20: CREATE FEATURE DEPENDENCY DOCUMENTATION
-- =============================================

-- Create feature dependency table
CREATE OR REPLACE TABLE FEATURE_DEPENDENCIES (
    FEATURE_NAME STRING,
    SOURCE_TABLE STRING,
    SOURCE_COLUMN STRING,
    TRANSFORMATION_LOGIC STRING,
    DEPENDENT_FEATURES STRING
);

INSERT INTO FEATURE_DEPENDENCIES VALUES
('TOTAL_SPENT', 'CUSTOMER_TRANSACTIONS', 'TRANSACTION_AMOUNT', 'SUM(TRANSACTION_AMOUNT)', 'SPENDING_SEGMENT, IS_HIGH_VALUE_CUSTOMER'),
('AVG_TRANSACTION_AMOUNT', 'CUSTOMER_TRANSACTIONS', 'TRANSACTION_AMOUNT', 'AVG(TRANSACTION_AMOUNT)', 'SPENDING_SEGMENT'),
('ELECTRONICS_PERCENTAGE', 'CUSTOMER_TRANSACTIONS', 'PRODUCT_CATEGORY', 'COUNT(ELECTRONICS)/TOTAL_TRANSACTIONS', 'SHOPPING_PREFERENCE'),
('DAYS_SINCE_LAST_TRANSACTION', 'CUSTOMER_TRANSACTIONS', 'TRANSACTION_DATE', 'DATEDIFF(day, MAX_DATE, CURRENT_DATE())', 'IS_CHURN_RISK');

-- View feature dependencies
SELECT * FROM FEATURE_DEPENDENCIES;