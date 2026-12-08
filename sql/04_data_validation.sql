
-- ============================================================
-- 04_DATA_VALIDATION.SQL
-- Objective: Validate complaints_clean against complaints_staging
-- Database: DuckDB
-- ============================================================


-- ============================================================
-- 1. CALCULATE VALIDATION METRICS
-- ============================================================

CREATE OR REPLACE TEMP TABLE validation_report AS
WITH

-- V01–V03: Row Counts and Analysis Period
record_counts AS (
    SELECT
        (SELECT COUNT(*) FROM complaints_staging) AS staging_rows,
        (SELECT COUNT(*) FROM complaints_clean) AS clean_rows,
        (
            SELECT COUNT(*)
            FROM complaints_clean
            WHERE date_received IS NULL
               OR date_received < DATE '2024-01-01'
               OR date_received >= DATE '2026-01-01'
        ) AS outside_analysis_period
),


-- V04–V06: Complaint ID Validation
id_metrics AS (
    SELECT
        COUNT(DISTINCT complaint_id) AS distinct_ids,

        COUNT(*) FILTER (
            WHERE complaint_id IS NULL
        ) AS missing_ids,

        COUNT(*) FILTER (
            WHERE complaint_id IS NOT NULL
        ) - COUNT(DISTINCT complaint_id) AS duplicate_ids

    FROM complaints_clean
),


-- V07: Staging IDs not in Clean
staging_missing_ids AS (
    SELECT
        COUNT(*) AS missing_count
    FROM complaints_staging s
    ANTI JOIN complaints_clean c
        ON s.complaint_id = c.complaint_id
),


-- V08: Clean IDs not in Staging
clean_missing_ids AS (
    SELECT
        COUNT(*) AS missing_count
    FROM complaints_clean c
    ANTI JOIN complaints_staging s
        ON c.complaint_id = s.complaint_id
),


-- V09–V10: Company Name Validation
company_metrics AS (
    SELECT
        (
            SELECT COUNT(*)
            FROM complaints_clean
            WHERE company <> TRIM(company)
        ) AS padded_names,

        (
            SELECT COUNT(*)
            FROM complaints_staging s
            JOIN complaints_clean c
                ON s.complaint_id = c.complaint_id
            WHERE TRIM(s.company) IS DISTINCT FROM c.company
        ) AS incorrect_names
),


-- V11 and V14: Forwarding Delay Validation
delay_metrics AS (
    SELECT
        COUNT(*) FILTER (
            WHERE forwarding_delay_days < 0
        ) AS negative_delays,

        COUNT(*) FILTER (
            WHERE forwarding_delay_days IS DISTINCT FROM
                DATE_DIFF(
                    'day',
                    date_received,
                    date_sent_to_company
                )
        ) AS incorrect_delays

    FROM complaints_clean
),


-- V12–V13: Derived Date Validation
date_metrics AS (
    SELECT
        COUNT(*) FILTER (
            WHERE complaint_year IS DISTINCT FROM
                EXTRACT(YEAR FROM date_received)::INTEGER
        ) AS invalid_years,

        COUNT(*) FILTER (
            WHERE complaint_month IS DISTINCT FROM
                DATE_TRUNC('month', date_received)::DATE
        ) AS incorrect_months

    FROM complaints_clean
),


-- V15: Annual Complaint Counts (Staging)
staging_annual AS (
    SELECT
        EXTRACT(YEAR FROM date_received)::INTEGER AS complaint_year,
        COUNT(*) AS complaint_count
    FROM complaints_staging
    GROUP BY 1
),


-- V15: Annual Complaint Counts (Clean)
clean_annual AS (
    SELECT
        complaint_year,
        COUNT(*) AS complaint_count
    FROM complaints_clean
    GROUP BY 1
),


-- V15: Identify Annual Count Differences
annual_metrics AS (
    SELECT
        COUNT(*) AS mismatched_years
    FROM staging_annual s
    FULL OUTER JOIN clean_annual c
        ON s.complaint_year IS NOT DISTINCT FROM c.complaint_year
    WHERE s.complaint_count IS DISTINCT FROM c.complaint_count
),


-- V16: Timeliness Counts in Staging
staging_timeliness AS (
    SELECT
        timely_response::BOOLEAN AS timely_response,
        COUNT(*) AS complaint_count
    FROM complaints_staging
    GROUP BY 1
),


-- V16: Timeliness Counts in Clean
clean_timeliness AS (
    SELECT
        timely_response,
        COUNT(*) AS complaint_count
    FROM complaints_clean
    GROUP BY 1
),


-- V16: Identify Timeliness Count Differences
timeliness_metrics AS (
    SELECT
        COUNT(*) AS mismatched_categories
    FROM staging_timeliness s
    FULL OUTER JOIN clean_timeliness c
        ON s.timely_response IS NOT DISTINCT FROM c.timely_response
    WHERE s.complaint_count IS DISTINCT FROM c.complaint_count
),

