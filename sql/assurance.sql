-- Transparent screening rules for quarterly local-authority observations.
-- These are review prompts only; they are not findings of error or misconduct.

CREATE OR REPLACE TEMP VIEW keyed AS
SELECT observations.*,
    COUNT(*) OVER (
        PARTITION BY authority, period, question_number, row_ident, col_ident, collate_id
    ) AS duplicate_count
FROM observations;

CREATE OR REPLACE TEMP VIEW prior_year AS
SELECT authority, question_number, row_ident, col_ident, collate_id,
       quarter_start, MAX(value) AS previous_year_value
FROM keyed
GROUP BY authority, question_number, row_ident, col_ident, collate_id, quarter_start
HAVING COUNT(*) = 1;

CREATE OR REPLACE TEMP VIEW compared AS
SELECT
    current.authority, current.period, current.quarter_start,
    current.question_number, current.question_text, current.collate_text,
    current.row_label, current.col_label, current.value,
    current.row_ident, current.col_ident, current.collate_id,
    current.duplicate_count, prior.previous_year_value,
    CASE
        WHEN current.value IS NULL OR prior.previous_year_value IS NULL THEN NULL
        ELSE ABS(current.value - prior.previous_year_value)
             / GREATEST(ABS(prior.previous_year_value), 1.0)
    END AS relative_change_pct
FROM keyed AS current
LEFT JOIN prior_year AS prior
    ON current.authority = prior.authority
    AND current.question_number = prior.question_number
    AND current.row_ident IS NOT DISTINCT FROM prior.row_ident
    AND current.col_ident IS NOT DISTINCT FROM prior.col_ident
    AND current.collate_id IS NOT DISTINCT FROM prior.collate_id
    AND CAST(prior.quarter_start AS DATE)
        = CAST(current.quarter_start AS DATE) - INTERVAL '1 year';

CREATE OR REPLACE TEMP VIEW review_flags AS
SELECT authority, period, quarter_start, question_number, question_text,
       row_label, col_label, value, previous_year_value, relative_change_pct,
       'Missing numeric value' AS flag_type,
       'The source row has no value that can be parsed as a number.' AS explanation
FROM compared
WHERE value IS NULL

UNION ALL

SELECT authority, period, quarter_start, question_number, question_text,
       row_label, col_label, value, previous_year_value, relative_change_pct,
       'Duplicate reporting key' AS flag_type,
       'More than one row shares this authority-period-question-row-column key.' AS explanation
FROM compared
WHERE duplicate_count > 1

UNION ALL

SELECT authority, period, quarter_start, question_number, question_text,
       row_label, col_label, value, previous_year_value, relative_change_pct,
       'Large year-on-year change' AS flag_type,
       'Same-quarter value changed by at least 50%; check definitions and source notes.' AS explanation
FROM compared
WHERE relative_change_pct >= 0.50;

CREATE OR REPLACE TEMP VIEW authority_summary AS
SELECT
    authority,
    MAX(quarter_start) AS latest_period,
    COUNT(*) AS observations,
    SUM(CASE WHEN value IS NULL THEN 1 ELSE 0 END) AS missing_values,
    ROUND(100.0 * SUM(CASE WHEN value IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2)
        AS missing_rate_pct,
    SUM(CASE WHEN duplicate_count > 1 THEN 1 ELSE 0 END) AS duplicate_rows,
    SUM(CASE WHEN relative_change_pct >= 0.50 THEN 1 ELSE 0 END) AS yoy_change_flags,
    SUM(CASE WHEN value IS NULL THEN 1 ELSE 0 END)
      + SUM(CASE WHEN duplicate_count > 1 THEN 1 ELSE 0 END)
      + SUM(CASE WHEN relative_change_pct >= 0.50 THEN 1 ELSE 0 END) AS review_flag_count
FROM compared
GROUP BY authority;

