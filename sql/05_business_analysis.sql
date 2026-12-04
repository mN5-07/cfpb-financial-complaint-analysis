-- ============================================================
-- A01: What are the headline complaint KPIs?
-- Conditional aggregation
-- ============================================================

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

FROM headline_metrics;


-- ============================================================
-- A02: How has monthly complaint volume changed?
-- LAG / Month-over-month analysis
-- ============================================================

WITH monthly_complaints AS (
    SELECT
        complaint_month,
        COUNT(*) AS complaint_count
    FROM complaints_clean
    GROUP BY complaint_month
)

SELECT
    complaint_month,
    complaint_count,

    LAG(complaint_count) OVER (
        ORDER BY complaint_month
    ) AS prev_month_complaints,

    complaint_count - LAG(complaint_count) OVER (
        ORDER BY complaint_month
    ) AS month_over_month_change,

    ROUND(
        100.0 * (
            complaint_count - LAG(complaint_count) OVER (
                ORDER BY complaint_month
            )
        ) / NULLIF(
            LAG(complaint_count) OVER (
                ORDER BY complaint_month
            ), 0
        ), 2
    ) AS month_over_month_pct_change

FROM monthly_complaints
ORDER BY complaint_month;


-- ============================================================
-- A03: How does monthly complaint volume compare year over year?
-- Window functions
-- ============================================================

WITH monthly_complaints AS (
    SELECT
        complaint_month,
        COUNT(*) AS complaint_count
    FROM complaints_clean
    GROUP BY complaint_month
)

SELECT
    complaint_month,
    complaint_count,

    LAG(complaint_count, 12) OVER (
        ORDER BY complaint_month
    ) AS previous_year_complaints,

    complaint_count - LAG(complaint_count, 12) OVER (
        ORDER BY complaint_month
    ) AS year_over_year_change,

    ROUND(
        100.0 * (
            complaint_count - LAG(complaint_count, 12) OVER (
                ORDER BY complaint_month
            )
        ) / NULLIF(
            LAG(complaint_count, 12) OVER (
                ORDER BY complaint_month
            ), 0
        ), 2
    ) AS year_over_year_pct_change

FROM monthly_complaints
ORDER BY complaint_month;


-- ============================================================
-- A04: Which products contributed most to annual complaint growth?
-- Contribution analysis
-- ============================================================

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
ORDER BY complaint_year, complaint_growth DESC;


-- ============================================================
-- A05: Which issues account for the majority of complaints?
-- Pareto analysis
-- ============================================================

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
ORDER BY issue_rank;


-- ============================================================
-- A06: Credit reporting growth drivers
-- Conditional annual aggregation preserves one-year-only categories.
-- ============================================================
WITH issue_counts AS (
    SELECT
        issue,
        subissue,
        COUNT(*) FILTER (WHERE complaint_year = 2024) AS complaints_2024,
        COUNT(*) FILTER (WHERE complaint_year = 2025) AS complaints_2025
    FROM complaints_clean
    WHERE product = 'Credit reporting or other personal consumer reports'
      AND complaint_year IN (2024, 2025)
    GROUP BY issue, subissue
)
SELECT
    issue,
    subissue,
    complaints_2024,
    complaints_2025,
    complaints_2025 - complaints_2024 AS complaint_growth,
    ROUND(100.0 * (complaints_2025 - complaints_2024)
          / NULLIF(complaints_2024, 0), 2) AS growth_percentage,
    CASE WHEN complaints_2024 = 0 THEN 'No prior-year complaints'
         WHEN complaints_2025 = 0 THEN 'No current-year complaints'
         ELSE 'Both years present' END AS comparison_status
FROM issue_counts
ORDER BY complaint_growth DESC, issue NULLS LAST, subissue NULLS LAST;


