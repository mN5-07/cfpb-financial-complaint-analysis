-- 06_REPORTING_TABLES.SQL
-- Run from the repository root inside DuckDB, after 03 and 04.
-- Ensure data/processed/ exists first. CSVs are overwritten on rerun.
-- Scope: 2024–2025 complaint receipt dates.
-- Columns named rate, percentage or pct in precomputed outputs are 0–100,
-- not Excel's 0–1 percentage fractions. Monthly product counts are additive.
-- LAG(12) assumes all 24 monthly periods are present (verified for this snapshot).

COPY (
WITH headline_metrics AS (
    SELECT
        COUNT(*) AS total_complaints,

        COUNT(*) FILTER (
            WHERE complaint_year = 2024
        ) AS complaints_2024,

        COUNT(*) FILTER (
            WHERE complaint_year = 2025
        ) AS complaints_2025,

        COUNT(*) FILTER (
            WHERE timely_response IS TRUE
        ) AS timely_responses,

        COUNT(*) FILTER (
            WHERE timely_response IS FALSE
        ) AS untimely_responses,

        COUNT(timely_response) AS known_timeliness,

        COUNT(*) FILTER (
            WHERE company_response_to_consumer = 'Closed with monetary relief'
        ) AS monetary_relief_responses,

        COUNT(company_response_to_consumer) AS known_response_outcomes,

        AVG(forwarding_delay_days) AS avg_forwarding_delay,

        MEDIAN(forwarding_delay_days) AS median_forwarding_delay,

        COUNT(DISTINCT company) AS distinct_companies,

        COUNT(DISTINCT product) AS distinct_products

    FROM complaints_clean
)

SELECT
    total_complaints,
    complaints_2024,
    complaints_2025,

    ROUND(
        100.0 * (complaints_2025 - complaints_2024)
        / NULLIF(complaints_2024, 0), 2
    ) AS yoy_growth_pct,

    timely_responses,
    untimely_responses,

    ROUND(
        100.0 * timely_responses
        / NULLIF(known_timeliness, 0), 2
    ) AS timely_response_rate,

    monetary_relief_responses,

    ROUND(
        100.0 * monetary_relief_responses
        / NULLIF(known_response_outcomes, 0), 2
    ) AS monetary_relief_rate,

    ROUND(avg_forwarding_delay, 2) AS avg_forwarding_delay,
    median_forwarding_delay,
    distinct_companies,
    distinct_products

FROM headline_metrics
) TO 'data/processed/headline_kpis.csv' (FORMAT CSV, HEADER);

COPY (
WITH monthly AS (
    SELECT complaint_month, COUNT(*) AS complaint_count
    FROM complaints_clean GROUP BY complaint_month
), comparisons AS (
    SELECT *,
        LAG(complaint_count) OVER (ORDER BY complaint_month) AS previous_month_count,
        LAG(complaint_count, 12) OVER (ORDER BY complaint_month) AS previous_year_count
    FROM monthly
)
SELECT *,
    ROUND(100.0 * (complaint_count - previous_month_count) / NULLIF(previous_month_count, 0), 2) AS mom_growth_pct,
    ROUND(100.0 * (complaint_count - previous_year_count) / NULLIF(previous_year_count, 0), 2) AS yoy_growth_pct
FROM comparisons ORDER BY complaint_month
) TO 'data/processed/monthly_trends.csv' (FORMAT CSV, HEADER);

COPY (
WITH yearly_complaints AS (
    SELECT
        complaint_year,
        product,
        COUNT(*) AS complaints
    FROM complaints_clean
    GROUP BY complaint_year, product
),

product_growth AS (
    SELECT
        complaint_year,
        product,
        complaints,

        LAG(complaints) OVER (
            PARTITION BY product
            ORDER BY complaint_year
        ) AS previous_year_complaints

    FROM yearly_complaints
),

growth_calculation AS (
    SELECT
        *,
        complaints - previous_year_complaints AS complaint_growth,

        ROUND(
            100.0 * (complaints - previous_year_complaints)
            / NULLIF(previous_year_complaints, 0), 2
        ) AS growth_percentage

    FROM product_growth
    WHERE previous_year_complaints IS NOT NULL
)

SELECT
    complaint_year,
    product,
    complaints,
    previous_year_complaints,
    complaint_growth,
    growth_percentage,

    SUM(complaint_growth) OVER (
        PARTITION BY complaint_year
    ) AS total_complaint_growth,

    ROUND(
        100.0 * complaint_growth
        / NULLIF(
            SUM(complaint_growth) OVER (
                PARTITION BY complaint_year
            ), 0
        ), 2
    ) AS contribution_percentage

FROM growth_calculation
ORDER BY complaint_year, complaint_growth DESC
) TO 'data/processed/product_growth.csv' (FORMAT CSV, HEADER);

