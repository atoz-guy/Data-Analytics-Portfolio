# Utility Migration Risk & Controls Monitor

**Independent Proof of Concept – Utility Migration Governance Scenario**

![Migration Risk & Controls dashboard](evidence/03-dashboard.png)

## Project Overview

Following a conversation with representatives from Balboa Bay Partners at a San Diego Workforce Partnership event, I built a proof of concept around a fictional utility migration scenario to better understand how data analytics, governance, risk management, and business intelligence can support complex technology transformations.

The project demonstrates a structured approach to identifying migration discrepancies, investigating exceptions, validating controls, monitoring remediation, and communicating outstanding risks to management.

## Technologies Used

- Microsoft SQL Server and SQL Server Management Studio
- SQL reporting views and validation queries
- Microsoft Power BI
- Risk assessment and control testing methodologies

## Key Capabilities

1. **Account Reconciliation:** Identify matched, missing, and unexpected accounts.
2. **Data Quality Validation:** Assess and standardize legacy status values.
3. **Exception Management:** Document investigation outcomes and simulated approvals.
4. **Control Testing:** Identify exceptions closed without required approval references.
5. **Remediation Verification:** Record implementation and effectiveness testing.
6. **Risk Reporting:** Compare inherent and approved residual risk.
7. **Executive Dashboard:** Present findings, supporting records, and recommended management actions.

## Report Walkthrough

The Power BI report has seven pages. These are the four that carry the findings, plus one showing how the dashboard filters.

**Project Purpose:** what the project is and who it was prepared for.

![Project Purpose page](evidence/01-project-purpose.png)

**Executive Summary:** the readiness decision, outstanding items, and recommended management actions.

![Executive Summary page](evidence/02-executive-summary.png)

**Risk & Controls Dashboard:** completeness, reconciliation, data quality, control test results, remediation, and inherent vs. residual risk. It is shown at the top of this page.

**Detail Registers:** the exception investigation and risk assessment records behind the dashboard.

![Detail Registers page](evidence/04-detail-registers.png)

**Cross-filtering:** clicking the failed C-001 result filters the page to the exception behind it (EXC-002).

![Dashboard filtered to the failed control](evidence/05-cross-filter.png)

The remaining pages (Potential Business Value, My Motivation, and Collaboration & Next Steps) explain why I built the project and how the approach could be used.

## Demonstration Results

| Indicator | Result |
|---|---|
| Migration completeness | 75% |
| Expected accounts missing | 1 |
| Unexpected target accounts | 1 |
| Control C-001 outcomes | 2 Pass, 1 Fail, 1 Not Applicable |
| Remediation verification | 1 Verified |
| High inherent risks | 2 |
| Residual risk assessment requiring management attention | RISK-001 |

*Results are based on a small demonstration dataset of 4 expected accounts.*

**Management conclusion:** Further Review Required.

The demonstration does not establish migration production readiness.

## Testing

The project includes positive and negative tests of the approval-reference validation rule, demonstrating the expected pass and fail behavior.

These tests do not verify approval authenticity or constitute complete end-to-end production testing.

## Potential Business Value

The framework could be adapted to support migration reconciliation, quality assurance, exception monitoring, control validation, and client-facing management reporting.

Actual adoption would require understanding the organization's requirements, authorized data sources, governance practices, and operational environment.

## What I Learned

- Row counts alone can hide problems: both systems had four records, but one account was missing and one was unexpected.
- Mapping a control to a risk doesn't prove it reduces that risk. I lowered a residual score only after the control passed implementation and effectiveness checks with recorded evidence.
- Keeping the inherent score and the historical control failure visible, rather than overwriting them, gives management and auditors an honest record of what happened and what was fixed.

## How the Project Was Built

A series of SQL labs simulates the data validation work done when a utility moves customer data from a legacy Customer Information System (CIS) to a modern platform such as SAP. Each lab finds a different kind of migration risk, checks it with SQL, and documents the results the way a consulting validation report would.

## SQL Labs

| Lab | Topic | Key Skills | Status |
|---|---|---|---|
| [Lab 01](sql-labs/Balboa_Lab01_Account_Validation.sql) | Account Reconciliation & Validation | `LEFT JOIN` reconciliation, `IS NULL` exception detection | Complete |
| [Lab 02](sql-labs/Balboa_Lab02_Account_Status_Validation.sql) | Account Status Validation | Data profiling, `TRIM`, `LEN` vs `DATALENGTH`, safe `UPDATE`s, before/after change log | Complete |
| [Lab 03](sql-labs/Balboa_Lab03_Migration_Exception_Report.sql) | Migration Exception Report | `CASE WHEN` classification, exception tracking table, guarded status `UPDATE`s, multi-table `JOIN` validation | Complete |
| [Lab 04](sql-labs/Balboa_Lab04_Control_Validation.sql) | Migration Risk & Control Validation | Control testing, `GROUP BY CASE` summaries, pass-rate math with `NULLIF`, remediation tracking table, `BIT` verification gates, `UPDATE ... FROM ... JOIN` | Complete |
| [Lab 05](sql-labs/Balboa_Lab05_Risk_Scoring.sql) | Risk Scoring & Prioritization | Likelihood × impact scoring, `CASE` severity bands, CTEs, risk register, control assignment history, evidence-gated `BIT` verification, inherent vs residual risk, `LEFT JOIN` outstanding-assessment reporting | Complete |
| Lab 06 (`Balboa_Lab06_Remediation_Tracking.sql`) | Remediation Tracking | | Planned |
| Lab 07 (`Balboa_Lab07_Management_Reporting.sql`) | Management Reporting | | Planned |

