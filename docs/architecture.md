# Architecture and file guide

## What each part does

| Path | Purpose |
| --- | --- |
| `app/app.R` | Frontend: builds the Shiny page, charts, filters, and review table. It reads CSV outputs; it does not perform the data checks itself. |
| `scripts/build_dataset.py` | Backend/orchestration: fetches source files when missing, standardises columns and values with pandas, and passes observations to DuckDB. |
| `sql/assurance.sql` | Data rules: defines duplicate keys, same-quarter prior-year comparisons, review flags, and authority summaries. |
| `data/demo/*.csv` | Small synthetic examples so the UI can run without network access or official data. |
| `data/raw/` | Local source downloads. Ignored by Git. |
| `build/` | Generated dashboard CSVs. Ignored by Git. |
| `requirements.txt` | Python packages the build needs. |
| `.github/workflows/project-check.yml` | CI automation that checks source syntax and launches the app in a temporary runner. |
| `README.md` | Project overview and quick start. |
| `CONTRIBUTING.md` | How to propose a change. |
| `LICENSE` | Reuse permissions for the project source. |
| `.gitignore` | Keeps local environments, downloads, and generated outputs out of commits. |

## Frontend and backend in plain terms

The **frontend** is the dashboard people interact with: tabs, summary cards, charts, and a searchable/filterable table. It is written in R with Shiny. Shiny serves the page from a local R process (or a configured hosted Shiny service).

The **backend** here is the data preparation and analysis code, not a separate web API server. Python reads the downloaded source CSVs, standardises fields, and calls DuckDB. DuckDB executes the SQL rules in-process. The results are written as CSV files that Shiny reads. This small architecture is easier to run and inspect than a separate database server, while keeping each layer's job clear.

## Data path

1. Python checks for the two annual files in `data/raw/`.
2. If missing, it requests Defra's files through HTTPS. If that request is blocked (for example HTTP 403), the user can save the files locally and rerun.
3. pandas skips the source preamble, maps source fields to consistent names, and converts values.
4. DuckDB reads the standardised observations and executes `sql/assurance.sql`.
5. Python writes summary and flag CSVs to `build/`.
6. Shiny reads those generated CSVs. If they are absent, it reads the synthetic CSVs in `data/demo/`.

The source and generated files are intentionally untracked. The repository contains code and small synthetic examples, not copies of the full official dataset.

## Network boundaries

- Browser to Shiny: local loopback when run on a laptop; a hosting provider when deployed.
- Build script to Defra: outbound HTTPS for source CSV downloads.
- Git client to GitHub: HTTPS or SSH when pushing commits and opening pull requests.
- GitHub Actions: a clean hosted machine checks each proposed change. The workflow uses package registries to set up Python/R dependencies and does not need the live Defra download.

No separate production database or API server is configured.