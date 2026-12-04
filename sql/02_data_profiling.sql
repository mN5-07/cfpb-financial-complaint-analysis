-- COMPLAINTS DATASET: EXPLORATORY DATA PROFILING
-- Source table: complaints_staging
-- Database: DuckDB


-- P01 — GENERAL TABLE INVESTIGATION

SUMMARIZE complaints_staging;


-- P02 — DISTINCT COMPLAINT IDS

SELECT
    COUNT(DISTINCT complaint_id) AS unique_complaints,
    COUNT(*) AS total_records,
    COUNT(*) - COUNT(DISTINCT complaint_id) AS non_distinct_records
FROM complaints_staging;


-- P03 — DUPLICATE COMPLAINT IDS

SELECT
    complaint_id,
    COUNT(*) AS occurrences,
    COUNT(*) - 1 AS excess_records
FROM complaints_staging
WHERE complaint_id IS NOT NULL
GROUP BY complaint_id
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;


-- P04 — MISSING VALUES
-- Missing-value counts and percentages per column

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) - COUNT(COLUMNS(*)) AS "\0_nulls",
    ROUND(
        100.0 * (COUNT(*) - COUNT(COLUMNS(*)))
        / NULLIF(COUNT(*), 0),
        2
    ) AS "\0_null_pct"
FROM complaints_staging;


-- P05 — CATEGORICAL VALUE DISTRIBUTIONS

SELECT product, COUNT(*) AS frequency
FROM complaints_staging
GROUP BY product
ORDER BY frequency DESC;

SELECT subproduct, COUNT(*) AS frequency
FROM complaints_staging
GROUP BY subproduct
ORDER BY frequency DESC;

SELECT issue, COUNT(*) AS frequency
FROM complaints_staging
GROUP BY issue
ORDER BY frequency DESC;

SELECT subissue, COUNT(*) AS frequency
FROM complaints_staging
GROUP BY subissue
ORDER BY frequency DESC;

SELECT company_public_response, COUNT(*) AS frequency
FROM complaints_staging
GROUP BY company_public_response
ORDER BY frequency DESC;

SELECT company, COUNT(*) AS frequency
FROM complaints_staging
GROUP BY company
ORDER BY frequency DESC
LIMIT 20;

SELECT state, COUNT(*) AS frequency
FROM complaints_staging
GROUP BY state
ORDER BY frequency DESC;

SELECT tags, COUNT(*) AS frequency
FROM complaints_staging
GROUP BY tags
ORDER BY frequency DESC
LIMIT 20;

SELECT submitted_via, COUNT(*) AS frequency
FROM complaints_staging
GROUP BY submitted_via
ORDER BY frequency DESC;

SELECT company_response_to_consumer, COUNT(*) AS frequency
FROM complaints_staging
GROUP BY company_response_to_consumer
ORDER BY frequency DESC;

SELECT timely_response, COUNT(*) AS frequency
FROM complaints_staging
GROUP BY timely_response
ORDER BY frequency DESC NULLS LAST;


-- P06 — WHITESPACE-ONLY VALUES
-- Identify strings containing only whitespace

SELECT
    COUNT(
        CASE
            WHEN COLUMNS(* EXCLUDE (
                complaint_id,
                date_received,
                date_sent_to_company,
                timely_response
            )) IS NOT NULL
            AND TRIM(
                COLUMNS(* EXCLUDE (
                    complaint_id,
                    date_received,
                    date_sent_to_company,
                    timely_response
                ))
            ) = ''
            THEN 1
        END
    ) AS "\0_whitespace_only"
FROM complaints_staging;


-- P07 — CHRONOLOGICAL INCONSISTENCIES

SELECT
    COUNT(*) AS chronological_inconsistencies
FROM complaints_staging
WHERE date_sent_to_company < date_received;


-- Inspect inconsistent records

SELECT
    complaint_id,
    date_received,
    date_sent_to_company
