
-- ============================================================
-- BALBOA BAY PARTNERS
-- SQL LAB 05: RISK SCORING AND PRIORITIZATION
-- ============================================================
--
-- PROJECT PURPOSE:
-- Demonstrate SQL-based risk identification, scoring,
-- control mapping, evidence verification, risk owner
-- approval, residual risk assessment, and reporting.
--
-- THREE DISCIPLINES, ONE INVESTIGATION WORKFLOW
--
-- 1. DATA ANALYTICS
-- What does the data show?
--
-- 2. GRC (GOVERNANCE, RISK & COMPLIANCE)
-- Does the evidence satisfy our control requirements?
--
-- 3. BUSINESS ANALYSIS
-- What does the finding mean for operations,
-- and what action is appropriate?
--
-- CORE PRINCIPLE:
-- A good analyst does not simply report what the
-- database says. They determine what the evidence
-- actually supports.
--
-- SCORING MODEL:
-- Risk Score = Likelihood * Impact
-- Critical: 17-25
-- High:     10-16
-- Medium:    5-9
-- Low:       1-4
--
-- All scenarios, reviewers, evidence references,
-- and approval records are fictional simulations.
--
-- REVISION NOTES:
-- Verification status and evidence are now recorded
-- together in Steps 17B and 19B.
-- Approval timestamps are explicitly simulated.
-- Duplicate statements and ALTER operations removed.
--
-- EXECUTION:
-- Run the complete script in the same SSMS window.
-- Temporary tables are recreated on every full run.
-- ============================================================


-- ============================================================
-- STEP 1: CALCULATE A SINGLE RISK SCORE
-- ============================================================
-- Expected: Risk Score = 16, Severity = High.

DECLARE @Likelihood INT = 4;
DECLARE @Impact INT = 4;

SELECT
    'C-001' AS Control_ID,
    'Migration exception closed without documented approval'
        AS Risk_Description,
    @Likelihood AS Likelihood,
    @Impact AS Impact,
    @Likelihood * @Impact AS Risk_Score,
    CASE
        WHEN @Likelihood * @Impact >= 17 THEN 'Critical'
        WHEN @Likelihood * @Impact >= 10 THEN 'High'
        WHEN @Likelihood * @Impact >= 5 THEN 'Medium'
        ELSE 'Low'
    END AS Risk_Severity;


-- ============================================================
-- STEP 2: COMPARE MULTIPLE RISKS
-- ============================================================
-- Expected:
-- C-001: Score 16
-- Missing accounts: Score 8
--
-- RISK-002 is reassessed from Likelihood 2 to 3
-- in the later scenario.

SELECT
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact,
    Likelihood * Impact AS Risk_Score
FROM (VALUES
    (
        'C-001',
        'Migration exception closed without documented approval',
        4, 4
    ),
    (
        NULL,
        'Source accounts still missing from target at go-live',
        2, 4
    )
) AS Risks (
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact
)
ORDER BY Risk_Score DESC;


-- ============================================================
-- STEP 3: CLASSIFY RISKS AND RECOMMEND TREATMENT
-- ============================================================
-- Expected:
-- C-001: Score 16, High
-- Missing accounts: Score 12, High

DECLARE @HighThreshold INT = 10;

;WITH ScoredRisks AS (
    SELECT
        Control_ID,
        Risk_Description,
        Likelihood,
        Impact,
        Likelihood * Impact AS Risk_Score,
        Recommended_Treatment
    FROM (VALUES
        (
            'C-001',
            'Migration exception closed without documented approval',
            4,
            4,
            'Capture the approver, approval reference, and approval timestamp through the workflow. Require all three before marking the exception Resolved.'
        ),
        (
            NULL,
            'Source accounts still missing from target at go-live',
            3,
            4,
            'Review outstanding reconciliation exceptions before go-live. Recover accounts that could disrupt billing or customer service, or document formal risk acceptance with an owner and deadline.'
        )
    ) AS Risks (
        Control_ID,
        Risk_Description,
        Likelihood,
        Impact,
        Recommended_Treatment
    )
)
SELECT
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact,
    Risk_Score,
    Recommended_Treatment,
    CASE
        WHEN Risk_Score >= 17 THEN 'Critical'
        WHEN Risk_Score >= @HighThreshold THEN 'High'
        WHEN Risk_Score >= 5 THEN 'Medium'
        ELSE 'Low'
    END AS Risk_Severity
FROM ScoredRisks
ORDER BY Risk_Score DESC;


-- ============================================================
-- STEP 4: IDENTIFY HIGH-PRIORITY RISKS
-- ============================================================
-- Expected:
-- 2 rows
-- C-001: Score 16
-- Missing accounts: Score 12

DECLARE @HighRiskThreshold INT = 10;