-- V17: Unchanged Field Validation
unchanged_field_metrics AS (
    SELECT
        COUNT(*) FILTER (
            WHERE
                s.date_received IS DISTINCT FROM c.date_received
                OR s.product IS DISTINCT FROM c.product
                OR s.subproduct IS DISTINCT FROM c.subproduct
                OR s.issue IS DISTINCT FROM c.issue
                OR s.subissue IS DISTINCT FROM c.subissue
                OR s.state IS DISTINCT FROM c.state
                OR s.submitted_via IS DISTINCT FROM c.submitted_via
                OR s.date_sent_to_company IS DISTINCT FROM c.date_sent_to_company
                OR s.company_response_to_consumer IS DISTINCT FROM c.company_response_to_consumer
                OR s.timely_response::BOOLEAN IS DISTINCT FROM c.timely_response
        ) AS modified_records

    FROM complaints_staging s
    JOIN complaints_clean c
        ON s.complaint_id = c.complaint_id
)

-- ============================================================
-- 2. CONSOLIDATED VALIDATION REPORT
-- ============================================================

SELECT
    validation_test,
    expected,
    actual,

    CASE
        WHEN actual = expected THEN 'PASS'
        ELSE 'FAIL'
    END AS status

FROM (

    -- V01: Snapshot-specific record count.
    -- Expected count is based on the original CFPB snapshot;
    -- a subsequent download may have a different count.
    SELECT
        'V01 - Snapshot row count' AS validation_test,
        8177168::BIGINT AS expected,
        staging_rows::BIGINT AS actual
    FROM record_counts

    UNION ALL

    -- V02: Clean row count
    SELECT
        'V02 - Clean row count',
        staging_rows::BIGINT,
        clean_rows::BIGINT
    FROM record_counts

    UNION ALL

    -- V03: Analysis period (replaces redundant row count difference)
    SELECT
        'V03 - Records outside analysis period',
        0::BIGINT,
        outside_analysis_period::BIGINT
    FROM record_counts

    UNION ALL

    -- V04: Distinct complaint IDs
    SELECT
        'V04 - Distinct complaint IDs',
        r.clean_rows::BIGINT,
        i.distinct_ids::BIGINT
    FROM id_metrics i
    CROSS JOIN record_counts r

    UNION ALL

    -- V05: Missing complaint IDs
    SELECT
        'V05 - Missing complaint IDs',
        0::BIGINT,
        missing_ids::BIGINT
    FROM id_metrics

    UNION ALL

    -- V06: Duplicate complaint IDs
    SELECT
        'V06 - Duplicate complaint IDs',
        0::BIGINT,
        duplicate_ids::BIGINT
    FROM id_metrics

    UNION ALL

    -- V07: Staging IDs missing from clean
    SELECT
        'V07 - Staging IDs missing from clean',
        0::BIGINT,
        missing_count::BIGINT
    FROM staging_missing_ids

    UNION ALL

    -- V08: Clean IDs missing from staging
    SELECT
        'V08 - Clean IDs missing from staging',
        0::BIGINT,
        missing_count::BIGINT
    FROM clean_missing_ids

    UNION ALL

    -- V09: Padded company names
    SELECT
        'V09 - Padded company names',
        0::BIGINT,
        padded_names::BIGINT
    FROM company_metrics

    UNION ALL

    -- V10: Incorrect company name transformations
    SELECT
        'V10 - Incorrect company name transformations',
        0::BIGINT,
        incorrect_names::BIGINT
    FROM company_metrics

    UNION ALL

    -- V11: Negative forwarding delays
    SELECT
        'V11 - Negative forwarding delays',
        0::BIGINT,
        negative_delays::BIGINT
    FROM delay_metrics

    UNION ALL

    -- V12: Invalid complaint years
    SELECT
        'V12 - Invalid complaint years',
        0::BIGINT,
        invalid_years::BIGINT
    FROM date_metrics

    UNION ALL

    -- V13: Incorrect complaint months
    SELECT
        'V13 - Incorrect complaint months',
        0::BIGINT,
        incorrect_months::BIGINT
    FROM date_metrics

    UNION ALL

    -- V14: Incorrect forwarding delays
    SELECT
        'V14 - Incorrect forwarding delays',
        0::BIGINT,
        incorrect_delays::BIGINT
    FROM delay_metrics

    UNION ALL

    -- V15: Annual complaint count mismatches
    SELECT
        'V15 - Annual complaint count mismatches',
        0::BIGINT,
        mismatched_years::BIGINT
    FROM annual_metrics

    UNION ALL

    -- V16: Timeliness count mismatches
    SELECT
        'V16 - Timeliness count mismatches',
        0::BIGINT,
        mismatched_categories::BIGINT
    FROM timeliness_metrics

    UNION ALL

    -- V17: Unchanged fields
    SELECT
        'V17 - Unchanged field modifications',
        0::BIGINT,
        modified_records::BIGINT
    FROM unchanged_field_metrics

) AS validation_results

ORDER BY validation_test;

-- Display and export the same validation results.
-- Run from the repository root; data/processed/ must exist.
SELECT *
FROM validation_report
ORDER BY validation_test;

COPY (
    SELECT *
    FROM validation_report
    ORDER BY validation_test
) TO 'data/processed/validation_results.csv' (FORMAT CSV, HEADER);
