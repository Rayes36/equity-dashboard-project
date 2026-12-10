# Data Extraction Scripts

The notebooks in this folder are local clones of notebooks stored in Databricks. **They cannot be run locally**.

They rely on Databricks-specific features such as:

- The notebook `spark` session
- Unity Catalog
- Databricks Volumes
- Workspace file paths
- The installed Databricks Python environment

Run these notebooks in a configured Databricks workspace.

---

## 📓 Notebooks

| Notebook | What it does |
| --- | --- |
| [`check_new_filings.ipynb`](check_new_filings.ipynb) | Scans SEC EDGAR (7-day lookback) for new `10-K`, `10-Q`, `10-K/A`, and `10-Q/A` filings not yet in `processed_filings.json` |
| [`check_new_tickers.ipynb`](check_new_tickers.ipynb) | Compares `tickers.csv` against `processed_tickers.json` and combines with the filings check into a single `has_new` task value |
| [`extract_financial_data_edgar.ipynb`](extract_financial_data_edgar.ipynb) | Extracts quarterly and annual income statements, balance sheets, cash flow statements, and supplemental company facts from SEC filings using [`edgartools`](https://edgartools.readthedocs.io/en/latest/) |
| [`extract_price_data_yfinance.ipynb`](extract_price_data_yfinance.ipynb) | Extracts security metadata, daily price history, security snapshots, and analyst price targets using [`yfinance`](https://ranaroussi.github.io/yfinance/#) |
| [`mark_filings_processed.ipynb`](mark_filings_processed.ipynb) | Records processed filing accessions and the current ticker list to state files after a successful EDGAR extraction |

These notebooks read their ticker list from `tickers.csv` (except `mark_filings_processed.ipynb`, which also reads `tickers.csv` to snapshot the extracted ticker set). The tickers are selected and sorted by market capitalization within each industry.

---

## 🔍 Change Detection & State Tracking

To avoid running full EDGAR extractions on days with no new filings or ticker additions, three notebooks manage change detection and pipeline state using Databricks job task values (`dbutils.jobs.taskValues`) and JSON state files in `/Volumes/raw/equity_dashboard_edgar/files`:

- [`check_new_filings.ipynb`](check_new_filings.ipynb) — Read-only check using `edgartools` (5 requests/sec limit) over a 7-day lookback window for `10-K`, `10-Q`, `10-K/A`, and `10-Q/A` filings whose accession numbers are not in `processed_filings.json`. Publishes `has_new`, `tickers`, and `accessions` task values.
- [`check_new_tickers.ipynb`](check_new_tickers.ipynb) — Compares `tickers.csv` against `processed_tickers.json` to detect added or removed tickers (removals are logged but do not trigger re-extraction). Combines `new_tickers` with `check_new_filings-edgar`'s `has_new` value and publishes `has_new` and `new_tickers` task values to gate the EDGAR extraction.
- [`mark_filings_processed.ipynb`](mark_filings_processed.ipynb) — Runs after a successful EDGAR extraction to append the run's `accessions` to `processed_filings.json` and overwrite `processed_tickers.json` with the current sorted list from `tickers.csv`.

---

## 📥 EDGAR Extractor

[`extract_financial_data_edgar.ipynb`](extract_financial_data_edgar.ipynb) retrieves financial statement data from SEC company filings.

It loads:

- Quarterly and annual income statements
- Quarterly and annual balance sheets
- Quarterly and annual cash flow statements
- Supplemental SEC company facts that may not appear consistently in rendered statements

The notebook uses [`edgartools`](https://edgartools.readthedocs.io/en/latest/) and is configured with a 5-request-per-second EDGAR rate limit. An SEC-compliant name and email identity must be configured before running it.

The extraction skips duplicate tickers and foreign issuers that do not file the expected 8-K or 10-K forms.

---

## 💹 Yahoo Finance Extractor

[`extract_price_data_yfinance.ipynb`](extract_price_data_yfinance.ipynb) retrieves market and security data using [`yfinance`](https://ranaroussi.github.io/yfinance/#).

It builds:

- A security dimension
- A date dimension covering eleven years
- Daily historical price data
- Security snapshots
- Analyst price targets
- Analyst recommendations and consensus metrics

The daily history request retrieves eleven years of adjusted and unadjusted price fields.

---

## 🗃️ Data Destination

The notebooks write Parquet files to Databricks Volumes and create or replace tables in the `raw` catalog:

| Source | Catalog location | Volume |
| --- | --- | --- |
| SEC EDGAR data | `raw.equity_dashboard_edgar` | `/Volumes/raw/equity_dashboard_edgar/files` |
| Yahoo Finance data | `raw.equity_dashboard_yfinance` | `/Volumes/raw/equity_dashboard_yfinance/files` |

The notebooks create the following raw areas if they do not already exist:

- `raw` catalog
- `equity_dashboard_edgar` schema
- `equity_dashboard_yfinance` schema

---

## 🗂️ EDGAR Tables

The EDGAR notebook creates:

- `raw.equity_dashboard_edgar.raw_income_statements_quarterly`
- `raw.equity_dashboard_edgar.raw_income_statements_yearly`
- `raw.equity_dashboard_edgar.raw_balance_sheets_quarterly`
- `raw.equity_dashboard_edgar.raw_balance_sheets_yearly`
- `raw.equity_dashboard_edgar.raw_cash_flows_quarterly`
- `raw.equity_dashboard_edgar.raw_cash_flows_yearly`
- `raw.equity_dashboard_edgar.raw_supplemental_facts`

---

## 🗂️ Yahoo Finance Tables

The Yahoo Finance notebook creates:

- `raw.equity_dashboard_yfinance.raw_dim_security`
- `raw.equity_dashboard_yfinance.raw_dim_date`
- `raw.equity_dashboard_yfinance.raw_fact_price_daily`
- `raw.equity_dashboard_yfinance.raw_fact_security_snapshot`
- `raw.equity_dashboard_yfinance.raw_fact_price_targets`