SELECT
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact,
    Likelihood * Impact AS Risk_Score,
    CASE
        WHEN Likelihood * Impact >= 17 THEN 'Critical'
        WHEN Likelihood * Impact >= @HighRiskThreshold
            THEN 'High'
        WHEN Likelihood * Impact >= 5 THEN 'Medium'
        ELSE 'Low'
    END AS Risk_Severity
FROM (VALUES
    (
        'C-001',
        'Migration exception closed without documented approval',
        4, 4
    ),
    (
        NULL,
        'Source accounts still missing from target at go-live',
        3, 4
    )
) AS Risks (
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact
)
WHERE Likelihood * Impact >= @HighRiskThreshold
ORDER BY Risk_Score DESC;


-- ============================================================
-- STEP 5: ASSIGN UNIQUE RISK IDENTIFIERS
-- ============================================================
-- Expected: RISK-001 and RISK-002.

SELECT
    Risk_ID,
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact,
    Likelihood * Impact AS Risk_Score,
    CASE
        WHEN Likelihood * Impact >= 17 THEN 'Critical'
        WHEN Likelihood * Impact >= 10 THEN 'High'
        WHEN Likelihood * Impact >= 5 THEN 'Medium'
        ELSE 'Low'
    END AS Risk_Severity
FROM (VALUES
    (
        'RISK-001',
        'C-001',
        'Migration exception closed without documented approval',
        4, 4
    ),
    (
        'RISK-002',
        NULL,
        'Source accounts still missing from target at go-live',
        3, 4
    )
) AS Risks (
    Risk_ID,
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact
)
ORDER BY Risk_Score DESC;


-- ============================================================
-- STEP 6: IDENTIFY RISKS WITHOUT ASSIGNED CONTROLS
-- ============================================================
-- Expected: 1 row, RISK-002.
--
-- A missing mapping does not necessarily prove
-- that no control exists.

SELECT
    Risk_ID,
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact,
    Likelihood * Impact AS Risk_Score,
    'Control Assignment Review Required'
        AS Recommended_Action
FROM (VALUES
    (
        'RISK-001',
        'C-001',
        'Migration exception closed without documented approval',
        4, 4
    ),
    (
        'RISK-002',
        NULL,
        'Source accounts still missing from target at go-live',
        3, 4
    )
) AS Risks (
    Risk_ID,
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact
)
WHERE Control_ID IS NULL;


-- ============================================================
-- STEP 7A: CREATE THE RISK REGISTER
-- ============================================================
-- Expected: Table created successfully.

DROP TABLE IF EXISTS #Risk_Register_Lab05;

CREATE TABLE #Risk_Register_Lab05 (
    Risk_ID VARCHAR(10) PRIMARY KEY,
    Control_ID VARCHAR(10),
    Risk_Description VARCHAR(200),
    Likelihood INT,
    Impact INT
);


-- ============================================================
-- STEP 7B: INSERT RISK RECORDS
-- ============================================================
-- Expected: 2 rows inserted.

INSERT INTO #Risk_Register_Lab05 (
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
        'Migration exception closed without documented approval',
        4, 4
    ),
    (
        'RISK-002',
        NULL,
        'Source accounts still missing from target at go-live',
        3, 4
    );


-- ============================================================
-- STEP 7C: VERIFY THE RISK REGISTER
-- ============================================================
-- Expected: Scores 16 and 12.

SELECT
    Risk_ID,
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact,
    Likelihood * Impact AS Risk_Score
FROM #Risk_Register_Lab05
ORDER BY Risk_Score DESC;


-- ============================================================
-- STEP 8: REVIEW PROPOSED CONTROL ASSIGNMENT
-- ============================================================
-- Expected: RISK-002, proposed Control C-002.
-- No underlying data is modified.

SELECT
    Risk_ID,
    Control_ID AS Current_Control_ID,
    Risk_Description,
    Likelihood,
    Impact,
    Likelihood * Impact AS Risk_Score,
    'C-002' AS Proposed_Control_ID,
    'Pre-Go-Live Account Reconciliation'
        AS Proposed_Control_Name,
    'Pending Control Owner Approval'
        AS Assignment_Status
FROM #Risk_Register_Lab05
WHERE Control_ID IS NULL;


-- ============================================================
-- STEP 9: VERIFY PROPOSED CONTROL RELATIONSHIP
-- ============================================================
-- Expected:
-- Current Control_ID = NULL
-- Proposed Control_ID = C-002

SELECT
    Risk_ID,
    Control_ID AS Current_Control_ID,
    'C-002' AS Proposed_Control_ID,
    'Pending Control Owner Approval' AS Assignment_Status
FROM #Risk_Register_Lab05
WHERE Risk_ID = 'RISK-002';


-- ============================================================
-- STEP 10: SIMULATE CONTROL ASSIGNMENT APPROVAL
-- ============================================================
-- Approval shown here is a reporting simulation.
-- The risk register remains unchanged.

