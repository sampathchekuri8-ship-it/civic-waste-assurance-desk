#!/usr/bin/env python3
"""Download two Defra annual CSVs and build audit-friendly outputs."""

from __future__ import annotations

import csv
import urllib.request
from pathlib import Path

import duckdb
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = ROOT / "data" / "raw"
BUILD_DIR = ROOT / "build"
SOURCE_URLS = {
    "2022_23": (
        "https://s3.eu-west-1.amazonaws.com/data.defra.gov.uk/Waste/"
        "Waste_collection_and_recycling_England_data_2022_23.csv"
    ),
    "2023_24": (
        "https://s3.eu-west-1.amazonaws.com/data.defra.gov.uk/Waste/"
        "Waste%2BCollection%2Bdata%2BEngland%2B2023-24v2.csv"
    ),
}
EXPECTED = {
    "authority": "Authority",
    "period": "Period",
    "question_number": "QuestionNumber",
    "question_text": "QuText",
    "collate_text": "CollateText",
    "row_label": "RowText",
    "col_label": "ColText",
    "data_raw": "Data",
    "row_ident": "RowIdent",
    "col_ident": "ColIdent",
    "collate_id": "CollateID",
}


def find_header_row(path: Path) -> int:
    """Find the CSV header even if the source begins with a note row."""
    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        for index, row in enumerate(csv.reader(handle)):
            normalised = [cell.strip().casefold() for cell in row]
            if normalised[:3] == ["authority", "period", "questionnumber"]:
                return index
            if index >= 24:
                break
    raise ValueError(f"Could not locate the data header in {path.name}.")


def download_sources() -> list[Path]:
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    paths = []
    for year, url in SOURCE_URLS.items():
        target = RAW_DIR / f"waste_collection_england_{year}.csv"
        if not target.exists() or target.stat().st_size == 0:
            request = urllib.request.Request(
                url, headers={"User-Agent": "CivicWasteAssuranceDesk/1.0"}
            )
            with urllib.request.urlopen(request, timeout=60) as response:
                target.write_bytes(response.read())
        paths.append(target)
    return paths


def standardise(path: Path) -> tuple[pd.DataFrame, int]:
    header_row = find_header_row(path)
    raw = pd.read_csv(
        path, skiprows=header_row, dtype=str, encoding="utf-8-sig",
        keep_default_na=False, low_memory=False
    )
    raw.columns = [str(column).strip() for column in raw.columns]
    missing = sorted(set(EXPECTED.values()) - set(raw.columns))
    if missing:
        raise ValueError(f"{path.name} is missing expected columns: {missing}")

    clean = pd.DataFrame({name: raw[source] for name, source in EXPECTED.items()})
    for column in clean.columns:
        if column != "data_raw":
            clean[column] = clean[column].astype(str).str.strip()

    quarter_label = clean["period"].str.extract(
        r"^([A-Za-z]{3}\s+\d{2})", expand=False
    )
    clean["quarter_start"] = pd.to_datetime(
        quarter_label, format="%b %y", errors="coerce"
    ).dt.date
    clean["value"] = pd.to_numeric(
        clean["data_raw"].str.replace(",", "", regex=False).str.strip(),
        errors="coerce",
    )

    invalid_periods = int(clean["quarter_start"].isna().sum())
    clean = clean.dropna(subset=["quarter_start", "authority"]).copy()
    clean = clean[
        [
            "authority", "period", "quarter_start", "question_number",
            "question_text", "collate_text", "row_label", "col_label",
            "value", "row_ident", "col_ident", "collate_id",
        ]
    ]
    clean["quarter_start"] = pd.to_datetime(clean["quarter_start"])
    return clean, invalid_periods


def main() -> None:
    BUILD_DIR.mkdir(parents=True, exist_ok=True)
    datasets = [standardise(path) for path in download_sources()]
    observations = pd.concat([dataset[0] for dataset in datasets], ignore_index=True)
    invalid_periods = sum(dataset[1] for dataset in datasets)

    connection = duckdb.connect()
    connection.register("observations", observations)
    query = (ROOT / "sql" / "assurance.sql").read_text(encoding="utf-8")
    connection.execute(query)

    summary = connection.execute(
        "SELECT * FROM authority_summary ORDER BY authority"
    ).fetchdf()
    flags = connection.execute(
        "SELECT * FROM review_flags ORDER BY authority, quarter_start, flag_type"
    ).fetchdf()
    summary.to_csv(BUILD_DIR / "authority_summary.csv", index=False)
    flags.to_csv(BUILD_DIR / "review_flags.csv", index=False)

    print(f"Source rows standardised: {len(observations):,}")
    print(f"Rows with an unparsed period skipped: {invalid_periods:,}")
    print(f"Authorities summarised: {len(summary):,}")
    print(f"Review flags written: {len(flags):,}")
    print(f"Outputs: {BUILD_DIR.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