### Power BI Reporting and Control Testing

| Script | Purpose |
|---|---|
| [Power BI Reporting & Validation](sql-labs/Balboa_PowerBI_Reporting_and_Validation.sql) | Creates the `BalboaBayPartners` database and the reporting views (`vw_*`) the Power BI report reads from |
| [Step 17: Control Acceptance Tests](sql-labs/Balboa_LabStep17_Control_Acceptance_Tests.sql) | Negative and positive tests of control C-001: a resolved exception with no approval reference fails, one with a reference passes. Uses an isolated table variable, so reporting data isn't changed |

The seven-page [Power BI report](power-bi/Balboa_Power_BI_Report.pbix) turns those views into a migration risk dashboard: completeness, account reconciliation, data quality, control test results, remediation and risk scores.

### Lab 01: Account Reconciliation & Validation
I compared the account IDs in the legacy and target systems to see which accounts were missing and which showed up unexpectedly.

**Key finding:** Both systems had four records, but account 1003 was missing from the target and account 1005 showed up unexpectedly. If I had only checked the row counts, I would have missed both.

### Lab 02: Account Status Validation
I checked the legacy status values for abbreviations, typos, and extra spaces. I cleaned up a working copy so I could compare the results with the original data.

**Key finding:** My first check using `<>` missed a correction (account 1005) because SQL Server treats values that differ only by trailing spaces as equal in that comparison. When I added `DATALENGTH`, the validation picked up all three corrections. You can see the difference in Steps 19 and 20.

### Lab 03: Migration Exception Report
I found that account 1002 was Active in the legacy data and Inactive in the target. I logged the mismatch and tracked it from investigation through approval and resolution.

**Key finding:** In the simulated investigation, the account had been canceled with authorization after the migration snapshot. That explained the mismatch, so I resolved the exception without changing the customer data. The SQL also checked that each step was complete before moving to the next. For example, closure required both an approver and an approval reference. The evidence and approvals were simulated.

### Lab 04: Migration Risk & Control Validation
I tested C-001, which requires a documented approval reference for every resolved exception. Of the four exceptions I reviewed, two passed, one failed, and one didn't apply. That gave me a 66.67% pass rate across the three exceptions the control applied to.

**Key finding:** EXC-002 failed because its original approval wasn't documented. I tracked the fix under REM-001 and closed it after confirming the corrective control was in place and had been independently tested. I left the original approval reference blank (`NULL`), so the report still shows **Historical Control Failure** and **Not Documented**. An auditor can see what was missing at the time and what was done to fix it. All approvals and verifications were simulated.

### Lab 05: Risk Scoring & Prioritization
I scored two migration risks with likelihood × impact and built a risk register. RISK-001 (an exception closed without documented approval) scored 16, and RISK-002 (source accounts still missing at go-live) scored 12. Both are High. RISK-002 had no control mapped to it, so I proposed and assigned C-002 (pre-go-live account reconciliation) and recorded the change in an assignment history table.

**Key finding:** Mapping a control doesn't prove it reduces risk. I only lowered RISK-002's likelihood after C-002 passed both implementation and effectiveness checks, and I recorded each check's evidence in the same update as its verified flag. The risk owner then approved a residual score of 8 (Medium), a 4-point (33.33%) drop in the assessment score. The original inherent score stays unchanged in the register, and RISK-001 still shows as an outstanding assessment. All evidence and approvals were simulated.

## Documentation

- [Business Requirements](documentation/Business_Requirements.md): what the validation work must prove, and what's in and out of scope
- [Data Dictionary](documentation/Data_Dictionary.md): every table and column used in the labs
- [Management Summary](documentation/Balboa_Bay_Partners_Summary.docx) (Word): Milestone 1 findings, recommendations and go-live decision

## Approach

Each lab follows the same pattern:
1. **Inspect:** look at the source data before changing anything.
2. **Detect:** write queries that surface exceptions.
3. **Correct:** fix a working copy, never the original.
4. **Validate:** prove the result with expected outcomes stated before each query.
5. **Document:** summarize findings, assumptions and limitations honestly.

## Project Structure

```
balboa-utility-migration-risk-monitor/
├── sql-labs/        SQL validation labs (T-SQL)
├── data/            Sample datasets (coming soon)
├── power-bi/        Power BI risk dashboard (.pbix)
├── documentation/   Business requirements, data dictionary and management summary
└── evidence/        Power BI report screenshots
```

## How to Run

The labs use SQL Server temporary tables (`#table`), so they need no database setup. Open any `.sql` file in SSMS or Azure Data Studio and run it top to bottom. Each step lists its expected result in the comments.

The Power BI reporting script is different: it creates a real `BalboaBayPartners` database with tables and views. Run it before opening the `.pbix` file in Power BI Desktop, and point the report at your own SQL Server instance if prompted.

*Requires SQL Server 2017+ (for `TRIM()`).*

## Project Scope and Disclaimer

This project was developed independently for learning and portfolio purposes.

All data, approvals, exceptions, and scenarios are fictional or simulated. The project was not commissioned, reviewed, or endorsed by Balboa Bay Partners, and it does not represent findings about the company or its clients.