SELECT
    Risk_ID,
    Control_ID AS Current_Control_ID,
    'C-002' AS Proposed_Control_ID,
    'Pre-Go-Live Account Reconciliation'
        AS Proposed_Control_Name,
    'Approved (Simulated)'
        AS Assignment_Status,
    'Migration Control Owner (Simulated)'
        AS Approved_By
FROM #Risk_Register_Lab05
WHERE Risk_ID = 'RISK-002'
  AND Control_ID IS NULL;


-- ============================================================
-- STEP 11A: UPDATE APPROVED CONTROL ASSIGNMENT
-- ============================================================
-- Expected: 1 row affected.

UPDATE #Risk_Register_Lab05
SET Control_ID = 'C-002'
WHERE Risk_ID = 'RISK-002'
  AND Control_ID IS NULL;


-- ============================================================
-- STEP 11B: VERIFY CONTROL ASSIGNMENT
-- ============================================================
-- Expected:
-- RISK-001 = C-001
-- RISK-002 = C-002

SELECT
    Risk_ID,
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact,
    Likelihood * Impact AS Risk_Score
FROM #Risk_Register_Lab05
ORDER BY Risk_Score DESC;


-- ============================================================
-- STEP 12A: CREATE CONTROL ASSIGNMENT HISTORY
-- ============================================================
-- IMPROVEMENT:
-- Approval time is now documented.
-- The timestamp is fictional, not execution time.
--
-- This is simulated history, not an immutable audit log.

DROP TABLE IF EXISTS #Control_Assignment_History_Lab05;

CREATE TABLE #Control_Assignment_History_Lab05 (
    Change_ID VARCHAR(10) PRIMARY KEY,
    Risk_ID VARCHAR(10),
    Previous_Control_ID VARCHAR(10),
    New_Control_ID VARCHAR(10),
    Change_Reason VARCHAR(200),
    Approved_By VARCHAR(100),
    Approval_Reference VARCHAR(50),
    Approval_Date DATETIME2(0)
);


-- ============================================================
-- STEP 12B: RECORD SIMULATED ASSIGNMENT HISTORY
-- ============================================================
-- Expected: 1 row inserted.
--
-- SIM-APP-002 and its date are fictional.

INSERT INTO #Control_Assignment_History_Lab05 (
    Change_ID,
    Risk_ID,
    Previous_Control_ID,
    New_Control_ID,
    Change_Reason,
    Approved_By,
    Approval_Reference,
    Approval_Date
)
VALUES (
    'CHG-001',
    'RISK-002',
    NULL,
    'C-002',
    'Control assigned following missing-control review',
    'Migration Control Owner (Simulated)',
    'SIM-APP-002',
    '2026-11-20T10:00:00'
);


-- ============================================================
-- STEP 12C: VERIFY ASSIGNMENT HISTORY
-- ============================================================
-- Expected:
-- Previous = NULL
-- New = C-002
-- Approval identity, reference, and date populated.

SELECT
    Change_ID,
    Risk_ID,
    Previous_Control_ID,
    New_Control_ID,
    Change_Reason,
    Approved_By,
    Approval_Reference,
    Approval_Date
FROM #Control_Assignment_History_Lab05
WHERE Risk_ID = 'RISK-002';


-- ============================================================
-- STEP 13: LINK RISK REGISTER TO ASSIGNMENT HISTORY
-- ============================================================
-- Expected: 1 row for RISK-002, Risk Score 12.

SELECT
    R.Risk_ID,
    R.Risk_Description,
    H.Previous_Control_ID,
    R.Control_ID AS Current_Control_ID,
    H.Change_ID,
    H.Change_Reason,
    H.Approved_By,
    H.Approval_Reference,
    H.Approval_Date,
    R.Likelihood,
    R.Impact,
    R.Likelihood * R.Impact AS Risk_Score
FROM #Risk_Register_Lab05 AS R
INNER JOIN #Control_Assignment_History_Lab05 AS H
    ON R.Risk_ID = H.Risk_ID
WHERE R.Risk_ID = 'RISK-002';


-- ============================================================
-- STEP 14: ASSESS CONTROL IMPLEMENTATION STATUS
-- ============================================================
-- Expected:
-- Implementation Not Verified
-- Effectiveness Not Tested
--
-- These labels describe the next required actions.

SELECT
    Risk_ID,
    Control_ID,
    Risk_Description,
    Likelihood,
    Impact,
    Likelihood * Impact AS Risk_Score,
    'Implementation Not Verified'
        AS Control_Implementation_Status,
    'Effectiveness Not Tested'
        AS Control_Test_Status,
    'Verify reconciliation procedure and test results'
        AS Recommended_Action
FROM #Risk_Register_Lab05
WHERE Risk_ID = 'RISK-002';


-- ============================================================
-- STEP 15A: CREATE CONTROL VERIFICATION TABLE
-- ============================================================
-- All evidence fields are created upfront.
-- No ALTER TABLE statements needed later.
--
-- 0 = Not Verified
-- 1 = Verified
--
-- Verification records in this lab are simulated.

