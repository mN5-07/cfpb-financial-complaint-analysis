-- Create the staging table from the raw source
CREATE OR REPLACE TABLE complaints_staging AS
SELECT *
FROM read_csv(
    'data/raw/complaints.csv',
    normalize_names = true
)
WHERE date_received >= DATE '2024-01-01'
  AND date_received < DATE '2026-01-01';

-- Determine the total number of complaints_staging
SELECT
    COUNT(*) AS total_complaints_staging
FROM 
    complaints_staging;


-- Determine the earliest and latest complaint dates.
SELECT
    MIN(date_received) AS earliest_complaint_date,
    MAX(date_received) AS latest_complaint_date
FROM 
    complaints_staging;


-- Compare the source to staging to ensure all records were ingested.
SELECT 
    COUNT(*) AS eligible_source_records
FROM read_csv(
    'data/raw/complaints.csv',
    normalize_names = true
)
WHERE date_received >= DATE '2024-01-01'
  AND date_received < DATE '2026-01-01';


-- Determine the number of complaints_staging received in 2024 and 2025.
SELECT
    COUNT(*) AS number_of_complaints_staging_2024
FROM
    complaints_staging
WHERE 
    EXTRACT(YEAR FROM date_received) = 2024;

SELECT
    COUNT(*) AS number_of_complaints_staging_2025
FROM
    complaints_staging
WHERE 
    EXTRACT(YEAR FROM date_received) = 2025;


-- Identify which inferred data types might be inappropriate.
SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_name = 'complaints_staging'
  AND table_schema = 'main'
ORDER BY ordinal_position;   


-- Identify which columns we need to retain.
-- Column retention decision:
-- Retain all 15 source columns in the staging table.
-- Evaluate column completeness, relevance, and redundancy
-- during data profiling before defining the analytical table.
