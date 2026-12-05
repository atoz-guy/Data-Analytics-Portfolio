-- =====================================================
-- BALBOA BAY PARTNERS
-- STEP 17: CONTROL C-001 ACCEPTANCE TESTING
-- NEGATIVE AND POSITIVE TEST SCENARIOS
-- =====================================================
-- Test 17A: Missing Approval Reference -> Fail
-- Test 17B: Approval Reference Present -> Pass
--
-- Purpose:
-- Validate the approval documentation control logic.
-- Preserve original reporting records.
--
-- All test records are fictional.
-- =====================================================




USE BalboaBayPartners;
GO

-- Create an isolated test record.
-- This does not modify existing reporting tables.



DECLARE @Test_Exceptions TABLE (
    Exception_ID VARCHAR(10),
    Operational_Status VARCHAR(30),
    Approval_Reference VARCHAR(100)
);

INSERT INTO @Test_Exceptions
VALUES ('TEST-001', 'Resolved', NULL);

SELECT
    Exception_ID,
    Operational_Status,
    Approval_Reference,
    CASE
        WHEN Operational_Status = 'Resolved'
             AND NULLIF(TRIM(Approval_Reference), '') IS NULL
            THEN 'Fail'
        WHEN Operational_Status = 'Resolved'
            THEN 'Pass'
        ELSE 'Not Applicable'
    END AS Control_Test_Result
FROM @Test_Exceptions;


USE BalboaBayPartners;
GO

DECLARE @Test_Exceptions TABLE (
    Exception_ID VARCHAR(10),
    Operational_Status VARCHAR(30),
    Approval_Reference VARCHAR(100)
);

INSERT INTO @Test_Exceptions
VALUES ('TEST-001', 'Resolved', 'TEST-APP-001');

SELECT
    Exception_ID,
    Operational_Status,
    Approval_Reference,
    CASE
        WHEN Operational_Status = 'Resolved'
             AND NULLIF(TRIM(Approval_Reference), '') IS NULL
            THEN 'Fail'
        WHEN Operational_Status = 'Resolved'
            THEN 'Pass'
        ELSE 'Not Applicable'
    END AS Control_Test_Result
FROM @Test_Exceptions;