DROP TABLE IF EXISTS #Control_Verification_Lab05;

CREATE TABLE #Control_Verification_Lab05 (
    Control_ID VARCHAR(10) PRIMARY KEY,
    Risk_ID VARCHAR(10),

    Implementation_Verified BIT NOT NULL,
    Effectiveness_Verified BIT NOT NULL,

    Implementation_Verified_By VARCHAR(100),
    Implementation_Verification_Method VARCHAR(300),
    Implementation_Evidence_Reference VARCHAR(100),

    Effectiveness_Verified_By VARCHAR(100),
    Effectiveness_Test_Method VARCHAR(300),
    Effectiveness_Test_Result VARCHAR(300),
    Effectiveness_Evidence_Reference VARCHAR(100)
);


-- ============================================================
-- STEP 15B: INSERT INITIAL VERIFICATION RESULTS
-- ============================================================
-- Expected:
-- Implementation = 0
-- Effectiveness = 0

INSERT INTO #Control_Verification_Lab05 (
    Control_ID,
    Risk_ID,
    Implementation_Verified,
    Effectiveness_Verified
)
VALUES (
    'C-002',
    'RISK-002',
    0,
    0
);


-- ============================================================
-- STEP 15C: REVIEW INITIAL VERIFICATION STATUS
-- ============================================================
-- Expected: Both flags = 0.

SELECT
    Control_ID,
    Risk_ID,
    Implementation_Verified,
    Effectiveness_Verified
FROM #Control_Verification_Lab05;


-- ============================================================
-- STEP 16A: REVIEW IMPLEMENTATION VERIFICATION
-- ============================================================
-- IMPROVEMENT:
-- Do not set Implementation_Verified = 1 before
-- supporting evidence is documented.
--
-- Evidence and verification status will be recorded
-- together in Step 17B.
--
-- No UPDATE is performed in this step.


-- ============================================================
-- STEP 16B: IMPLEMENTATION VERIFICATION CHECKPOINT
-- ============================================================
-- Expected at this stage:
-- Implementation_Verified = 0
-- Effectiveness_Verified = 0
--
-- Verification remains pending until Step 17B.
-- Comments only, no database changes.


-- ============================================================
-- STEP 17A: IMPLEMENTATION EVIDENCE REQUIREMENTS
-- ============================================================
-- Before verifying implementation, document:
--
-- 1. Who performed the verification?
-- 2. What method was used?
-- 3. What evidence supports the finding?
--
-- All required fields exist from Step 15A.
-- No ALTER TABLE is required.


-- ============================================================
-- STEP 17B: RECORD IMPLEMENTATION VERIFICATION
-- ============================================================
-- IMPROVEMENT:
-- Save evidence and the verification flag together.
--
-- Expected: 1 row affected.
-- Evidence review is simulated in this exercise.

UPDATE #Control_Verification_Lab05
SET
    Implementation_Verified_By =
        'Migration QA Analyst (Simulated)',

    Implementation_Verification_Method =
        'Reviewed account reconciliation procedure and execution results',

    Implementation_Evidence_Reference =
        'REC-TEST-002',

    Implementation_Verified = 1

WHERE Control_ID = 'C-002'
  AND Implementation_Verified = 0;


-- ============================================================
-- STEP 17C: VERIFY IMPLEMENTATION DOCUMENTATION
-- ============================================================
-- Expected:
-- Implementation_Verified = 1
-- Effectiveness_Verified = 0
-- Evidence reference = REC-TEST-002

SELECT
    Control_ID,
    Risk_ID,
    Implementation_Verified,
    Implementation_Verified_By,
    Implementation_Verification_Method,
    Implementation_Evidence_Reference,
    Effectiveness_Verified
FROM #Control_Verification_Lab05
WHERE Control_ID = 'C-002';


-- ============================================================
-- STEP 18A: REVIEW EFFECTIVENESS VERIFICATION
-- ============================================================
-- IMPROVEMENT:
-- Do not set Effectiveness_Verified = 1 before
-- supporting test evidence is documented.
--
-- Effectiveness verification will occur in Step 19B.
--
-- No UPDATE is performed in this step.


-- ============================================================
-- STEP 18B: EFFECTIVENESS VERIFICATION CHECKPOINT
-- ============================================================
-- Expected at this stage:
-- Implementation_Verified = 1
-- Effectiveness_Verified = 0
--
-- No database changes.


-- ============================================================
-- STEP 19A: EFFECTIVENESS EVIDENCE REQUIREMENTS
-- ============================================================
-- Required documentation:
--
-- 1. Who performed the effectiveness test?
-- 2. What testing method was used?
-- 3. What was the test result?
-- 4. What evidence supports the result?
--
-- Fields already exist from Step 15A.
-- No ALTER TABLE is required.


