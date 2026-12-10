# 📊 Equity Dashboard dbt Analytics

This dbt project transforms raw SEC EDGAR filings and Yahoo Finance data into clean, analysis-ready equity models.

Raw source data lands in Databricks Unity Catalog. dbt standardizes it into staging views, combines it into intermediate models, and produces topic-specific marts for quarterly, annual, and trailing-twelve-month analysis.

## ⚙️ The dbt Pipeline

![Equity dashboard pipeline](../img/Equity%20dashboard%20pipeline.png)

The data flows through three dbt layers:

```text
Raw Databricks tables
        ↓
Staging views
        ↓
Intermediate views
        ↓
Analysis marts
```

| dbt Feature | How It Is Used | Where to Look |
| --- | --- | --- |
| **Declared sources** | Maps raw Unity Catalog tables without hardcoded paths | [`models/sources.yml`](models/sources.yml) |
| **Model dependencies** | Uses `ref()` and `source()` throughout the model graph | [`models/`](models/) |
| **Staging views** | Cleans and standardizes raw financial and price tables | [`models/staging/`](models/staging/) |
| **Intermediate views** | Joins financial periods and calculates analytical values | [`models/intermediate/`](models/intermediate/) |
| **Mart tables** | Produces final analysis models for different equity topics | [`models/marts/`](models/marts/) |
| **Custom macros** | Handles XBRL labels, TTM sums, CTE generation, and schema names | [`macros/`](macros/) |
| **Documentation** | Persists model and column descriptions in Databricks | [`dbt_project.yml`](dbt_project.yml) |
| **Data tests** | Validates TTM results against annual filing values | [`tests/`](tests/) |
| **dbt packages** | Uses dbt_utils for reusable dbt functionality | [`packages.yml`](packages.yml) |

`dbt build` compiles SQL, materializes models, and runs tests for the complete project.

---

## 🔗 Data Lineage

Interactive end-to-end dbt lineage graph tracing every model from raw EDGAR and Yahoo Finance sources through `staging`, `intermediate`, and `marts` to the Power BI visualization layer, with layer filters, search, and upstream/downstream inspection:

![Data lineage DAG](../img/lineage_dag.png)

> **Explore the data lineage:** [View the interactive lineage DAG](https://rayes36.github.io/equity-dashboard-project/lineage/DAG_equity_dashboard_full_lineage.html)

---

## 🗃️ Source Data

The project declares two source groups:

| Source | Unity Catalog location | Data |
| --- | --- | --- |
| `price` | `raw.equity_dashboard_yfinance` | Securities, dates, daily prices, security snapshots, and analyst targets |
| `financial` | `raw.equity_dashboard_edgar` | Quarterly and annual financial statements plus supplemental facts |

All source definitions live in [`models/sources.yml`](models/sources.yml).

---

## 🔄 Staging

Staging models are configured as views in the `staging_equity_dashboard` schema.

- [`models/staging/financial/`](models/staging/financial/) standardizes SEC income statement, balance sheet, and cash flow data.
- [`models/staging/price/`](models/staging/price/) standardizes date, security, daily price, snapshot, and analyst target data.

The financial staging models also handle quarterly/annual combinations and remove duplicate or nonconsolidated labels where needed.

The project’s XBRL label mappings live in [`vars.yml`](vars.yml). This central list allows each model to use a consistent label name even when filers report slightly different XBRL concepts.

---

## 🧮 Intermediate

Intermediate models are configured as views in the `intermediate_equity_dashboard` schema.

They calculate and combine values for:

- [`financial_overview/`](models/intermediate/financial_overview/)
- [`revenue_expenses_breakdown/`](models/intermediate/revenue_expenses_breakdown/)
- [`earnings_waterfall/`](models/intermediate/earnings_waterfall/)
- [`free_cash_flow_analysis/`](models/intermediate/free_cash_flow_analysis/)
- [`balance_sheet_decomposition/`](models/intermediate/balance_sheet_decomposition/)
- [`efficiency_overview/`](models/intermediate/efficiency_overview/)
- [`price/`](models/intermediate/price/)

Models marked with `__quarterly`, `__yearly`, or `__ttm` typically split the same analysis across reporting periods.

---

## 📈 Mart Models

Mart models are materialized as tables in the `marts_equity_dashboard` schema.

| Mart | Purpose |
| --- | --- |
| [`financial_overview/`](models/marts/financial_overview/) | Core financial values across quarterly, annual, and TTM periods |
| [`revenue_expenses_breakdown/`](models/marts/revenue_expenses_breakdown/) | Revenue and operating expense breakdowns |
| [`earnings_waterfall/`](models/marts/earnings_waterfall/) | Earnings progression from revenue to net income |
| [`free_cash_flow_analysis/`](models/marts/free_cash_flow_analysis/) | Operating cash flow, capital expenditures, and free cash flow |
| [`balance_sheet_decomposition/`](models/marts/balance_sheet_decomposition/) | Assets, liabilities, and stockholders’ equity |
| [`efficiency_overview/`](models/marts/efficiency_overview/) | Efficiency ratios derived from financial statements |
| [`price/`](models/marts/price/) | Security and price-oriented analytics |

Most topic folders contain quarterly, annual, TTM, and YAML documentation files so the lineage and column descriptions remain available in dbt docs.

---

## 🧰 Custom Macros

The [`macros/`](macros/) folder contains project-specific logic:

- [`label_bucket.sql`](macros/label_bucket.sql) combines, prioritizes, or selects XBRL labels.
- [`ttm_sum.sql`](macros/ttm_sum.sql) calculates trailing-twelve-month values.
- [`combine_ctes.sql`](macros/combine_ctes.sql) combines generated CTE blocks.
- [`generate_schema_name.sql`](macros/generate_schema_name.sql) controls custom dbt schema naming.

The `label_bucket` macro supports `sum`, `priority`, and `hybrid` modes:

- **SUM** combines multiple matching concepts.
- **PRIORITY** selects the highest-ranked concept for a data point.
- **HYBRID** combines several groups of prioritized concepts.

---

## 📁 Project Layout

```text
analytics/
├── dbt_project.yml       # dbt project settings and model configurations
├── packages.yml          # dbt package dependencies
├── package-lock.yml      # Locked dbt package versions
├── vars.yml              # Central XBRL label mappings
├── macros/               # Custom dbt SQL and Jinja macros
├── tests/                # Custom singular dbt tests
└── models/
    ├── sources.yml       # Raw Unity Catalog source definitions
    ├── staging/          # Cleaned views for financial and price data
    ├── intermediate/     # Period calculations and analytical combinations
    └── marts/            # Final topic-specific tables
```