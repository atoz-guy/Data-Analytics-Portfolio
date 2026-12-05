
-- =====================================================
-- BALBOA BAY PARTNERS
-- STEP 4: CREATE PROJECT DATABASE
-- =====================================================

IF DB_ID('BalboaBayPartners') IS NULL
BEGIN
    CREATE DATABASE BalboaBayPartners;
END;
GO

-- Verify the database exists
SELECT
    name AS Database_Name,
    state_desc AS Database_Status
FROM sys.databases
WHERE name = 'BalboaBayPartners';


-- =====================================================
-- BALBOA BAY PARTNERS
-- STEP 5: VERIFY WORKING DATABASE
-- =====================================================

USE BalboaBayPartners;
GO

SELECT
    DB_NAME() AS Current_Database;


-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 6
-- CREATE PERMANENT LAB 01 SOURCE TABLES
-- =====================================================

USE BalboaBayPartners;
GO

-- Create the legacy account table
IF OBJECT_ID('dbo.Legacy_Accounts_Lab01', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Legacy_Accounts_Lab01 (
        Account_ID INT PRIMARY KEY
    );
END;

-- Create the target account table
IF OBJECT_ID('dbo.Target_Accounts_Lab01', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Target_Accounts_Lab01 (
        Account_ID INT PRIMARY KEY
    );
END;

-- Insert fictional legacy accounts if table is empty
IF NOT EXISTS (SELECT 1 FROM dbo.Legacy_Accounts_Lab01)
BEGIN
    INSERT INTO dbo.Legacy_Accounts_Lab01 (Account_ID)
    VALUES (1001), (1002), (1003), (1004);
END;

-- Insert fictional target accounts if table is empty
IF NOT EXISTS (SELECT 1 FROM dbo.Target_Accounts_Lab01)
BEGIN
    INSERT INTO dbo.Target_Accounts_Lab01 (Account_ID)
    VALUES (1001), (1002), (1004), (1005);
END;

-- Verify row counts
SELECT
    'Legacy' AS Dataset,
    COUNT(*) AS Account_Count
FROM dbo.Legacy_Accounts_Lab01

UNION ALL

SELECT
    'Target' AS Dataset,
    COUNT(*) AS Account_Count
FROM dbo.Target_Accounts_Lab01;


-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 7
-- ACCOUNT RECONCILIATION VIEW
-- =====================================================

USE BalboaBayPartners;
GO

CREATE OR ALTER VIEW dbo.vw_Account_Reconciliation
AS
SELECT
    COALESCE(L.Account_ID, T.Account_ID) AS Account_ID,

    CASE
        WHEN L.Account_ID IS NULL
            THEN 'Unexpected in Target'
        WHEN T.Account_ID IS NULL
            THEN 'Missing in Target'
        ELSE 'Matched'
    END AS Reconciliation_Status

FROM dbo.Legacy_Accounts_Lab01 AS L

FULL OUTER JOIN dbo.Target_Accounts_Lab01 AS T
    ON L.Account_ID = T.Account_ID;
GO

-- Verify the view
SELECT
    Account_ID,
    Reconciliation_Status
FROM dbo.vw_Account_Reconciliation
ORDER BY Account_ID;


-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 8
-- MANAGEMENT RECONCILIATION SUMMARY
-- =====================================================

USE BalboaBayPartners;
GO

CREATE OR ALTER VIEW dbo.vw_Migration_Summary
AS
SELECT
    SUM(CASE
        WHEN Reconciliation_Status IN
            ('Matched', 'Missing in Target')
        THEN 1 ELSE 0
    END) AS Total_Expected_Accounts,

    SUM(CASE
        WHEN Reconciliation_Status = 'Matched'
        THEN 1 ELSE 0
    END) AS Matched_Accounts,

    SUM(CASE
        WHEN Reconciliation_Status = 'Missing in Target'
        THEN 1 ELSE 0
    END) AS Missing_Accounts,

    SUM(CASE
        WHEN Reconciliation_Status = 'Unexpected in Target'
        THEN 1 ELSE 0
    END) AS Unexpected_Accounts,

    CAST(
        100.0 *
        SUM(CASE
            WHEN Reconciliation_Status = 'Matched'
            THEN 1 ELSE 0
        END)
        /
        NULLIF(
            SUM(CASE
                WHEN Reconciliation_Status IN
                    ('Matched', 'Missing in Target')
                THEN 1 ELSE 0
            END), 0
        )
        AS DECIMAL(5,2)
    ) AS Migration_Completeness_Percent

FROM dbo.vw_Account_Reconciliation;
GO

-- Verify management summary
SELECT *
FROM dbo.vw_Migration_Summary;


-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 9A
-- LEGACY STATUS DATA QUALITY TABLES
-- =====================================================
--
-- PURPOSE:
-- Preserve original legacy statuses, document
-- standardized values, and identify corrections.
--
-- Original source data is never overwritten.
-- All account records are fictional.
--
-- Expected:
-- 6 Original Records
-- 6 Corrected Records
-- 3 Corrected Statuses
-- 3 Unchanged Statuses
--
-- No temporary tables are required.
-- =====================================================


-- =====================================================
-- STEP 9A: CREATE PERMANENT REPORTING TABLES
-- =====================================================

USE BalboaBayPartners;
GO

-- Original legacy status records
IF OBJECT_ID('dbo.Legacy_Status_Lab02', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Legacy_Status_Lab02 (
        Account_ID INT PRIMARY KEY,
        Account_Status VARCHAR(20)
    );
END;

-- Standardized legacy status records
IF OBJECT_ID('dbo.Legacy_Status_Corrected_Lab02', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Legacy_Status_Corrected_Lab02 (
        Account_ID INT PRIMARY KEY,
        Account_Status VARCHAR(20)
    );
END;


-- =====================================================
-- STEP 9B: POPULATE ORIGINAL LEGACY STATUS DATA
-- =====================================================
-- Purpose:
-- Preserve the six original fictional records.
--
-- Data quality issues:
-- Account 1002: A (abbreviation)
-- Account 1004: Actve (typo)
-- Account 1005: Active  (trailing space)
--
-- Existing records are not overwritten.

IF NOT EXISTS (
    SELECT 1 FROM dbo.Legacy_Status_Lab02
)
BEGIN
    INSERT INTO dbo.Legacy_Status_Lab02 (
        Account_ID,
        Account_Status
    )
    VALUES
        (1001, 'Active'),
        (1002, 'A'),
        (1003, 'Inactive'),
        (1004, 'Actve'),
        (1005, 'Active '),
        (1006, 'Suspended');
END;

-- Verify original data
SELECT
    Account_ID,
    Account_Status,
    DATALENGTH(Account_Status) AS Status_Length
FROM dbo.Legacy_Status_Lab02
ORDER BY Account_ID;



-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 9C
-- TRANSFER ORIGINAL AND CORRECTED STATUS DATA
-- =====================================================

-- =====================================================
-- STEP 9C: CREATE STANDARDIZED STATUS DATA
-- =====================================================
-- Purpose:
-- Create a corrected copy without changing
-- the original legacy records.
--
-- Approved values:
-- Active, Inactive, Suspended
--
-- Correction rules:
-- A -> Active
-- Actve -> Active
-- Active  -> Active (remove trailing space)
--
-- Existing corrected records are not overwritten.

IF NOT EXISTS (
    SELECT 1
    FROM dbo.Legacy_Status_Corrected_Lab02
)
BEGIN
    INSERT INTO dbo.Legacy_Status_Corrected_Lab02 (
        Account_ID,
        Account_Status
    )
    SELECT
        Account_ID,

        CASE
            WHEN TRIM(Account_Status) IN ('A', 'Actve')
                THEN 'Active'
            ELSE TRIM(Account_Status)
        END AS Account_Status

    FROM dbo.Legacy_Status_Lab02;
END;

-- Verify permanent table counts
SELECT
    'Original Legacy Data' AS Dataset,
    COUNT(*) AS Total_Records
FROM dbo.Legacy_Status_Lab02

UNION ALL

SELECT
    'Corrected Legacy Data' AS Dataset,
    COUNT(*) AS Total_Records
FROM dbo.Legacy_Status_Corrected_Lab02;



-- =====================================================
-- STEP 9D: CREATE STATUS QUALITY COMPARISON VIEW
-- =====================================================
-- Purpose:
-- Compare original and corrected account statuses.
--
-- IMPORTANT:
-- DATALENGTH detects trailing spaces that SQL Server
-- might ignore in ordinary string comparisons.
--
-- Expected:
-- 3 Corrected
-- 3 Unchanged
-- =====================================================

-- =====================================================
-- STEP 9D: CREATE STATUS QUALITY COMPARISON VIEW
-- =====================================================

GO

CREATE OR ALTER VIEW dbo.vw_Legacy_Status_Quality
AS
SELECT
    O.Account_ID,

    O.Account_Status AS Original_Status,

    C.Account_Status AS Corrected_Status,

    CASE
        WHEN O.Account_Status COLLATE Latin1_General_100_BIN2
           <> C.Account_Status COLLATE Latin1_General_100_BIN2

          OR DATALENGTH(O.Account_Status)
           <> DATALENGTH(C.Account_Status)

            THEN 'Corrected'

        ELSE 'Unchanged'

    END AS Data_Quality_Result

FROM dbo.Legacy_Status_Lab02 AS O

INNER JOIN dbo.Legacy_Status_Corrected_Lab02 AS C
    ON O.Account_ID = C.Account_ID;
GO


-- =====================================================
-- STEP 9D: VERIFY STATUS COMPARISON
-- =====================================================

SELECT
    Account_ID,
    Original_Status,
    Corrected_Status,
    Data_Quality_Result

FROM dbo.vw_Legacy_Status_Quality

ORDER BY Account_ID;


-- =====================================================
-- STEP 9D: FINAL DATA QUALITY SUMMARY
-- =====================================================

SELECT
    COUNT(*) AS Total_Records,

    SUM(
        CASE
            WHEN Data_Quality_Result = 'Corrected'
                THEN 1
            ELSE 0
        END
    ) AS Corrected_Records,

    SUM(
        CASE
            WHEN Data_Quality_Result = 'Unchanged'
                THEN 1
            ELSE 0
        END
    ) AS Unchanged_Records

FROM dbo.vw_Legacy_Status_Quality;


-- =====================================================
-- END OF STEP 9
-- =====================================================


-- =====================================================
-- STEP 9D: VALIDATE ORIGINAL VS CORRECTED RECORDS
-- =====================================================



-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 10A
-- MIGRATION EXCEPTION SOURCE DATA
-- =====================================================
-- Purpose:
-- Preserve original legacy and target account statuses
-- from SQL Lab 03 for exception reporting.
--
-- Lab 03 is a separate fictional scenario from Lab 01.
-- Original records are never overwritten.
--
-- Expected:
-- Legacy accounts = 4
-- Target accounts = 4
-- Account 1002 has a status mismatch.
-- =====================================================

USE BalboaBayPartners;
GO

-- Create permanent legacy status table
IF OBJECT_ID('dbo.Legacy_Accounts_Lab03', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Legacy_Accounts_Lab03 (
        Account_ID INT PRIMARY KEY,
        Account_Status VARCHAR(20)
    );
END;

-- Create permanent target status table
IF OBJECT_ID('dbo.Target_Accounts_Lab03', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Target_Accounts_Lab03 (
        Account_ID INT PRIMARY KEY,
        Account_Status VARCHAR(20)
    );
END;

-- Insert fictional legacy account records
IF NOT EXISTS (
    SELECT 1 FROM dbo.Legacy_Accounts_Lab03
)
BEGIN
    INSERT INTO dbo.Legacy_Accounts_Lab03
        (Account_ID, Account_Status)
    VALUES
        (1001, 'Active'),
        (1002, 'Active'),
        (1003, 'Inactive'),
        (1004, 'Active');
END;

-- Insert fictional target account records
IF NOT EXISTS (
    SELECT 1 FROM dbo.Target_Accounts_Lab03
)
BEGIN
    INSERT INTO dbo.Target_Accounts_Lab03
        (Account_ID, Account_Status)
    VALUES
        (1001, 'Active'),
        (1002, 'Inactive'),
        (1003, 'Inactive'),
        (1004, 'Active');
END;

-- Verify account status differences
SELECT
    L.Account_ID,
    L.Account_Status AS Legacy_Status,
    T.Account_Status AS Target_Status,

   CASE
    WHEN L.Account_Status <> T.Account_Status
        THEN 'Mismatch'
    ELSE 'Match'
END AS Reconciliation_Result

FROM dbo.Legacy_Accounts_Lab03 AS L

INNER JOIN dbo.Target_Accounts_Lab03 AS T
    ON L.Account_ID = T.Account_ID

ORDER BY L.Account_ID;



-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 10B
-- MIGRATION EXCEPTION TRACKING
-- =====================================================
-- Purpose:
-- Preserve the original discrepancy and its
-- simulated investigation and resolution.
--
-- Expected:
-- EXC-001, Account 1002
-- Exception Status: Resolved
-- Resolution Status: Approved
-- Original mismatch remains unchanged.
-- =====================================================

USE BalboaBayPartners;
GO

-- Create permanent exception reporting table
IF OBJECT_ID('dbo.Migration_Exceptions_Lab03', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Migration_Exceptions_Lab03 (
        Exception_ID VARCHAR(10) PRIMARY KEY,
        Account_ID INT,
        Discrepancy_Type VARCHAR(50),
        Exception_Status VARCHAR(30),
        Recommended_Action VARCHAR(150),
        Evidence_Reference VARCHAR(100),
        Investigation_Findings VARCHAR(500),
        Resolution_Decision VARCHAR(200),
        Resolution_Reason VARCHAR(500),
        Resolution_Status VARCHAR(30),
        Approved_By VARCHAR(100),
        Approval_Reference VARCHAR(100)
    );
END;

-- Insert the fictional Lab 03 investigation outcome
-- only if the exception does not already exist.
IF NOT EXISTS (
    SELECT 1
    FROM dbo.Migration_Exceptions_Lab03
    WHERE Exception_ID = 'EXC-001'
)
BEGIN
    INSERT INTO dbo.Migration_Exceptions_Lab03 (
        Exception_ID,
        Account_ID,
        Discrepancy_Type,
        Exception_Status,
        Recommended_Action,
        Evidence_Reference,
        Investigation_Findings,
        Resolution_Decision,
        Resolution_Reason,
        Resolution_Status,
        Approved_By,
        Approval_Reference
    )
    VALUES (
        'EXC-001',
        1002,
        'Status Mismatch',
        'Resolved',
        'Review deactivation history and migration log',
        'STATUS-HISTORY-1002',
        'Simulated review of account status history and authorization records.',
        'No account correction required',
        'Simulated investigation determined the target status change was authorized.',
        'Approved',
        'Billing Manager (Simulated)',
        'APP-EXC-001'
    );
END;

-- Verify the recorded exception
SELECT
    Exception_ID,
    Account_ID,
    Discrepancy_Type,
    Exception_Status,
    Resolution_Decision,
    Resolution_Status,
    Approval_Reference
FROM dbo.Migration_Exceptions_Lab03
ORDER BY Exception_ID;



-- =====================================================
-- STEP 10C: MIGRATION EXCEPTION REPORTING VIEW
-- =====================================================

USE BalboaBayPartners;
GO

CREATE OR ALTER VIEW dbo.vw_Migration_Exceptions
AS
SELECT
    E.Exception_ID,
    E.Account_ID,

    L.Account_Status AS Legacy_Status,
    T.Account_Status AS Target_Status,

    CASE
        WHEN L.Account_Status <> T.Account_Status
            THEN 'Mismatch'
        ELSE 'Match'
    END AS Reconciliation_Result,

    E.Discrepancy_Type,
    E.Exception_Status,
    E.Investigation_Findings,
    E.Resolution_Decision,
    E.Resolution_Reason,
    E.Resolution_Status,
    E.Approved_By,
    E.Approval_Reference

FROM dbo.Migration_Exceptions_Lab03 AS E

LEFT JOIN dbo.Legacy_Accounts_Lab03 AS L
    ON E.Account_ID = L.Account_ID

LEFT JOIN dbo.Target_Accounts_Lab03 AS T
    ON E.Account_ID = T.Account_ID;
GO

-- Verify Power BI reporting data
SELECT
    Exception_ID,
    Account_ID,
    Legacy_Status,
    Target_Status,
    Reconciliation_Result,
    Exception_Status,
    Resolution_Decision,
    Resolution_Status,
    Approval_Reference
FROM dbo.vw_Migration_Exceptions
ORDER BY Exception_ID;

USE BalboaBayPartners;
GO

SELECT
    Exception_ID,
    Account_ID,
    Legacy_Status,
    Target_Status,
    Reconciliation_Result,
    Exception_Status,
    Resolution_Decision,
    Resolution_Status,
    Approval_Reference
FROM dbo.vw_Migration_Exceptions
ORDER BY Exception_ID;



-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 11A
-- CONTROL C-001: APPROVAL DOCUMENTATION
-- =====================================================
-- Purpose:
-- Preserve the original control-testing population.
--
-- Control requirement:
-- Every resolved exception must have documented
-- approval before closure.
--
-- All records are fictional.
-- =====================================================

USE BalboaBayPartners;
GO

-- Create permanent control testing table
IF OBJECT_ID('dbo.Control_Testing_Lab04', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Control_Testing_Lab04 (
        Exception_ID VARCHAR(10) PRIMARY KEY,
        Account_ID INT,
        Exception_Status VARCHAR(30),
        Approval_Reference VARCHAR(100)
    );
END;

-- Populate fictional control testing records
-- only if the table is empty.
IF NOT EXISTS (
    SELECT 1 FROM dbo.Control_Testing_Lab04
)
BEGIN
    INSERT INTO dbo.Control_Testing_Lab04 (
        Exception_ID,
        Account_ID,
        Exception_Status,
        Approval_Reference
    )
    VALUES
        ('EXC-001', 1002, 'Resolved', 'APP-EXC-001'),
        ('EXC-002', 1005, 'Resolved', NULL),
        ('EXC-003', 1006, 'Open', NULL),
        ('EXC-004', 1007, 'Resolved', 'APP-EXC-004');
END;

-- Inspect the underlying records
SELECT
    Exception_ID,
    Account_ID,
    Exception_Status,
    Approval_Reference,

    CASE
        WHEN Exception_Status = 'Resolved'
             AND NULLIF(
                 TRIM(Approval_Reference), ''
             ) IS NULL
            THEN 'Fail'

        WHEN Exception_Status = 'Resolved'
             AND NULLIF(
                 TRIM(Approval_Reference), ''
             ) IS NOT NULL
            THEN 'Pass'

        ELSE 'Not Applicable'
    END AS Control_Test_Result

FROM dbo.Control_Testing_Lab04

ORDER BY Exception_ID;



-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 11B
-- CONTROL C-001 VALIDATION VIEW
-- =====================================================
-- Purpose:
-- Separate operational status from control compliance.
--
-- Operational_Status:
-- Shows the exception's operational lifecycle.
--
-- Control_Test_Result:
-- Shows whether approval documentation requirements
-- were met at the time of testing.
--
-- Original evidence and failures are preserved.
-- =====================================================

USE BalboaBayPartners;
GO

CREATE OR ALTER VIEW dbo.vw_Control_Validation
AS
SELECT
    Exception_ID,
    Account_ID,

    'C-001' AS Control_ID,

    Exception_Status AS Operational_Status,

    Approval_Reference,

    CASE
        WHEN Exception_Status = 'Resolved'
             AND NULLIF(TRIM(Approval_Reference), '') IS NULL
            THEN 'Fail'

        WHEN Exception_Status = 'Resolved'
             AND NULLIF(TRIM(Approval_Reference), '') IS NOT NULL
            THEN 'Pass'

        ELSE 'Not Applicable'
    END AS Control_Test_Result

FROM dbo.Control_Testing_Lab04;
GO


-- =====================================================
-- STEP 11B: VERIFY CONTROL TEST RESULTS
-- =====================================================

SELECT
    Exception_ID,
    Account_ID,
    Control_ID,
    Operational_Status,
    Approval_Reference,
    Control_Test_Result

FROM dbo.vw_Control_Validation

ORDER BY Exception_ID;


-- =====================================================
-- STEP 11B: CONTROL TEST SUMMARY
-- =====================================================

SELECT
    Control_Test_Result,
    COUNT(*) AS Total_Exceptions

FROM dbo.vw_Control_Validation

GROUP BY Control_Test_Result

ORDER BY Control_Test_Result;


-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 11C
-- CONTROL REMEDIATION TRACKING
-- =====================================================
-- Purpose:
-- Track remediation activity separately from the
-- original exception and control-test results.
--
-- All records are fictional.
-- =====================================================

USE BalboaBayPartners;
GO

-- Create permanent remediation tracking table
IF OBJECT_ID('dbo.Remediation_Tracking_Lab04', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Remediation_Tracking_Lab04 (
        Remediation_ID VARCHAR(10) PRIMARY KEY,
        Exception_ID VARCHAR(10),
        Account_ID INT,
        Control_ID VARCHAR(10),
        Remediation_Status VARCHAR(30),
        Assigned_Owner VARCHAR(100),
        Investigation_Finding VARCHAR(500),
        Recommended_Action VARCHAR(500),
        Investigation_Next_Step VARCHAR(500)
    );
END;

-- Insert the simulated Lab 04 remediation.
-- Existing records are not overwritten.
IF NOT EXISTS (
    SELECT 1
    FROM dbo.Remediation_Tracking_Lab04
    WHERE Remediation_ID = 'REM-001'
)
BEGIN
    INSERT INTO dbo.Remediation_Tracking_Lab04 (
        Remediation_ID,
        Exception_ID,
        Account_ID,
        Control_ID,
        Remediation_Status,
        Assigned_Owner,
        Investigation_Finding,
        Recommended_Action,
        Investigation_Next_Step
    )
    VALUES (
        'REM-001',
        'EXC-002',
        1005,
        'C-001',
        'Closed',
        'Migration Control Owner (Simulated)',
        'Exception was marked resolved without a documented approval reference.',
        'Require documented approval before exception closure.',
        'Verify corrective control implementation and test effectiveness.'
    );
END;

-- Verify remediation tracking record
SELECT
    Remediation_ID,
    Exception_ID,
    Account_ID,
    Control_ID,
    Remediation_Status,
    Assigned_Owner,
    Investigation_Finding,
    Recommended_Action,
    Investigation_Next_Step
FROM dbo.Remediation_Tracking_Lab04
ORDER BY Remediation_ID;


-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 11D
-- REMEDIATION VERIFICATION
-- =====================================================
-- Purpose:
-- Distinguish remediation closure from verified
-- implementation and effectiveness testing.
--
-- Historical control failures remain unchanged.
--
-- All records and verification outcomes are fictional.
-- =====================================================

USE BalboaBayPartners;
GO

-- Create permanent verification table
IF OBJECT_ID('dbo.Remediation_Verification_Lab04', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Remediation_Verification_Lab04 (
        Remediation_ID VARCHAR(10) PRIMARY KEY,
        Corrective_Control_Verified VARCHAR(10),
        Effectiveness_Test_Verified VARCHAR(10)
    );
END;

-- Preserve the simulated verification results
IF NOT EXISTS (
    SELECT 1
    FROM dbo.Remediation_Verification_Lab04
    WHERE Remediation_ID = 'REM-001'
)
BEGIN
    INSERT INTO dbo.Remediation_Verification_Lab04 (
        Remediation_ID,
        Corrective_Control_Verified,
        Effectiveness_Test_Verified
    )
    VALUES (
        'REM-001',
        'Yes',
        'Yes'
    );
END;



-- =====================================================
-- CREATE PERMANENT POWER BI VERIFICATION VIEW
-- =====================================================

GO

CREATE OR ALTER VIEW dbo.vw_Remediation_Verification
AS
SELECT
    R.Remediation_ID,
    R.Exception_ID,
    R.Control_ID,
    R.Remediation_Status,
    R.Assigned_Owner,

    V.Corrective_Control_Verified,
    V.Effectiveness_Test_Verified,

    CASE
        WHEN R.Remediation_Status = 'Closed'
         AND V.Corrective_Control_Verified = 'Yes'
         AND V.Effectiveness_Test_Verified = 'Yes'
            THEN 'Verified'

        WHEN R.Remediation_Status = 'Closed'
            THEN 'Verification Required'

        ELSE 'In Progress'
    END AS Verification_Result

FROM dbo.Remediation_Tracking_Lab04 AS R

LEFT JOIN dbo.Remediation_Verification_Lab04 AS V
    ON R.Remediation_ID = V.Remediation_ID;
GO



-- =====================================================
-- VERIFY REMEDIATION RESULTS
-- =====================================================

SELECT
    Remediation_ID,
    Exception_ID,
    Control_ID,
    Remediation_Status,
    Corrective_Control_Verified,
    Effectiveness_Test_Verified,
    Verification_Result

FROM dbo.vw_Remediation_Verification

ORDER BY Remediation_ID;


-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 12A
-- PERMANENT RISK REGISTER
-- =====================================================
-- Purpose:
-- Preserve inherent risk assessments from Lab 05.
--
-- Inherent Risk:
-- Risk before considering control effectiveness.
--
-- Residual risk will be evaluated separately.
--
-- All records are fictional.
-- =====================================================

USE BalboaBayPartners;
GO

-- Create permanent risk register
IF OBJECT_ID('dbo.Risk_Register_Lab05', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Risk_Register_Lab05 (
        Risk_ID VARCHAR(10) PRIMARY KEY,
        Control_ID VARCHAR(10),
        Risk_Description VARCHAR(500),
        Likelihood INT,
        Impact INT
    );
END;

-- Insert fictional risk records.
-- Existing records are not overwritten.
IF NOT EXISTS (
    SELECT 1 FROM dbo.Risk_Register_Lab05
)
BEGIN
    INSERT INTO dbo.Risk_Register_Lab05 (
        Risk_ID,
        Control_ID,
        Risk_Description,
        Likelihood,
        Impact
    )
    VALUES
        (
            'RISK-001',
            'C-001',
            'Migration exceptions may be closed without documented approval.',
            4,
            4
        ),
        (
            'RISK-002',
            'C-002',
            'Legacy source accounts may be missing from the target environment.',
            3,
            4
        );
END;
GO

-- =====================================================
-- STEP 12A: VERIFY INHERENT RISK SCORING
-- =====================================================

SELECT
    Risk_ID,
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact,

    Likelihood * Impact AS Inherent_Risk_Score,

    CASE
        WHEN Likelihood * Impact >= 17 THEN 'Critical'
        WHEN Likelihood * Impact >= 10 THEN 'High'
        WHEN Likelihood * Impact >= 5 THEN 'Medium'
        ELSE 'Low'
    END AS Inherent_Risk_Level

FROM dbo.Risk_Register_Lab05

ORDER BY Risk_ID;


-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 12B
-- CONTROL VERIFICATION
-- =====================================================
-- Purpose:
-- Track implementation and effectiveness verification
-- separately from residual risk approval.
--
-- All verification records are fictional.
-- =====================================================

USE BalboaBayPartners;
GO

-- Create permanent control verification table
IF OBJECT_ID('dbo.Control_Verification_Lab05', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Control_Verification_Lab05 (
        Control_ID VARCHAR(10),
        Risk_ID VARCHAR(10),
        Implementation_Verified VARCHAR(10),
        Effectiveness_Verified VARCHAR(10),
        Implementation_Verified_By VARCHAR(100),
        Implementation_Verification_Method VARCHAR(250),
        Implementation_Evidence_Reference VARCHAR(100),
        Effectiveness_Verified_By VARCHAR(100),
        Effectiveness_Test_Method VARCHAR(250),
        Effectiveness_Test_Result VARCHAR(100),
        Effectiveness_Evidence_Reference VARCHAR(100),

        CONSTRAINT PK_Control_Verification_Lab05
            PRIMARY KEY (Control_ID, Risk_ID)
    );
END;
GO

-- Insert simulated control verification for RISK-002.
-- RISK-001 is deliberately not assigned an approval-ready
-- verification record in this reporting demonstration.

IF NOT EXISTS (
    SELECT 1
    FROM dbo.Control_Verification_Lab05
    WHERE Risk_ID = 'RISK-002'
      AND Control_ID = 'C-002'
)
BEGIN
    INSERT INTO dbo.Control_Verification_Lab05 (
        Control_ID,
        Risk_ID,
        Implementation_Verified,
        Effectiveness_Verified,
        Implementation_Verified_By,
        Implementation_Verification_Method,
        Implementation_Evidence_Reference,
        Effectiveness_Verified_By,
        Effectiveness_Test_Method,
        Effectiveness_Test_Result,
        Effectiveness_Evidence_Reference
    )
    VALUES (
        'C-002',
        'RISK-002',
        'Yes',
        'Yes',
        'Migration Control Reviewer (Simulated)',
        'Reviewed account reconciliation control configuration.',
        'IMP-C002-001',
        'Migration Test Reviewer (Simulated)',
        'Executed a fictional missing-account detection test.',
        'Pass',
        'EFF-C002-001'
    );
END;
GO

-- =====================================================
-- STEP 12B: VERIFY CONTROL EVIDENCE
-- =====================================================

SELECT
    R.Risk_ID,
    R.Control_ID,
    V.Implementation_Verified,
    V.Effectiveness_Verified,
    V.Implementation_Evidence_Reference,
    V.Effectiveness_Test_Result,
    V.Effectiveness_Evidence_Reference,

    CASE
        WHEN V.Implementation_Verified = 'Yes'
         AND V.Effectiveness_Verified = 'Yes'
         AND V.Effectiveness_Test_Result = 'Pass'
         AND NULLIF(TRIM(V.Implementation_Evidence_Reference), '') IS NOT NULL
         AND NULLIF(TRIM(V.Effectiveness_Evidence_Reference), '') IS NOT NULL
            THEN 'Verification Documented'

        ELSE 'Verification Incomplete'
    END AS Control_Verification_Result

FROM dbo.Risk_Register_Lab05 AS R

LEFT JOIN dbo.Control_Verification_Lab05 AS V
    ON R.Risk_ID = V.Risk_ID
   AND R.Control_ID = V.Control_ID

ORDER BY R.Risk_ID;



-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 12C
-- RESIDUAL RISK APPROVAL
-- =====================================================
-- Purpose:
-- Record proposed residual risk assessments and
-- management approval separately from inherent risk.
--
-- RISK-001: Pending assessment
-- RISK-002: Approved residual risk of 8 (Medium)
--
-- All records and approvals are fictional.
-- =====================================================

USE BalboaBayPartners;
GO

-- Create permanent residual risk approval table
IF OBJECT_ID('dbo.Residual_Risk_Approval_Lab05', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Residual_Risk_Approval_Lab05 (
        Risk_ID VARCHAR(10) PRIMARY KEY,
        Proposed_Residual_Likelihood INT NULL,
        Proposed_Residual_Impact INT NULL,
        Approval_Status VARCHAR(30),
        Approved_By VARCHAR(100) NULL,
        Approval_Reference VARCHAR(100) NULL,
        Approval_Date DATETIME2 NULL,
        Approval_Reason VARCHAR(500) NULL
    );
END;
GO

-- -----------------------------------------------------
-- RISK-001: Assessment pending
-- -----------------------------------------------------

IF NOT EXISTS (
    SELECT 1
    FROM dbo.Residual_Risk_Approval_Lab05
    WHERE Risk_ID = 'RISK-001'
)
BEGIN
    INSERT INTO dbo.Residual_Risk_Approval_Lab05 (
        Risk_ID,
        Proposed_Residual_Likelihood,
        Proposed_Residual_Impact,
        Approval_Status,
        Approved_By,
        Approval_Reference,
        Approval_Date,
        Approval_Reason
    )
    VALUES (
        'RISK-001',
        NULL,
        NULL,
        'Pending',
        NULL,
        NULL,
        NULL,
        'Residual risk assessment and approval outstanding.'
    );
END;

-- -----------------------------------------------------
-- RISK-002: Simulated approved residual assessment
-- -----------------------------------------------------

IF NOT EXISTS (
    SELECT 1
    FROM dbo.Residual_Risk_Approval_Lab05
    WHERE Risk_ID = 'RISK-002'
)
BEGIN
    INSERT INTO dbo.Residual_Risk_Approval_Lab05 (
        Risk_ID,
        Proposed_Residual_Likelihood,
        Proposed_Residual_Impact,
        Approval_Status,
        Approved_By,
        Approval_Reference,
        Approval_Date,
        Approval_Reason
    )
    VALUES (
        'RISK-002',
        2,
        4,
        'Approved',
        'Risk Owner (Simulated)',
        'RISK-APP-002',
        '2026-11-28',
        'Residual risk accepted following simulated control verification and effectiveness testing.'
    );
END;
GO

-- =====================================================
-- STEP 12C: VERIFY RESIDUAL RISK APPROVAL
-- =====================================================

SELECT
    R.Risk_ID,
    R.Control_ID,

    R.Likelihood * R.Impact AS Inherent_Risk_Score,

    A.Proposed_Residual_Likelihood,
    A.Proposed_Residual_Impact,

    CASE
        WHEN A.Approval_Status = 'Approved'
         AND A.Approved_By IS NOT NULL
         AND NULLIF(TRIM(A.Approval_Reference), '') IS NOT NULL
         AND A.Approval_Date IS NOT NULL
         AND A.Proposed_Residual_Likelihood IS NOT NULL
         AND A.Proposed_Residual_Impact IS NOT NULL
            THEN A.Proposed_Residual_Likelihood
                 * A.Proposed_Residual_Impact
        ELSE NULL
    END AS Approved_Residual_Risk_Score,

    A.Approval_Status,
    A.Approved_By,
    A.Approval_Reference,
    A.Approval_Date

FROM dbo.Risk_Register_Lab05 AS R

LEFT JOIN dbo.Residual_Risk_Approval_Lab05 AS A
    ON R.Risk_ID = A.Risk_ID

ORDER BY R.Risk_ID;

USE BalboaBayPartners;
GO

IF OBJECT_ID('dbo.Residual_Risk_Approval_Lab05', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Residual_Risk_Approval_Lab05 (
        Risk_ID VARCHAR(10) PRIMARY KEY,
        Proposed_Residual_Likelihood INT NULL,
        Proposed_Residual_Impact INT NULL,
        Approval_Status VARCHAR(30),
        Approved_By VARCHAR(100) NULL,
        Approval_Reference VARCHAR(100) NULL,
        Approval_Date DATETIME2 NULL,
        Approval_Reason VARCHAR(500) NULL
    );
END;
GO

-- Verify table creation
SELECT
    OBJECT_ID(
        'dbo.Residual_Risk_Approval_Lab05', 'U'
    ) AS Table_Object_ID;


-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 12D
-- FINAL RISK REPORTING VIEW
-- =====================================================
-- Purpose:
-- Combine inherent risk, control verification,
-- and residual risk approval for Power BI.
--
-- Safeguards:
-- 1. Do not treat missing assessments as zero risk.
-- 2. Do not report an approved residual score unless
--    required verification and approval fields exist.
-- 3. Preserve inherent risk scores.
--
-- All data and approvals are fictional.
-- =====================================================

USE BalboaBayPartners;
GO

CREATE OR ALTER VIEW dbo.vw_Risk_Reporting
AS
WITH Risk_Assessment AS
(
    SELECT
        R.Risk_ID,
        R.Control_ID,
        R.Risk_Description,
        R.Likelihood,
        R.Impact,

        R.Likelihood * R.Impact AS Inherent_Risk_Score,

        V.Implementation_Verified,
        V.Effectiveness_Verified,
        V.Implementation_Evidence_Reference,
        V.Effectiveness_Test_Result,
        V.Effectiveness_Evidence_Reference,

        A.Proposed_Residual_Likelihood,
        A.Proposed_Residual_Impact,
        A.Approval_Status,
        A.Approved_By,
        A.Approval_Reference,
        A.Approval_Date,

        CASE
            WHEN V.Implementation_Verified = 'Yes'
             AND V.Effectiveness_Verified = 'Yes'
             AND V.Effectiveness_Test_Result = 'Pass'
             AND NULLIF(TRIM(V.Implementation_Evidence_Reference), '') IS NOT NULL
             AND NULLIF(TRIM(V.Effectiveness_Evidence_Reference), '') IS NOT NULL
                THEN 'Verification Documented'
            ELSE 'Verification Incomplete'
        END AS Control_Verification_Result

    FROM dbo.Risk_Register_Lab05 AS R

    LEFT JOIN dbo.Control_Verification_Lab05 AS V
        ON R.Risk_ID = V.Risk_ID
       AND R.Control_ID = V.Control_ID

    LEFT JOIN dbo.Residual_Risk_Approval_Lab05 AS A
        ON R.Risk_ID = A.Risk_ID
),
Approved_Risks AS
(
    SELECT
        *,

        CASE
            WHEN Control_Verification_Result = 'Verification Documented'
             AND Approval_Status = 'Approved'
             AND NULLIF(TRIM(Approved_By), '') IS NOT NULL
             AND NULLIF(TRIM(Approval_Reference), '') IS NOT NULL
             AND Approval_Date IS NOT NULL
             AND Proposed_Residual_Likelihood BETWEEN 1 AND 5
             AND Proposed_Residual_Impact BETWEEN 1 AND 5
                THEN Proposed_Residual_Likelihood
                     * Proposed_Residual_Impact
            ELSE NULL
        END AS Approved_Residual_Risk_Score

    FROM Risk_Assessment
)
SELECT
    Risk_ID,
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact,
    Inherent_Risk_Score,

    CASE
        WHEN Inherent_Risk_Score >= 17 THEN 'Critical'
        WHEN Inherent_Risk_Score >= 10 THEN 'High'
        WHEN Inherent_Risk_Score >= 5 THEN 'Medium'
        ELSE 'Low'
    END AS Inherent_Risk_Level,

    Control_Verification_Result,
    Approval_Status,
    Approved_By,
    Approval_Reference,
    Approval_Date,

    Approved_Residual_Risk_Score,

    CASE
        WHEN Approved_Residual_Risk_Score IS NULL
            THEN 'Not Established'
        WHEN Approved_Residual_Risk_Score >= 17 THEN 'Critical'
        WHEN Approved_Residual_Risk_Score >= 10 THEN 'High'
        WHEN Approved_Residual_Risk_Score >= 5 THEN 'Medium'
        ELSE 'Low'
    END AS Residual_Risk_Level,

    CASE
        WHEN Approved_Residual_Risk_Score IS NOT NULL
            THEN 'Approved Assessment'
        ELSE 'Management Attention Required'
    END AS Risk_Reporting_Status

FROM Approved_Risks;
GO


-- =====================================================
-- STEP 12D: VERIFY FINAL REPORTING VIEW
-- =====================================================

SELECT
    Risk_ID,
    Control_ID,
    Inherent_Risk_Score,
    Inherent_Risk_Level,
    Control_Verification_Result,
    Approval_Status,
    Approved_Residual_Risk_Score,
    Residual_Risk_Level,
    Risk_Reporting_Status

FROM dbo.vw_Risk_Reporting

ORDER BY Risk_ID;




-- =====================================================
-- STEP 12D: VERIFY FINAL REPORTING VIEW
-- =====================================================

SELECT
    Risk_ID,
    Control_ID,
    Inherent_Risk_Score,
    Inherent_Risk_Level,
    Control_Verification_Result,
    Approval_Status,
    Approved_Residual_Risk_Score,
    Residual_Risk_Level,
    Risk_Reporting_Status

FROM dbo.vw_Risk_Reporting

ORDER BY Risk_ID;



-- =====================================================
-- BALBOA BAY PARTNERS
-- POWER BI REPORTING: STEP 13
-- FINAL SQL VALIDATION CHECKPOINT
-- =====================================================
-- Purpose:
-- Confirm reporting views exist and contain
-- the expected fictional demonstration records.
--
-- READ ONLY: No data will be changed.
-- =====================================================

USE BalboaBayPartners;
GO

-- =====================================================
-- STEP 13A: CHECK REPORTING VIEW EXISTENCE
-- =====================================================

SELECT
    V.View_Name,

    CASE
        WHEN OBJECT_ID(V.View_Name, 'V') IS NOT NULL
            THEN 'Available'
        ELSE 'Missing'
    END AS View_Status

FROM (
    VALUES
        ('dbo.vw_Account_Reconciliation'),
        ('dbo.vw_Migration_Summary'),
        ('dbo.vw_Legacy_Status_Quality'),
        ('dbo.vw_Migration_Exceptions'),
        ('dbo.vw_Control_Validation'),
        ('dbo.vw_Remediation_Verification'),
        ('dbo.vw_Risk_Reporting')
) AS V(View_Name);


-- =====================================================
-- STEP 13B: VERIFY RECORD COUNTS
-- =====================================================

SELECT
    'Account Reconciliation' AS Reporting_Section,
    COUNT(*) AS Total_Records
FROM dbo.vw_Account_Reconciliation

UNION ALL

SELECT
    'Legacy Status Data Quality',
    COUNT(*)
FROM dbo.vw_Legacy_Status_Quality

UNION ALL

SELECT
    'Migration Exceptions',
    COUNT(*)
FROM dbo.vw_Migration_Exceptions

UNION ALL

SELECT
    'Control Validation',
    COUNT(*)
FROM dbo.vw_Control_Validation

UNION ALL

SELECT
    'Remediation Verification',
    COUNT(*)
FROM dbo.vw_Remediation_Verification

UNION ALL

SELECT
    'Risk Reporting',
    COUNT(*)
FROM dbo.vw_Risk_Reporting;


-- =====================================================
-- STEP 13C: VALIDATE KEY MANAGEMENT FINDINGS
-- =====================================================

SELECT
    'Migration Completeness' AS Metric,
    CAST(Migration_Completeness_Percent AS VARCHAR(30))
        AS Metric_Value
FROM dbo.vw_Migration_Summary

UNION ALL

SELECT
    'Legacy Statuses Corrected',
    CAST(COUNT(*) AS VARCHAR(30))
FROM dbo.vw_Legacy_Status_Quality
WHERE Data_Quality_Result = 'Corrected'

UNION ALL

SELECT
    'Migration Exceptions Resolved',
    CAST(COUNT(*) AS VARCHAR(30))
FROM dbo.vw_Migration_Exceptions
WHERE Exception_Status = 'Resolved'

UNION ALL

SELECT
    'Control Test Failures',
    CAST(COUNT(*) AS VARCHAR(30))
FROM dbo.vw_Control_Validation
WHERE Control_Test_Result = 'Fail'

UNION ALL

SELECT
    'Verified Remediations',
    CAST(COUNT(*) AS VARCHAR(30))
FROM dbo.vw_Remediation_Verification
WHERE Verification_Result = 'Verified'

UNION ALL
 
SELECT
    'Risks Requiring Management Attention',
    CAST(COUNT(*) AS VARCHAR(30))
FROM dbo.vw_Risk_Reporting
WHERE Risk_Reporting_Status = 'Management Attention Required';

