-- ============================================================
-- A07: Money transfer growth drivers
-- Conditional annual aggregation preserves one-year-only categories.
-- ============================================================
WITH issue_counts AS (
    SELECT
        issue,
        subissue,
        COUNT(*) FILTER (WHERE complaint_year = 2024) AS complaints_2024,
        COUNT(*) FILTER (WHERE complaint_year = 2025) AS complaints_2025
    FROM complaints_clean
    WHERE product = 'Money transfer, virtual currency, or money service'
      AND complaint_year IN (2024, 2025)
    GROUP BY issue, subissue
)
SELECT
    issue,
    subissue,
    complaints_2024,
    complaints_2025,
    complaints_2025 - complaints_2024 AS complaint_growth,
    ROUND(100.0 * (complaints_2025 - complaints_2024)
          / NULLIF(complaints_2024, 0), 2) AS growth_percentage,
    CASE WHEN complaints_2024 = 0 THEN 'No prior-year complaints'
         WHEN complaints_2025 = 0 THEN 'No current-year complaints'
         ELSE 'Both years present' END AS comparison_status
FROM issue_counts
ORDER BY complaint_growth DESC, issue NULLS LAST, subissue NULLS LAST;


-- ============================================================
-- A08: Which products have elevated untimely response rates?
-- Conditional aggregation
-- ============================================================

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
ORDER BY untimely_response_rate DESC;


-- ============================================================
-- A09: Which companies warrant investigation within each product?
-- Partitioned ranking
-- ============================================================

WITH company_performance AS (
    SELECT
        product,
        company,

        COUNT(*) AS total_complaints,

        COUNT(*) FILTER (
            WHERE timely_response IS FALSE
        ) AS untimely_complaints,

        COUNT(timely_response) AS known_timeliness,

        ROUND(
            100.0 * COUNT(*) FILTER (
                WHERE timely_response IS FALSE
            ) / NULLIF(COUNT(timely_response), 0), 2
        ) AS untimely_rate

    FROM complaints_clean
    GROUP BY product, company
),

ranked_companies AS (
    SELECT
        *,
        RANK() OVER (
            PARTITION BY product
            ORDER BY untimely_rate DESC
        ) AS company_rank

    FROM company_performance
    WHERE total_complaints >= 100
      AND known_timeliness > 0
)

SELECT
    product,
    company,
    total_complaints,
    untimely_complaints,
    untimely_rate,
    company_rank

FROM ranked_companies
ORDER BY product, company_rank;


-- ============================================================
-- A10: How do response outcomes vary by product?
-- Distribution analysis
-- ============================================================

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

ORDER BY product, number_of_complaints DESC;


-- ============================================================
-- A11: Which product-issue combinations should management prioritize?
-- Multimetric analysis
-- ============================================================

WITH product_issue_metrics AS (
    SELECT
        complaint_year,
        product,
        issue,

        COUNT(*) AS total_complaints,

        COUNT(*) FILTER (
            WHERE timely_response IS FALSE
        ) AS untimely_complaints,

        COUNT(timely_response) AS known_timeliness

    FROM complaints_clean
    GROUP BY complaint_year, product, issue
),

issue_growth AS (
    SELECT
        *,
        LAG(total_complaints) OVER (
            PARTITION BY product, issue
            ORDER BY complaint_year
        ) AS previous_year_complaints

    FROM product_issue_metrics
)

SELECT
    complaint_year,
    product,
    issue,
    total_complaints,

    ROUND(
        100.0 * total_complaints /
        SUM(total_complaints) OVER (
            PARTITION BY complaint_year
        ), 2
    ) AS complaint_percentage,

    previous_year_complaints,

    total_complaints - previous_year_complaints AS complaint_growth,

    ROUND(
        100.0 * (total_complaints - previous_year_complaints)
        / NULLIF(previous_year_complaints, 0), 2
    ) AS growth_percentage,

    untimely_complaints,

    ROUND(
        100.0 * untimely_complaints
        / NULLIF(known_timeliness, 0), 2
    ) AS untimely_response_rate

FROM issue_growth
ORDER BY complaint_year, total_complaints DESC;
