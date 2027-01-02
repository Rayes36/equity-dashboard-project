# 📈 Equity Dashboard Project

This project builds an equity analytics data pipeline using company filings from the SEC and market data from Yahoo Finance. It extracts the data in Databricks, then uses dbt to shape it into analysis-ready models.

## What this project covers

The pipeline brings together company fundamentals and market data to support equity analysis:

- Extracts quarterly and annual income statements, balance sheets, and cash flow statements from SEC filings
- Retrieves company details, historical daily prices, security snapshots, and analyst price targets
- Organizes the data into staging, intermediate, and mart models with dbt
- Builds marts for financial overviews, revenue and expense breakdowns, earnings waterfalls, free cash flow, balance sheet decomposition, efficiency, and price analysis

## ⚙️ Data pipeline

The notebooks collect raw data and write it to Databricks. dbt then transforms those tables into models for equity analysis.

![Equity dashboard pipeline](img/Equity%20dashboard%20pipeline.png)

| Stage | What happens | Main tools |
| --- | --- | --- |
| **Extract** | Collect SEC filing facts and market data for the configured tickers | Python, [`edgartools`](https://edgartools.readthedocs.io/en/latest/), [`yfinance`](https://ranaroussi.github.io/yfinance/#), pandas |
| **Load** | Write Parquet files and create raw tables in Databricks Unity Catalog | Databricks Volumes, Spark |
| **Transform** | Clean and organize source data through staging and intermediate models | DBT |
| **Visualized** | Build dashboard for financial and price analysis | PowerBI |

The extraction notebooks write to the `raw` catalog:

- SEC data: `raw.equity_dashboard_edgar`
- Yahoo Finance data: `raw.equity_dashboard_yfinance`

The dbt project separates models into `staging`, `intermediate`, and `marts` schemas. Staging and intermediate models are configured as views and marts are configured as tables.

## 📁 What's in this repo

| Folder / file | What it is |
| --- | --- |
| [`scripts/`](scripts/) | Python notebooks for extracting SEC EDGAR and Yahoo Finance data |
| [`analytics/`](analytics/) | dbt project for transforming the raw source tables |
| [`dashboard/`](dashboard/) | Power BI dashboard files (`PBIP` for dev, `PBIX` for interactive viewing, `PDF` preview) |
| [`analytics/models/staging/`](analytics/models/staging/) | Initial cleaning and standardization of financial and price data |
| [`analytics/models/intermediate/`](analytics/models/intermediate/) | Intermediate models that prepare data for analysis |
| [`analytics/models/marts/`](analytics/models/marts/) | Analysis-focused models, organized by topic |
| [`analytics/vars.yml`](analytics/vars.yml) | Centralized XBRL label mappings used by the dbt models |
| [`pyproject.toml`](pyproject.toml) | Python project metadata and dependencies |

## 🧰 Prerequisites

- Python **3.15 or later** and [`uv`](https://docs.astral.sh/uv/)
- A `tickers.csv` file containing the ticker list expected by the notebooks
- An SEC-compliant name and email configured in the EDGAR extraction notebook
- The Databricks workspace paths and raw catalog/volume configuration set for your workspace

> The notebooks in `scripts/` are Databricks notebooks, not standalone local scripts. They use Databricks features such as the `spark` session, workspace file paths, and Unity Catalog Volumes.

## 🔀 Job orchestration DAG

The Databricks job (`equity_dashboard_pipeline`) runs daily at 06:00 AM (`UTC+07:00 — Asia/Jakarta`) and routes between a full build (when new SEC filings or tickers are detected) and a price-only build (if theres no new sec filings):

![Job orchestration DAG](img/job_dag.png)

> **Explore the job DAG:** [View the pipeline job DAG](https://rayes36.github.io/equity-dashboard-project/dag/equity_pipeline_dag.html)

## 🚀 Run the pipeline

### 1. Extract the source data

Open and run the notebooks in your Databricks workspace:

- [`scripts/extract_financial_data_edgar.ipynb`](scripts/extract_financial_data_edgar.ipynb) retrieves SEC filing data.
- [`scripts/extract_price_data_yfinance.ipynb`](scripts/extract_price_data_yfinance.ipynb) retrieves company and market data.

Both notebooks read tickers from `tickers.csv` and write their results to the raw catalog tables listed above. Update the workspace paths and catalog configuration in the notebooks to match your Databricks environment.

### 2. Set up the Python environment

From the repository root:

```bash
uv sync
```

### 3. Configure and run dbt

Configure a dbt profile for your Databricks workspace and make sure the raw tables have been created. Then run the dbt project from the repository root:

```bash
cd analytics

dbt deps
dbt debug
dbt build
```

The dbt project and data sources depend on your Databricks configuration.

## 📊 Analytics models

The marts are grouped by analysis topic:

| Mart area | Focus |
| --- | --- |
| `financial_overview` | Company financial summary |
| `revenue_expenses_breakdown` | Revenue and expense components |
| `earnings_waterfall` | Income statement measures and earnings flow |
| `free_cash_flow_analysis` | Cash flow and free cash flow measures |
| `balance_sheet_decomposition` | Assets, liabilities, and equity |
| `efficiency_overview` | Financial efficiency measures |
| `price` | Security and price analysis |

Financial statement labels can vary across companies and filings. The project centralizes label mappings in [`analytics/vars.yml`](analytics/vars.yml) so the dbt models can map XBRL labels into consistent analytical fields.

## 🖥️ Dashboard

The finished Power BI dashboard brings together fundamentals, cash flow, valuation, and technical indicators in one interactive report:

![Power BI Equity Dashboard](img/pbi_dashboard.png)

> **Explore the dashboard:** Download [`equity_dashboard.pbix`](dashboard/equity_dashboard.pbix) for full interactive filtering in **Power BI Desktop**, or preview [`equity_dashboard_example.pdf`](dashboard/equity_dashboard_example.pdf) without installing Power BI.

| Format | Best for | Details |
| --- | --- | --- |
| [`dashboard/equity_dashboard.pbix`](dashboard/equity_dashboard.pbix) | **Full viewing** | Interactive slicers, filters, and cross-filtering (requires Power BI Desktop) |
| [`dashboard/equity_dashboard_example.pdf`](dashboard/equity_dashboard_example.pdf) | **Limited viewing** | Static PDF preview for quick reference without Power BI |
| [`dashboard/dev/equity_dashboard.pbip`](dashboard/dev/equity_dashboard.pbip) | **Development** | Source-controlled Power BI Project (report + semantic model) |

See [`dashboard/`](dashboard/) for the full list of report pages and folder layout.

## 🔗 Data lineage

Interactive end-to-end dbt lineage graph tracing every model from raw EDGAR and Yahoo Finance sources through `staging`, `intermediate`, and `marts` to the PowerBI visualization layer, with layer filters, search, and upstream/downstream inspection:

![Data lineage DAG](img/lineage_dag.png)

> **Explore the data lineage:** [View the full lineage DAG](https://rayes36.github.io/equity-dashboard-project/lineage/DAG_equity_dashboard_full_lineage.html)

## 📖 Docs

Structure, tests, and column descriptions were written along the way — the docs site is a rendering of work already done:

> **→ [rayes36.github.io/equity-dashboard-project/](https://rayes36.github.io/equity-dashboard-project/)**

The site shows:

- The full **lineage graph** (raw → staging → intermediate → mart)
- **Model and column descriptions** from the YAMLs
- Which columns carry **tests**

The same descriptions live in the warehouse itself — `persist_docs` pushes them into Unity Catalog, so Catalog Explorer shows them right next to the data.


## 🗂️ Project layout

```text
.
├── analytics/
│   ├── dbt_project.yml
│   ├── vars.yml
│   └── models/
│       ├── staging/
│       ├── intermediate/
│       └── marts/
├── scripts/
│   ├── extract_financial_data_edgar.ipynb
│   ├── extract_price_data_yfinance.ipynb
│   └── readme.md
├── pyproject.toml
└── uv.lock
```
