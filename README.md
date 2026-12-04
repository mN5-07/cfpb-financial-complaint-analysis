
# CFPB Financial Complaint Analysis

An end-to-end financial services analytics project examining consumer complaint trends, emerging issues, and company response performance using publicly available CFPB data.

## Dashboard

![Consumer Complaint Monitor](docs/dashboard.png)

## Business Objective

Identify financial products and complaint issues contributing to increasing complaint volumes, evaluate response performance, and establish data-driven investigation priorities.

## Key Findings

| Metric                       |     Result |
| ---------------------------- | ---------: |
| Historical source records    | 19,579,889 |
| Analyzed complaints          |  8,177,168 |
| 2025 YoY complaint growth    |     99.06% |
| Overall timely response rate |     99.61% |
| Untimely responses           |     32,221 |
| Financial product categories |         11 |
| Distinct reported companies  |      4,650 |

- Credit reporting accounted for 90.25% of annual complaint growth.
- Money transfer complaints increased 405.16% year over year.
- Three complaint issue categories represented 87.67% of all analyzed complaints.
- Student loan complaints had a 20.23% untimely response rate, illustrating how aggregate KPIs can conceal segment-level performance disparities.

## Technology Stack

- DuckDB — analytical database and SQL processing
- SQL — ingestion, transformation, validation, and business analysis
- Microsoft Excel — dashboard development and visualization
- Power Query — reporting data import and refresh
- PivotTables, PivotCharts, and slicers — interactive reporting
- Git and GitHub — version control and documentation

## Analytical Workflow

1. Ingest and filter a 5.53 GB historical complaint dataset.
2. Profile data completeness, uniqueness, consistency, and categorical distributions.
3. Create an analysis-ready dataset with standardized values and derived temporal fields.
4. Execute 17 SQL validation checks.
5. Calculate business KPIs, growth contributions, Pareto distributions, and response performance metrics.
6. Export aggregated reporting datasets.
7. Develop an interactive Excel management dashboard.

## SQL Techniques

- Common table expressions (CTEs)
- Conditional aggregation
- Window functions
- Period-over-period comparisons
- Partitioned ranking
- Cumulative aggregation
- Anti-joins
- NULL-safe comparisons
- Data validation and reconciliation

## Repository Structure

```text
cfpb-financial-complaint-analysis/
├── data/
│   ├── raw/
│   └── processed/
├── sql/
│   ├── 01_ingestion.sql
│   ├── 02_data_profiling.sql
│   ├── 03_data_cleaning.sql
│   ├── 04_data_validation.sql
│   ├── 05_business_analysis.sql
│   └── 06_reporting_tables.sql
├── reports/
│   ├── complaint_dashboard.xlsx
│   └── executive_summary.pdf
├── docs/
│   ├── dashboard.png
│   ├── data_dictionary.md
│   └── methodology.md
└── README.md
```

## Reproduction

1. Download the Consumer Complaint Database CSV from the official CFPB website.
2. Place `complaints.csv` in `data/raw/`.
3. Install DuckDB.
4. Open the DuckDB database from the repository root:

```bash
duckdb data/complaints.duckdb
```

5. Execute the SQL scripts in numerical order:

```sql
.read sql/01_ingestion.sql
.read sql/02_data_profiling.sql
.read sql/03_data_cleaning.sql
.read sql/04_data_validation.sql
.read sql/05_business_analysis.sql
.read sql/06_reporting_tables.sql
```

6. Open the Excel dashboard and update the Power Query source paths if necessary.
7. Refresh the reporting connections.

## Data Source

[CFPB Consumer Complaint Database](https://www.consumerfinance.gov/data-research/consumer-complaints/)

Analysis period: January 1, 2024 – December 31, 2025.

The historical raw CSV and local database files are excluded from version control because of their size. Results may differ when using a newer CFPB dataset snapshot.

## Limitations

- Complaint counts do not represent customer-level complaint rates.
- Consumer allegations are not independently verified.
- Reporting behavior and market exposure may influence complaint volumes.
- Timely responses do not necessarily indicate satisfactory resolutions.
- Observed associations do not establish causation.
- Response outcomes may reflect updates occurring after the analysis period.