FROM complaints_staging
WHERE date_sent_to_company < date_received
LIMIT 100;


-- P08 — COLUMN CARDINALITY

SELECT
    COUNT(DISTINCT COLUMNS(*)) AS "\0_cardinality"
FROM complaints_staging;


-- P09 — PRODUCT AND ISSUE CLASSIFICATION BY YEAR

-- Product counts by year

SELECT
    EXTRACT(YEAR FROM date_received) AS complaint_year,
    product,
    COUNT(*) AS complaint_count
FROM complaints_staging
GROUP BY
    EXTRACT(YEAR FROM date_received),
    product
ORDER BY
    complaint_year,
    complaint_count DESC;


-- Product and issue combinations by year

SELECT
    EXTRACT(YEAR FROM date_received) AS complaint_year,
    product,
    issue,
    COUNT(*) AS complaint_count
FROM complaints_staging
GROUP BY
    EXTRACT(YEAR FROM date_received),
    product,
    issue
ORDER BY
    complaint_year,
    product,
    complaint_count DESC;


-- P10 — LEADING AND TRAILING SPACES
-- Detect inconsistent categorical labels

SELECT
    COUNT(
        CASE
            WHEN COLUMNS(* EXCLUDE (
                complaint_id,
                date_received,
                date_sent_to_company,
                timely_response
            )) IS NOT NULL
            AND COLUMNS(* EXCLUDE (
                complaint_id,
                date_received,
                date_sent_to_company,
                timely_response
            )) <> TRIM(
                COLUMNS(* EXCLUDE (
                    complaint_id,
                    date_received,
                    date_sent_to_company,
                    timely_response
                ))
            )
            THEN 1
        END
    ) AS "\0_whitespace_padded"
FROM complaints_staging;


-- Inspect affected company names

SELECT
    company,
    TRIM(company) AS trimmed_company,
    COUNT(*) AS frequency
FROM complaints_staging
WHERE company IS NOT NULL
  AND company <> TRIM(company)
GROUP BY
    company,
    TRIM(company)
ORDER BY frequency DESC;


-- P11 — FORWARDING DELAY DISTRIBUTION
-- Calculate days between receipt and forwarding

WITH forwarding_delays AS (
    SELECT
        complaint_id,
        DATE_DIFF(
            'day',
            date_received,
            date_sent_to_company
        ) AS forwarding_delay_days
    FROM complaints_staging
    WHERE date_received IS NOT NULL
      AND date_sent_to_company IS NOT NULL
)

SELECT
    COUNT(*) AS valid_date_pairs,

    MIN(forwarding_delay_days) AS minimum_delay_days,

    MAX(forwarding_delay_days) AS maximum_delay_days,

    ROUND(AVG(forwarding_delay_days), 2) AS mean_delay_days,

    MEDIAN(forwarding_delay_days) AS median_delay_days,

    ROUND(
        QUANTILE_CONT(forwarding_delay_days, 0.95),
        2
    ) AS percentile_95,

    ROUND(
        QUANTILE_CONT(forwarding_delay_days, 0.99),
        2
    ) AS percentile_99,

    COUNT(*) FILTER (
        WHERE forwarding_delay_days > 30
    ) AS delays_over_30_days,

    COUNT(*) FILTER (
        WHERE forwarding_delay_days > 365
    ) AS delays_over_365_days

FROM forwarding_delays;


-- P12 — TIMELINESS VS. COMPANY RESPONSE OUTCOME

SELECT
    company_response_to_consumer,
    timely_response,
    COUNT(*) AS complaint_count
FROM complaints_staging
GROUP BY
    company_response_to_consumer,
    timely_response
ORDER BY
    company_response_to_consumer,
    timely_response NULLS LAST;


-- Optional: Examine the relationship as percentages
-- within each response outcome.

SELECT
    company_response_to_consumer,
    timely_response,
    COUNT(*) AS complaint_count,

    ROUND(
        100.0 * COUNT(*)
        / NULLIF(
            SUM(COUNT(*)) OVER (
                PARTITION BY company_response_to_consumer
            ),
            0
        ),
        2
    ) AS percentage_within_response_outcome

