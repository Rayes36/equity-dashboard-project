# Data extraction scripts

The notebooks in this folder are local clones of notebook files stored in
Databricks. **They cannot
be run locally**. They rely on Databricks features such as the notebook
`spark` session, workspace file paths, and Unity Catalog Volumes. Run them in
the configured Databricks workspace.

## Notebooks

- `extract_financial_data_edgar.ipynb` retrieves quarterly and annual income
  statements, balance sheets, cash flow statements, and supplemental company
  facts from SEC filings using `edgartools`.
- `extract_price_data_yfinance.ipynb` retrieves security metadata, daily price
  history, security snapshots, and analyst price targets using `yfinance`.

Both notebooks read their ticker list from `tickers.csv`. The tickers are
selected and sorted by market capitalization within each industry.

## Data destination

The notebooks write Parquet files to Databricks Volumes and create or replace
tables in the `raw` catalog:

- EDGAR data: `raw.equity_dashboard_edgar`
- Yahoo Finance data: `raw.equity_dashboard_yfinance`

The workspace paths and catalog/volume configuration in the notebooks are
Databricks-specific and may need to match the target workspace.