-- ============================================================
-- STEP 19B: RECORD EFFECTIVENESS VERIFICATION
-- ============================================================
-- IMPROVEMENT:
-- Evidence and Effectiveness_Verified are updated
-- together in one SQL operation.
--
-- Implementation must already be verified.
-- Expected: 1 row affected.
-- Testing evidence is simulated.

UPDATE #Control_Verification_Lab05
SET
    Effectiveness_Verified_By =
        'Migration QA Analyst (Simulated)',

    Effectiveness_Test_Method =
        'Tested whether reconciliation detects missing accounts before go-live',

    Effectiveness_Test_Result =
        'Simulated test successfully identified a missing source account',

    Effectiveness_Evidence_Reference =
        'REC-EFF-002',

    Effectiveness_Verified = 1

WHERE Control_ID = 'C-002'
  AND Implementation_Verified = 1
  AND Effectiveness_Verified = 0;


-- ============================================================
-- STEP 19C: VERIFY EFFECTIVENESS DOCUMENTATION
-- ============================================================
-- Expected:
-- Implementation_Verified = 1
-- Effectiveness_Verified = 1
-- Evidence reference = REC-EFF-002

SELECT
    Control_ID,
    Risk_ID,
    Implementation_Verified,
    Effectiveness_Verified,
    Effectiveness_Verified_By,
    Effectiveness_Test_Method,
    Effectiveness_Test_Result,
    Effectiveness_Evidence_Reference
FROM #Control_Verification_Lab05
WHERE Control_ID = 'C-002';


-- ============================================================
-- STEP 20: PROPOSE RESIDUAL RISK ASSESSMENT
-- ============================================================
-- Expected:
-- Inherent = 12
-- Proposed Residual = 8
-- Pending Risk Owner Review
--
-- Verification alone does not approve the reduction.
-- No underlying data is modified.

SELECT
    R.Risk_ID,
    R.Control_ID,

    R.Likelihood AS Inherent_Likelihood,
    R.Impact AS Inherent_Impact,
    R.Likelihood * R.Impact AS Inherent_Risk_Score,

    2 AS Proposed_Residual_Likelihood,
    R.Impact AS Proposed_Residual_Impact,
    2 * R.Impact AS Proposed_Residual_Risk_Score,

    'Pending Risk Owner Review'
        AS Residual_Assessment_Status

FROM #Risk_Register_Lab05 AS R

INNER JOIN #Control_Verification_Lab05 AS V
    ON R.Risk_ID = V.Risk_ID
   AND R.Control_ID = V.Control_ID

WHERE R.Risk_ID = 'RISK-002'
  AND V.Implementation_Verified = 1
  AND V.Effectiveness_Verified = 1;


-- ============================================================
-- STEP 21: DOCUMENT PROPOSED RISK OWNER DECISION
-- ============================================================
-- Expected:
-- Inherent = 12
-- Proposed Residual = 8
-- Pending Risk Owner Approval
--
-- No underlying data is modified.

SELECT
    R.Risk_ID,
    R.Control_ID,

    R.Likelihood AS Inherent_Likelihood,
    R.Impact AS Inherent_Impact,
    R.Likelihood * R.Impact AS Inherent_Risk_Score,

    2 AS Proposed_Residual_Likelihood,
    R.Impact AS Proposed_Residual_Impact,
    2 * R.Impact AS Proposed_Residual_Risk_Score,

    'Pending Risk Owner Approval'
        AS Approval_Status,

    'Control C-002 passed simulated implementation ' +
    'and effectiveness verification. Proposed likelihood ' +
    'reduction requires risk owner approval.'
        AS Assessment_Justification

FROM #Risk_Register_Lab05 AS R

INNER JOIN #Control_Verification_Lab05 AS V
    ON R.Risk_ID = V.Risk_ID
   AND R.Control_ID = V.Control_ID

WHERE R.Risk_ID = 'RISK-002'
  AND V.Implementation_Verified = 1
  AND V.Effectiveness_Verified = 1;


-- ============================================================
-- STEP 22A: CREATE RESIDUAL RISK APPROVAL TABLE
-- ============================================================
-- IMPROVEMENT:
-- Record who approved, the approval reference,
-- and the simulated approval timestamp.
--
-- Store separately from the original risk register.

DROP TABLE IF EXISTS #Residual_Risk_Approval_Lab05;

CREATE TABLE #Residual_Risk_Approval_Lab05 (
    Risk_ID VARCHAR(10) PRIMARY KEY,
    Proposed_Residual_Likelihood INT,
    Proposed_Residual_Impact INT,
    Approval_Status VARCHAR(30),
    Approved_By VARCHAR(100),
    Approval_Reference VARCHAR(50),
    Approval_Date DATETIME2(0),
    Approval_Reason VARCHAR(300)
);


-- ============================================================
-- STEP 22B: RECORD SIMULATED RISK OWNER APPROVAL
-- ============================================================
-- Expected: 1 row inserted.
--
-- The example approval date is fictional.
-- Approval is for the risk reassessment, not
-- necessarily formal risk acceptance.

