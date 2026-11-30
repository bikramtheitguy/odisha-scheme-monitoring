-- Step 11: data quality rules register (C03)
-- Severity: Error = fix or explain before approval; Warning = review.
-- Severity levels are example/assumed. targets_issue = issue types in the answer key.
USE OISS_Practice;
GO
IF OBJECT_ID(N'meta.dq_rule', N'U') IS NULL
CREATE TABLE meta.dq_rule (
    rule_id          NVARCHAR(10)  NOT NULL CONSTRAINT pk_dq_rule PRIMARY KEY,
    rule_name        NVARCHAR(200) NOT NULL,
    dimension        NVARCHAR(50)  NOT NULL CONSTRAINT ck_dq_dim CHECK (dimension IN
        (N'Accuracy', N'Completeness', N'Uniqueness', N'Consistency', N'Timeliness', N'Validity')),
    severity         NVARCHAR(20)  NOT NULL CONSTRAINT ck_dq_sev CHECK (severity IN (N'Error', N'Warning')),
    check_logic      NVARCHAR(400) NOT NULL,
    threshold        NVARCHAR(100) NOT NULL,
    threshold_source NVARCHAR(200) NOT NULL,
    targets_issue    NVARCHAR(400) NOT NULL,
    status           NVARCHAR(20)  NOT NULL CONSTRAINT ck_dq_status CHECK (status IN (N'Built', N'Planned'))
);
GO
INSERT INTO meta.dq_rule
SELECT v.* FROM (VALUES
 (N'DQ01', N'Keep latest version', N'Uniqueness', N'Error', N'Keep Revised over Provisional, then latest received; set duplicates aside', N'-', N'Rule definition', N'revision; exact-duplicate', N'Built'),
 (N'DQ02', N'Outlier', N'Accuracy', N'Warning', N'Modified z-score of achieved/target within scheme, year and level; rows without target: unit time series, value at least 3x or at most one-third of median', N'|M| > 3.5; fallback 3x', N'Iglewicz and Hoaglin 1993 (NIST handbook); 3x example/assumed', N'outlier-extra-digit; unit-error-lakh', N'Planned'),
 (N'DQ03', N'Negative value', N'Validity', N'Error', N'Achieved or target below zero', N'< 0', N'Rule definition', N'negative-value', N'Planned'),
 (N'DQ04', N'Blank value', N'Completeness', N'Error', N'Achieved value blank in a submitted row', N'-', N'Rule definition', N'blank-value', N'Planned'),
 (N'DQ05', N'Missing submission', N'Completeness', N'Error', N'No row for an expected unit, scheme and year', N'-', N'Rule definition', N'missing-submission; not-yet-received', N'Planned'),
 (N'DQ06', N'Achieved above target', N'Validity', N'Warning', N'Achieved value greater than target', N'ratio > 1', N'Rule definition', N'achieved-exceeds-target', N'Planned'),
 (N'DQ07', N'Cumulative decrease', N'Consistency', N'Error', N'A cumulative stock lower than the previous year', N'-', N'Rule definition', N'cumulative-decrease', N'Planned'),
 (N'DQ08', N'Unknown geography', N'Validity', N'Error', N'Place name not in the master after alias mapping, or at the wrong level', N'-', N'Rule definition', N'unit-name-not-in-master; district-spelling-inconsistent; geography-not-a-district; old-ulb-name-after-upgrade', N'Planned'),
 (N'DQ09', N'Wrong period', N'Validity', N'Error', N'Calendar-year or part-year figures in a financial-year return', N'-', N'Rule definition', N'calendar-year-in-fy-return; part-year-period', N'Planned'),
 (N'DQ10', N'Late or undated', N'Timeliness', N'Warning', N'Received after the due date, or no received date', N'-', N'Due dates in the data (simulated)', N'missing-received-date', N'Planned'),
 (N'DQ11', N'Urban counted in block', N'Consistency', N'Warning', N'Block figure includes the ULBs inside it', N'-', N'Rule definition', N'urban-included-in-block; new-ulb-counted-in-parent-block', N'Planned'),
 (N'DQ12', N'District return mismatch', N'Consistency', N'Warning', N'District return differs from the sum of its units, leaves out urban, or repeats last year', N'difference > 1%', N'Example/assumed', N'return-differs-from-unit-sum; district-return-excludes-urban; stale-copy-of-previous-year', N'Planned'),
 (N'DQ13', N'Zero for not applicable', N'Validity', N'Warning', N'Zero reported where the scheme does not apply to that unit', N'-', N'Scheme coverage in the master', N'zero-for-not-applicable', N'Planned'),
 (N'DQ14', N'Outside validity dates', N'Validity', N'Error', N'Figures after a scheme ended, or from an entity outside its valid dates; definition changes flagged', N'-', N'Scheme and entity dates in the masters', N'carried-forward-after-scheme-end; predecessor-entity-part-year; definition-change', N'Planned')
) AS v (rule_id, rule_name, dimension, severity, check_logic, threshold, threshold_source, targets_issue, status)
WHERE NOT EXISTS (SELECT 1 FROM meta.dq_rule AS r WHERE r.rule_id = v.rule_id);
GO
-- Check: expect Accuracy 1, Completeness 2, Consistency 3, Timeliness 1, Uniqueness 1, Validity 6
SELECT dimension, COUNT(*) AS rules,
       SUM(CASE WHEN status = N'Built' THEN 1 ELSE 0 END) AS built
FROM meta.dq_rule GROUP BY dimension ORDER BY dimension;