FROM complaints_staging
GROUP BY
    company_response_to_consumer,
    timely_response
ORDER BY
    company_response_to_consumer,
    timely_response NULLS LAST;


-- P13 — PRODUCT-ISSUE CLASSIFICATION COMPARABILITY
-- Compare annual product-issue combinations

-- Compare 2024 and 2025 side by side.

SELECT
    product,
    issue,

    COUNT(*) FILTER (
        WHERE EXTRACT(YEAR FROM date_received) = 2024
    ) AS complaints_2024,

    COUNT(*) FILTER (
        WHERE EXTRACT(YEAR FROM date_received) = 2025
    ) AS complaints_2025

FROM complaints_staging

WHERE EXTRACT(YEAR FROM date_received) IN (2024, 2025)

GROUP BY
    product,
    issue

ORDER BY
    product,
    complaints_2025 DESC;


-- Isolate combinations absent from either year.

WITH annual_combinations AS (
    SELECT
        product,
        issue,

        COUNT(*) FILTER (
            WHERE EXTRACT(YEAR FROM date_received) = 2024
        ) AS complaints_2024,

        COUNT(*) FILTER (
            WHERE EXTRACT(YEAR FROM date_received) = 2025
        ) AS complaints_2025

    FROM complaints_staging

    WHERE EXTRACT(YEAR FROM date_received) IN (2024, 2025)

    GROUP BY
        product,
        issue
)

SELECT
    product,
    issue,
    complaints_2024,
    complaints_2025,

    CASE
        WHEN complaints_2024 = 0
            THEN 'Absent in 2024'

        WHEN complaints_2025 = 0
            THEN 'Absent in 2025'
    END AS classification_status

FROM annual_combinations

WHERE complaints_2024 = 0
   OR complaints_2025 = 0

ORDER BY
    product,
    issue;




-- SELECT
--     COUNT(*) AS total_records,

--     COUNT(complaint_id) AS non_null_complaint_ids,

--     COUNT(DISTINCT complaint_id) AS unique_complaints,

--     COUNT(*) FILTER (
--         WHERE complaint_id IS NULL
--     ) AS missing_complaint_ids,

--     COUNT(complaint_id) - COUNT(DISTINCT complaint_id)
--         AS excess_duplicate_records

-- FROM complaints_staging;




-- SELECT
--     COUNT(
--         CASE
--             WHEN TRIM(
--                 COLUMNS(* EXCLUDE (
--                     complaint_id,
--                     date_received,
--                     date_sent_to_company,
--                     timely_response
--                 ))
--             ) = ''
--             THEN 1
--         END
--     ) AS "\0_whitespace_only"
-- FROM complaints_staging;



-- SELECT
--     COUNT(
--         CASE
--             WHEN COLUMNS(* EXCLUDE (
--                 complaint_id,
--                 date_received,
--                 date_sent_to_company,
--                 timely_response
--             )) <>
--             TRIM(
--                 COLUMNS(* EXCLUDE (
--                     complaint_id,
--                     date_received,
--                     date_sent_to_company,
--                     timely_response
--                 ))
--             )
--             THEN 1
--         END
--     ) AS "\0_whitespace_padded"
-- FROM complaints_staging;



-- SELECT
--     company_response_to_consumer,
--     timely_response,
--     COUNT(*) AS complaint_count,

--     ROUND(
--         100.0 * COUNT(*)
--         / NULLIF(
--             SUM(COUNT(*)) OVER (
--                 PARTITION BY company_response_to_consumer
--             ),
--             0
--         ),
--         2
--     ) AS percentage_within_response_outcome

-- FROM complaints_staging

-- GROUP BY
--     company_response_to_consumer,
--     timely_response

-- ORDER BY
--     company_response_to_consumer,
--     timely_response NULLS LAST;