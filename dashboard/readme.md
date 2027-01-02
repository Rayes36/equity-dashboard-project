# 📊 Equity Dashboard

This folder contains the Power BI dashboard files built on top of the dbt marts in [`analytics/`](../analytics/). It provides three formats depending on whether you are developing the report, exploring it interactively, or viewing it without Power BI.

![Power BI Equity Dashboard](../img/pbi_dashboard.png)

---

## 📦 Files Overview

| File | Purpose | Interactive Filters | Requirements |
| --- | --- | --- | --- |
| [`dev/equity_dashboard.pbip`](dev/equity_dashboard.pbip) | **Development** — source-controlled Power BI Project with separate report and semantic model definitions | Yes | Power BI Desktop |
| [`equity_dashboard.pbix`](equity_dashboard.pbix) | **Full viewing** — packaged workbook for exploring the dashboard and using all filters and slicers | Yes | Power BI Desktop |
| [`equity_dashboard_example.pdf`](equity_dashboard_example.pdf) | **Limited viewing** — static snapshot of the dashboard for quick reference | No | Any PDF viewer |

---

## 👀 Viewing Options

### Full viewing (`PBIX`)

Open [`equity_dashboard.pbix`](equity_dashboard.pbix) in Power BI Desktop for the full experience, including all interactive filters, slicers, and cross-filtering across report pages.

### Limited viewing (`PDF`)

Open [`equity_dashboard_example.pdf`](equity_dashboard_example.pdf) if you do not have Power BI Desktop installed. It provides a static preview of the dashboard without interactive filtering.

---

## 🛠️ Development (`PBIP`)

Use [`dev/equity_dashboard.pbip`](dev/equity_dashboard.pbip) when making changes to visuals, measures, relationships, or data model definitions. The project format splits the dashboard into readable definition files that work well with Git:

- [`dev/equity_dashboard.Report/`](dev/equity_dashboard.Report/) — report layout, pages, bookmarks, and static resources
- [`dev/equity_dashboard.SemanticModel/`](dev/equity_dashboard.SemanticModel/) — TMDL tables, relationships, model expressions, and DAX queries

---

## 📑 Report Pages

The dashboard includes pages covering fundamentals, valuation, and technical analysis:

- **Financial Overview**
- **Revenue & Expenses Breakdown**
- **Earnings Waterfall**
- **Free Cash Flow Analysis**
- **Balance Sheet Decomposition**
- **Efficiency Overview**
- **Ticker Tracker**
- **Analyst Price Targets**
- **Technical Indicators Trend**
- **Technical Indicators Volume**
