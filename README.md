# Civic Waste Assurance Desk

An audit-first portfolio project for England's local authority waste data. Python ingests and standardises official quarterly CSVs, DuckDB SQL defines completeness, duplicate-key, and same-quarter year-on-year review checks, and an R/Shiny dashboard makes the underlying rows explorable.

Unlike a league table, the app is designed to help an analyst decide where to look next. Flags are prompts for investigation, not findings of error or misconduct.

## R, SQL, and Python

- **Python** downloads and standardises Defra's 2022/23 and 2023/24 quarterly CSVs, handles the source preamble and numeric parsing, and runs the pipeline.
- **SQL (DuckDB)** defines record-level checks, prior-year joins, authority summaries, and review flags in one readable query file.
- **R / Shiny** presents summaries and lets a reviewer filter and inspect flagged observations.

## Start

The Shiny app opens with clearly labelled synthetic demo data. From the repository root:

1. Install Python packages with pip install -r requirements.txt
2. Build official-data outputs with python scripts/build_dataset.py
3. Install R packages once with R -e "install.packages(c('shiny','bslib','DT','plotly'))"
4. Launch with R -e "shiny::runApp('app')"

The pipeline downloads both annual CSVs from Defra's official data.gov.uk dataset and writes results to build/. If automatic download returns HTTP 403, download the two matching CSVs from the linked dataset, save them as `data/raw/waste_collection_england_2022_23.csv` and `data/raw/waste_collection_england_2023_24.csv`, then rerun the pipeline; existing raw files are reused. Raw data and generated outputs are not committed.

The 2024/25 public raw files use a different schema, so this project's year-over-year checks use the comparable 2022/23 and 2023/24 questionnaire exports.

## Review checks

- Missing numeric values
- Duplicate authority-quarter-question-row-column reporting keys
- Same-quarter year-on-year changes of at least 50%, using max(abs(previous value), 1) as the relative-change denominator

Thresholds are illustrative, not official Defra rules. Confirm definitions, notes, revisions, and context before drawing conclusions.

## Sources

- Defra, [WasteDataFlow – Local Authority waste management](https://www.data.gov.uk/dataset/0e0c12d8-24f6-461f-b4bc-f6d6a5bf2de5/waste-data-flow), UK Open Government Licence.
- Defra [annual results](https://www.gov.uk/government/statistics/local-authority-collected-waste-management-annual-results).

## Resume summary

Built a reproducible R, SQL, and Python assurance workflow for official waste data: standardised quarterly records, wrote transparent quality checks, and surfaced reviewable evidence in Shiny with clear limitations.