INSERT INTO #Residual_Risk_Approval_Lab05 (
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
    'Migration Risk Owner (Simulated)',
    'RISK-APP-002',
    '2026-11-21T11:00:00',
    'Simulated control verification supports the proposed likelihood reduction from 3 to 2.'
);


-- ============================================================
-- STEP 22C: VERIFY RISK OWNER DECISION
-- ============================================================
-- Expected:
-- Residual Score = 8
-- Approval Status = Approved
-- Approver, reference, and timestamp populated.

SELECT
    Risk_ID,
    Proposed_Residual_Likelihood,
    Proposed_Residual_Impact,

    Proposed_Residual_Likelihood *
        Proposed_Residual_Impact
        AS Proposed_Residual_Risk_Score,

    Approval_Status,
    Approved_By,
    Approval_Reference,
    Approval_Date,
    Approval_Reason

FROM #Residual_Risk_Approval_Lab05
WHERE Risk_ID = 'RISK-002';


-- ============================================================
-- STEP 23: LINK APPROVED RESIDUAL RISK TO RISK REGISTER
-- ============================================================
-- Expected:
-- Inherent = 12
-- Approved Residual = 8
-- Approval reference = RISK-APP-002
--
-- Original inherent risk remains unchanged.

SELECT
    R.Risk_ID,
    R.Control_ID,
    R.Risk_Description,

    R.Likelihood AS Inherent_Likelihood,
    R.Impact AS Inherent_Impact,
    R.Likelihood * R.Impact AS Inherent_Risk_Score,

    A.Proposed_Residual_Likelihood AS Residual_Likelihood,
    A.Proposed_Residual_Impact AS Residual_Impact,

    A.Proposed_Residual_Likelihood *
        A.Proposed_Residual_Impact AS Residual_Risk_Score,

    A.Approval_Status,
    A.Approved_By,
    A.Approval_Reference,
    A.Approval_Date

FROM #Risk_Register_Lab05 AS R

INNER JOIN #Residual_Risk_Approval_Lab05 AS A
    ON R.Risk_ID = A.Risk_ID

WHERE R.Risk_ID = 'RISK-002'
  AND A.Approval_Status = 'Approved';


-- ============================================================
-- STEP 24: VALIDATE APPROVED RESIDUAL RISK
-- ============================================================
-- Purpose:
-- Combine control verification and risk owner approval.
--
-- Expected:
-- Assessment_Status = Approved Residual Assessment
--
-- This report checks documented fields.
-- It does not independently authenticate evidence.

SELECT
    R.Risk_ID,
    R.Control_ID,
    R.Risk_Description,

    R.Likelihood * R.Impact AS Inherent_Risk_Score,

    A.Proposed_Residual_Likelihood *
        A.Proposed_Residual_Impact AS Residual_Risk_Score,

    V.Implementation_Verified,
    V.Effectiveness_Verified,

    A.Approval_Status,
    A.Approved_By,
    A.Approval_Reference,
    A.Approval_Date,

    CASE
        WHEN V.Implementation_Verified = 1
         AND V.Effectiveness_Verified = 1
         AND V.Implementation_Evidence_Reference IS NOT NULL
         AND V.Effectiveness_Evidence_Reference IS NOT NULL
         AND A.Approval_Status = 'Approved'
         AND A.Approved_By IS NOT NULL
         AND A.Approval_Reference IS NOT NULL
         AND A.Approval_Date IS NOT NULL
            THEN 'Approved Residual Assessment'

        ELSE 'Review Required'
    END AS Assessment_Status

FROM #Risk_Register_Lab05 AS R

INNER JOIN #Control_Verification_Lab05 AS V
    ON R.Risk_ID = V.Risk_ID
   AND R.Control_ID = V.Control_ID

INNER JOIN #Residual_Risk_Approval_Lab05 AS A
    ON R.Risk_ID = A.Risk_ID

WHERE R.Risk_ID = 'RISK-002';


-- ============================================================
-- STEP 25: CALCULATE APPROVED RISK REDUCTION
-- ============================================================
-- Expected:
-- Inherent Score = 12
-- Residual Score = 8
-- Score Reduction = 4
-- Percentage Reduction = 33.33%
--
-- Percentage represents a change in assessment score,
-- not a measured change in actual financial loss.

SELECT
    R.Risk_ID,
    R.Control_ID,

    R.Likelihood * R.Impact AS Inherent_Risk_Score,

    A.Proposed_Residual_Likelihood *
        A.Proposed_Residual_Impact AS Residual_Risk_Score,

    (R.Likelihood * R.Impact) -
    (A.Proposed_Residual_Likelihood *
        A.Proposed_Residual_Impact)
        AS Risk_Score_Reduction,

    CAST(
        100.0 * (
            (R.Likelihood * R.Impact) -
            (A.Proposed_Residual_Likelihood *
                A.Proposed_Residual_Impact)
        ) / NULLIF(R.Likelihood * R.Impact, 0)
        AS DECIMAL(5,2)
    ) AS Risk_Score_Reduction_Percent,

    A.Approval_Status

