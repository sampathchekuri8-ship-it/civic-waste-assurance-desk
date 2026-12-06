# Civic Waste Assurance Desk

An open-source, audit-first portfolio project for exploring England's local-authority waste data. It brings together Python, DuckDB SQL, and R/Shiny to help an analyst spot records that deserve a closer look.

This is deliberately not a council ranking. A flag is a question for review, not a conclusion about data quality, performance, or misconduct.

## The idea

Quarterly public data can contain gaps, repeated reporting keys, or large changes from the same quarter in the previous year. The project turns those checks into a small, traceable workflow and a dashboard where a reviewer can inspect the underlying rows.

The current comparison uses Defra's 2022/23 and 2023/24 questionnaire exports because they are comparable in structure. The 50% year-on-year threshold is an illustrative screening choice, not an official Defra rule.

## How it works

```mermaid
flowchart LR
  A[Defra CSV files over HTTPS] --> B[Python and pandas]
  B --> C[Standardised observations]
  C --> D[DuckDB SQL checks]
  D --> E[Summary and review CSVs]
  E --> F[R Shiny dashboard]
  G[Synthetic demo CSVs] --> F
  H[Git push or pull request] --> I[GitHub Actions checks]
```

- **Python** downloads or reuses the two source CSVs, handles their preamble and column names, converts numeric values, and starts the pipeline.
- **SQL in DuckDB** makes the checks readable and repeatable: missing numeric values, duplicate reporting keys, and same-quarter year-on-year movements.
- **R/Shiny** is the frontend. It displays summary cards/charts and lets the reviewer filter and inspect flagged records. It reads generated CSVs when available and otherwise uses clearly labelled synthetic demo data.
- **GitHub Actions** is the CI pipeline. It runs on pushes and pull requests to `main`, checks Python/R syntax, and starts the app briefly on a GitHub-hosted runner.

See [the architecture and file guide](docs/architecture.md) for the data flow and [the Git guide](docs/git-workflow.md) for push, pull, and pull-request terms.

## Run the demo

Requirements: Python 3.12 or newer, R, and an internet connection for installing packages.

1. Clone the repository and open a terminal in its folder.
2. Install Python packages: `python -m pip install -r requirements.txt`
3. Install the R packages once: `Rscript -e "install.packages(c('shiny','bslib','DT','plotly','magrittr'), repos='https://cloud.r-project.org')"`
4. Start the dashboard: `Rscript -e "shiny::runApp('app')"`

The dashboard opens with synthetic demo data. You can explore it without downloading official records.

## Build from the official files

From the repository root:

```bash
python scripts/build_dataset.py
```

The script requests the 2022/23 and 2023/24 CSVs from Defra over HTTPS, standardises them, runs the DuckDB SQL, and writes dashboard-ready files into `build/`. The raw downloads go into `data/raw/`. Both folders are ignored by Git so generated or downloaded data is not uploaded with the source code.

If Defra's server returns HTTP 403, download the matching annual CSVs from the [WasteDataFlow dataset](https://www.data.gov.uk/dataset/0e0c12d8-24f6-461f-b4bc-f6d6a5bf2de5/waste-data-flow), place them in `data/raw/` using the filenames documented by the script, and rerun the build. The app can still run from demo data while the source download is unavailable.

## Network and hosting

When run locally, your browser connects to the Shiny process on your own computer. The app reads local CSV files; it does not send them to a server. The build script makes outbound HTTPS requests to Defra only when the source files are not already present. GitHub receives code and documentation when commits are pushed; the CI workflow runs on GitHub's hosted runner.

This repository does **not** currently host a public live dashboard. To make the app available on the internet, it would need a separate Shiny hosting service and a deployment setup. The demo can be viewed locally today.

## Repository map

- `app/app.R` — Shiny user interface and dashboard behavior
- `scripts/build_dataset.py` — download, standardisation, and pipeline orchestration
- `sql/assurance.sql` — transparent data quality and comparison rules
- `data/demo/` — small synthetic examples used by the dashboard
- `data/raw/` — downloaded source files (local only; ignored by Git)
- `build/` — generated outputs (local only; ignored by Git)
- `requirements.txt` — Python package list
- `.github/workflows/project-check.yml` — automated pull-request and push checks
- `docs/` — system architecture and Git workflow guides
- `LICENSE` — MIT license

## Review checks and limitations

- Missing or non-numeric values
- Duplicate authority-period-question-row-column reporting keys
- Same-quarter year-on-year changes of at least 50%, relative to `max(abs(previous value), 1)`

A change can reflect a real service change, reporting revision, definition change, or source issue. Read the source notes and compare like-for-like categories before drawing conclusions. This is a portfolio demonstration, not an official Defra assessment.

## Sources

- Defra, [WasteDataFlow – Local Authority waste management](https://www.data.gov.uk/dataset/0e0c12d8-24f6-461f-b4bc-f6d6a5bf2de5/waste-data-flow), under the UK Open Government Licence.
- Defra, [Local authority collected waste management annual results](https://www.gov.uk/government/statistics/local-authority-collected-waste-management-annual-results).

## Resume summary

Built an open-source civic data assurance workflow with Python, DuckDB SQL, and R/Shiny: standardised quarterly public records, made screening rules inspectable, and surfaced review prompts in a dashboard with clear methodological limits.

## Contributing

Ideas, bug reports, and pull requests are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md).