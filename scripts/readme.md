# Data Extraction Scripts

The notebooks in this folder are local clones of notebooks stored in Databricks. **They cannot be run locally**.

They rely on Databricks-specific features such as:

- The notebook `spark` session
- Unity Catalog
- Databricks Volumes
- Workspace file paths
- The installed Databricks Python environment

Run both notebooks in a configured Databricks workspace.

---

## 📓 Notebooks

| Notebook | What it extracts |
| --- | --- |
| [`extract_financial_data_edgar.ipynb`](extract_financial_data_edgar.ipynb) | Quarterly and annual income statements, balance sheets, cash flow statements, and supplemental company facts from SEC filings using `edgartools` |
| [`extract_price_data_yfinance.ipynb`](extract_price_data_yfinance.ipynb) | Security metadata, daily price history, security snapshots, and analyst price targets using `yfinance` |

Both notebooks read their ticker list from `tickers.csv`. The tickers are selected and sorted by market capitalization within each industry.

---

## 📥 EDGAR Extractor

[`extract_financial_data_edgar.ipynb`](extract_financial_data_edgar.ipynb) retrieves financial statement data from SEC company filings.

It loads:

- Quarterly and annual income statements
- Quarterly and annual balance sheets
- Quarterly and annual cash flow statements
- Supplemental SEC company facts that may not appear consistently in rendered statements

The notebook uses `edgartools` and is configured with a 5-request-per-second EDGAR rate limit. An SEC-compliant name and email identity must be configured before running it.

The extraction skips duplicate tickers and foreign issuers that do not file the expected 8-K or 10-K forms.

---

## 💹 Yahoo Finance Extractor

[`extract_price_data_yfinance.ipynb`](extract_price_data_yfinance.ipynb) retrieves market and security data using `yfinance`.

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