FROM #Risk_Register_Lab05 AS R

INNER JOIN #Residual_Risk_Approval_Lab05 AS A
    ON R.Risk_ID = A.Risk_ID

WHERE R.Risk_ID = 'RISK-002'
  AND A.Approval_Status = 'Approved';


-- ============================================================
-- STEP 26: CONSOLIDATED RISK REGISTER SUMMARY
-- ============================================================
-- Expected:
-- RISK-001: Inherent 16, Residual NULL
-- RISK-002: Inherent 12, Residual 8
--
-- LEFT JOIN retains outstanding assessments.

SELECT
    R.Risk_ID,
    R.Control_ID,
    R.Risk_Description,

    R.Likelihood AS Inherent_Likelihood,
    R.Impact AS Inherent_Impact,
    R.Likelihood * R.Impact AS Inherent_Risk_Score,

    CASE
        WHEN R.Likelihood * R.Impact >= 17 THEN 'Critical'
        WHEN R.Likelihood * R.Impact >= 10 THEN 'High'
        WHEN R.Likelihood * R.Impact >= 5 THEN 'Medium'
        ELSE 'Low'
    END AS Inherent_Risk_Severity,

    A.Proposed_Residual_Likelihood AS Residual_Likelihood,
    A.Proposed_Residual_Impact AS Residual_Impact,

    CASE
        WHEN A.Approval_Status = 'Approved'
            THEN A.Proposed_Residual_Likelihood *
                 A.Proposed_Residual_Impact
        ELSE NULL
    END AS Approved_Residual_Risk_Score,

    CASE
        WHEN A.Approval_Status = 'Approved'
            THEN 'Approved'
        ELSE 'Not Assessed / Not Approved'
    END AS Residual_Assessment_Status,

    A.Approval_Reference,
    A.Approval_Date

FROM #Risk_Register_Lab05 AS R

LEFT JOIN #Residual_Risk_Approval_Lab05 AS A
    ON R.Risk_ID = A.Risk_ID

ORDER BY Inherent_Risk_Score DESC;


-- ============================================================
-- STEP 27: IDENTIFY OUTSTANDING RISK ASSESSMENTS
-- ============================================================
-- Expected: RISK-001, Score 16, High.
--
-- Approval Status and Reference remain NULL.

SELECT
    R.Risk_ID,
    R.Control_ID,
    R.Risk_Description,

    R.Likelihood * R.Impact AS Inherent_Risk_Score,

    CASE
        WHEN R.Likelihood * R.Impact >= 17 THEN 'Critical'
        WHEN R.Likelihood * R.Impact >= 10 THEN 'High'
        WHEN R.Likelihood * R.Impact >= 5 THEN 'Medium'
        ELSE 'Low'
    END AS Inherent_Risk_Severity,

    A.Approval_Status,
    A.Approval_Reference,
    A.Approval_Date,

    'Residual Assessment Review Required'
        AS Recommended_Action

FROM #Risk_Register_Lab05 AS R

LEFT JOIN #Residual_Risk_Approval_Lab05 AS A
    ON R.Risk_ID = A.Risk_ID

WHERE A.Risk_ID IS NULL
   OR A.Approval_Status IS NULL
   OR A.Approval_Status <> 'Approved'

ORDER BY Inherent_Risk_Score DESC;


-- ============================================================
-- STEP 28: PRIORITIZE OUTSTANDING RISK ASSESSMENTS
-- ============================================================
-- Expected:
-- RISK-001
-- Score = 16
-- Severity = High
-- Priority = Priority Review

SELECT
    R.Risk_ID,
    R.Control_ID,
    R.Risk_Description,

    R.Likelihood,
    R.Impact,
    R.Likelihood * R.Impact AS Inherent_Risk_Score,

    CASE
        WHEN R.Likelihood * R.Impact >= 17 THEN 'Critical'
        WHEN R.Likelihood * R.Impact >= 10 THEN 'High'
        WHEN R.Likelihood * R.Impact >= 5 THEN 'Medium'
        ELSE 'Low'
    END AS Risk_Severity,

    CASE
        WHEN R.Likelihood * R.Impact >= 17
            THEN 'Immediate Review'
        WHEN R.Likelihood * R.Impact >= 10
            THEN 'Priority Review'
        ELSE 'Standard Review'
    END AS Review_Priority,

    'Obtain control assessment and risk owner decision'
        AS Recommended_Action

FROM #Risk_Register_Lab05 AS R

LEFT JOIN #Residual_Risk_Approval_Lab05 AS A
    ON R.Risk_ID = A.Risk_ID