COPY (
WITH issue_counts AS (
    SELECT
        issue,
        COUNT(*) AS number_of_complaints
    FROM complaints_clean
    GROUP BY issue
)

SELECT
    ROW_NUMBER() OVER (ORDER BY number_of_complaints DESC, issue NULLS LAST) AS issue_rank,
    issue,
    number_of_complaints,

    ROUND(
        number_of_complaints * 100.0
        / SUM(number_of_complaints) OVER(), 2
    ) AS percentage,

    SUM(number_of_complaints) OVER (
        ORDER BY number_of_complaints DESC, issue NULLS LAST
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_complaints,

    ROUND(
        100.0 * SUM(number_of_complaints) OVER (
            ORDER BY number_of_complaints DESC, issue NULLS LAST
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) / SUM(number_of_complaints) OVER(), 2
    ) AS cumulative_percentage

FROM issue_counts
ORDER BY issue_rank
) TO 'data/processed/issue_pareto.csv' (FORMAT CSV, HEADER);

COPY (
SELECT
    product,
    COUNT(*) AS total_complaints,

    COUNT(*) FILTER (
        WHERE timely_response IS FALSE
    ) AS untimely_complaints,

    COUNT(timely_response) AS known_timeliness,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE timely_response IS FALSE
        ) / NULLIF(COUNT(timely_response), 0), 2
    ) AS untimely_response_rate

FROM complaints_clean
GROUP BY product
ORDER BY untimely_response_rate DESC
) TO 'data/processed/product_timeliness.csv' (FORMAT CSV, HEADER);

COPY (
WITH counts AS (
    SELECT product, issue, subissue,
        COUNT(*) FILTER (WHERE complaint_year = 2024) AS complaints_2024,
        COUNT(*) FILTER (WHERE complaint_year = 2025) AS complaints_2025
    FROM complaints_clean
    WHERE complaint_year IN (2024, 2025)
      AND product IN ('Credit reporting or other personal consumer reports',
                      'Money transfer, virtual currency, or money service')
    GROUP BY product, issue, subissue
)
SELECT *, complaints_2025 - complaints_2024 AS absolute_growth,
    ROUND(100.0 * (complaints_2025 - complaints_2024) / NULLIF(complaints_2024, 0), 2) AS yoy_growth_pct
FROM counts ORDER BY product, absolute_growth DESC, issue NULLS LAST, subissue NULLS LAST
) TO 'data/processed/growth_drivers.csv' (FORMAT CSV, HEADER);

COPY (
SELECT
    product,

    COALESCE(
        company_response_to_consumer,
        'Unknown / Missing'
    ) AS response_outcome,

    COUNT(*) AS number_of_complaints,

    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (
            PARTITION BY product
        ), 2
    ) AS response_percentage

FROM complaints_clean
GROUP BY
    product,
    company_response_to_consumer

ORDER BY product, number_of_complaints DESC
) TO 'data/processed/response_outcomes.csv' (FORMAT CSV, HEADER);

COPY (
SELECT complaint_month, complaint_year, product,
    COUNT(*) AS complaint_count,
    COUNT(timely_response) AS known_timeliness,
    COUNT(*) FILTER (WHERE timely_response IS FALSE) AS untimely_complaints,
    COUNT(company_response_to_consumer) AS known_response_outcomes,
    COUNT(*) FILTER (WHERE company_response_to_consumer = 'Closed with monetary relief') AS monetary_relief_responses
FROM complaints_clean
GROUP BY complaint_month, complaint_year, product
ORDER BY complaint_month, product
) TO 'data/processed/monthly_product.csv' (FORMAT CSV, HEADER);
