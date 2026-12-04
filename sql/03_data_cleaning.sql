CREATE OR REPLACE TABLE complaints_clean AS

SELECT
    complaint_id::BIGINT AS complaint_id,
    date_received::DATE AS date_received,

    EXTRACT(YEAR FROM date_received)::INTEGER AS complaint_year,

    DATE_TRUNC('month', date_received)::DATE AS complaint_month,

    product::VARCHAR AS product,
    subproduct::VARCHAR AS subproduct,
    issue::VARCHAR AS issue,
    subissue::VARCHAR AS subissue,

    TRIM(company)::VARCHAR AS company,

    state::VARCHAR AS state,
    submitted_via::VARCHAR AS submitted_via,

    date_sent_to_company::DATE AS date_sent_to_company,

    DATE_DIFF(
        'day',
        date_received,
        date_sent_to_company
    )::BIGINT AS forwarding_delay_days,

    company_response_to_consumer::VARCHAR
        AS company_response_to_consumer,

    timely_response::BOOLEAN AS timely_response

FROM complaints_staging;