WHERE A.Risk_ID IS NULL
   OR A.Approval_Status IS NULL
   OR A.Approval_Status <> 'Approved'

ORDER BY Inherent_Risk_Score DESC;


-- ============================================================
-- STEP 29: FINAL MANAGEMENT RISK SUMMARY
-- ============================================================
-- Expected:
-- RISK-001: High, Review Required
-- RISK-002: High inherent, Medium residual, Approved
--
-- No underlying data is modified.

SELECT
    R.Risk_ID,
    R.Control_ID,
    R.Risk_Description,

    R.Likelihood * R.Impact AS Inherent_Risk_Score,

    CASE
        WHEN R.Likelihood * R.Impact >= 17 THEN 'Critical'
        WHEN R.Likelihood * R.Impact >= 10 THEN 'High'
        WHEN R.Likelihood * R.Impact >= 5 THEN 'Medium'
        ELSE 'Low'
    END AS Inherent_Risk_Severity,

    CASE
        WHEN A.Approval_Status = 'Approved'
            THEN A.Proposed_Residual_Likelihood *
                 A.Proposed_Residual_Impact
        ELSE NULL
    END AS Approved_Residual_Risk_Score,

    CASE
        WHEN A.Approval_Status = 'Approved'
            THEN
                CASE
                    WHEN A.Proposed_Residual_Likelihood *
                         A.Proposed_Residual_Impact >= 17
                        THEN 'Critical'
                    WHEN A.Proposed_Residual_Likelihood *
                         A.Proposed_Residual_Impact >= 10
                        THEN 'High'
                    WHEN A.Proposed_Residual_Likelihood *
                         A.Proposed_Residual_Impact >= 5
                        THEN 'Medium'
                    ELSE 'Low'
                END
        ELSE 'Not Assessed'
    END AS Residual_Risk_Severity,

    CASE
        WHEN A.Approval_Status = 'Approved'
            THEN 'Approved'
        ELSE 'Review Required'
    END AS Assessment_Status,

    A.Approval_Reference,
    A.Approval_Date,

    CASE
        WHEN A.Approval_Status = 'Approved'
            THEN 'Monitor approved residual risk'
        ELSE 'Obtain control assessment and risk owner decision'
    END AS Recommended_Action

FROM #Risk_Register_Lab05 AS R

LEFT JOIN #Residual_Risk_Approval_Lab05 AS A
    ON R.Risk_ID = A.Risk_ID

ORDER BY Inherent_Risk_Score DESC;


-- ============================================================
-- STEP 30: FINAL RISK REGISTER VALIDATION
-- ============================================================
-- Expected:
-- Total Risks = 2
-- Approved Assessments = 1
-- Outstanding Assessments = 1

SELECT
    COUNT(*) AS Total_Risks,

    SUM(
        CASE
            WHEN A.Approval_Status = 'Approved'
                THEN 1
            ELSE 0
        END
    ) AS Approved_Assessments,

    SUM(
        CASE
            WHEN A.Approval_Status = 'Approved'
                THEN 0
            ELSE 1
        END
    ) AS Outstanding_Assessments

FROM #Risk_Register_Lab05 AS R

LEFT JOIN #Residual_Risk_Approval_Lab05 AS A
    ON R.Risk_ID = A.Risk_ID;



-- FINAL EVIDENCE INTEGRITY CHECK

SELECT
    Control_ID,
    Implementation_Verified,
    Implementation_Evidence_Reference,
    Effectiveness_Verified,
    Effectiveness_Evidence_Reference
FROM #Control_Verification_Lab05
WHERE Control_ID = 'C-002';





-- ============================================================
-- FINAL LAB 05 SUMMARY
-- ============================================================
--
-- RISK-001
-- Control: C-001
-- Inherent Risk Score: 16 (High)
-- Approved Residual Score: NULL
-- Assessment Status: Review Required
--
-- RISK-002
-- Control: C-002
-- Inherent Risk Score: 12 (High)
-- Approved Residual Score: 8 (Medium)
-- Score Reduction: 4 points (33.33%)
-- Assessment Status: Approved (Simulated)
--
-- CONTROL VERIFICATION
-- Implementation Verified = 1
-- Effectiveness Verified = 1
-- Evidence and verification recorded together.
-- Evidence references are simulated.
--
-- MANAGEMENT SUMMARY
-- Total Risks: 2
-- Approved Assessments: 1
-- Outstanding Assessments: 1
--
-- LEARNING OUTCOMES:
-- Risk identification and prioritization
-- Control mapping and assignment history
-- Evidence-supported verification
-- Approval traceability
-- Inherent versus residual risk
-- Management reporting and outstanding assessments
--
-- FUTURE IMPROVEMENTS:
-- Enforce evidence requirements with CHECK constraints.
-- Centralize risk scoring and severity calculations.
-- Support one control mapped to multiple risks.
-- Add stronger approval and evidence validation rules.
--
-- END OF SQL LAB 05
-- ============================================================
