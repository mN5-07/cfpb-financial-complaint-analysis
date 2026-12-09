# CFPB Financial Complaint Analysis

An end-to-end financial services analytics project examining consumer complaint trends, emerging issues, and company response performance using publicly available CFPB data.

## Dashboard

![Consumer Complaint Monitor](docs/dashboard.png)

## Exception Monitoring

![Product-Level Exception Monitor](docs/exception_monitor.png)

The exception monitor evaluates product-level response performance
against configurable warning and critical thresholds, calculating
percentage-point variances and classifying monitoring exceptions.

## Reporting Control

![Reporting Control and Automation](docs/report_control.png)

The reporting control worksheet provides configurable monitoring
thresholds, dynamic exception summaries, refresh and report generation
timestamps, and controls for VBA-driven reporting automation.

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
- Microsoft Excel — PivotTables, PivotCharts, slicers,
- VLOOKUP, XLOOKUP, and conditional formatting
- VBA — automated data refresh, report validation,
  error handling, and PDF generation
- Microsoft Word — management reporting and
  business recommendations

## Analytical Workflow

1. Ingest and filter a 5.53 GB historical complaint dataset.
2. Profile data completeness, uniqueness, consistency, and categorical distributions.
3. Create an analysis-ready dataset with standardized values and derived temporal fields.
4. Execute 17 SQL validation checks.
5. Calculate business KPIs, growth contributions, Pareto distributions, and response performance metrics.
6. Export aggregated reporting datasets.
7. Develop an interactive Excel management dashboard.
8. Implement configurable product-level monitoring
9. thresholds and exception classifications.
10. Automate reporting refreshes, validation checks,
    and timestamped PDF generation using VBA.
11. Communicate findings and investigation priorities
    through a management report.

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

## Reporting Automation

The macro-enabled Excel workbook implements a repeatable reporting workflow designed to support financial services complaint monitoring and operational risk assessment.

### Exception Monitoring

- Configurable product-level warning and critical thresholds
- VLOOKUP and XLOOKUP for threshold retrieval
- Percentage-point variance calculations
- Conditional formatting and exception classification
- Configuration error and insufficient data detection

### VBA Automation

- Synchronous Power Query refreshes
- PivotTable refreshes and formula recalculation
- Automated report validation and count reconciliation
- Runtime error handling
- Refresh and report generation timestamps
- Timestamped PDF export of the dashboard and exception monitor

The [VBA source code](vba/report_automation.bas) is available separately for inspection.

### Business Deliverables

- [Interactive Excel Dashboard](reports/complaint_dashboard.xlsm)
- [Management Report (PDF)](reports/management_report.pdf)
- [Management Report (Word)](reports/management_report.docx)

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
├── vba/
│   └── report_automation.bas
├── reports/
│   ├── generated/
│   ├── complaint_dashboard.xlsm
│   ├── management_report.docx
│   └── management_report.pdf
├── docs/
│   └── dashboard.png
├── .gitignore
└── README.md
```

## Data Source

## Reproduction

### Prerequisites

- DuckDB CLI
- Microsoft Excel desktop for Windows with Power Query and VBA support
- Microsoft Word (optional, for editing the management report)

### Data Processing

1. Download the Consumer Complaint Database CSV from the official CFPB website.
2. Place `complaints.csv` in `data/raw/`.
3. Ensure the `data/processed/` directory exists.
4. Open DuckDB from the repository root:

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

### Reporting and Automation

1. Open `reports/complaint_dashboard.xlsm` in Microsoft Excel.
2. Enable macros after reviewing the VBA source code.
3. Update the Power Query source paths to reference the local `data/processed/` directory.
4. Update the `folderPath` variable in the `ExportReport()` VBA function to specify the desired local report output directory.
5. Review or modify the product-level monitoring thresholds on the `report_control` worksheet.
6. Select **Refresh Data** to refresh Power Query connections, PivotTables, and calculated metrics.
7. Select **Generate Report** to refresh the workbook, validate reporting data, and export a timestamped PDF containing the dashboard and exception monitor.

Successful refreshes and report generation events are recorded on the reporting control worksheet. Invalid configurations or reporting errors prevent PDF generation.

The exported VBA source code is available in [`vba/report_automation.bas`](vba/report_automation.bas) for inspection and modification.

[CFPB Consumer Complaint Database](https://www.consumerfinance.gov/data-research/consumer-complaints/)

Analysis period: January 1, 2024 – December 31, 2025.

The historical raw CSV and local database files are excluded from version control because of their size. Results may differ when using a newer CFPB dataset snapshot.

## Limitations

### Data and Analytical Limitations

- Complaint counts do not represent customer-level complaint rates because customer population and market exposure denominators are unavailable.
- Consumer allegations are not independently verified.
- Reporting behavior and market exposure may influence complaint volumes.
- Timely responses do not necessarily indicate satisfactory resolutions.
- Observed associations and complaint trends do not establish causation.
- Response outcomes may reflect updates occurring after the analysis period.
- Results are based on a historical dataset snapshot and may differ when using newer CFPB data.

### Reporting and Automation Limitations

- Warning and critical thresholds represent illustrative internal monitoring policies rather than official regulatory standards or empirically validated risk thresholds.
- Exception classifications identify areas warranting further investigation rather than establish regulatory violations or definitive operational risks.
- Product-level response rates may conceal performance differences across individual companies, complaint issues, and customer segments.
- Automated workbook refreshes consume existing aggregated CSV files. Updating the underlying dataset requires rerunning the SQL processing pipeline.
- VBA automation requires a compatible Microsoft Excel desktop environment with macros enabled.
- Power Query source paths and the VBA report output directory require local configuration.
- Report generation is user-initiated rather than scheduled or unattended.
