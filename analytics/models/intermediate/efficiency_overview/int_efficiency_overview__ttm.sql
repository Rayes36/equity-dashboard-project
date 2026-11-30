WITH income_statement AS(
  SELECT
    *
  FROM
    {{ ref('stg_financial__income_statements_quarterly') }}
),

cash_flow AS(
  SELECT
    *
  FROM
    {{ ref('stg_financial__cash_flows_quarterly') }}
),

balance_sheet AS(
  SELECT
    *
  FROM
    {{ ref('int_balance_sheet_decomposition__merging') }}
),

-- label extract ------------------------------------------------------------------------------------------

revenue_labels AS(
  SELECT
    ticker,
    'Revenue' AS label,
    period,
    quarter,
    year,
    CAST(value AS BIGINT) AS value,
    data_updated_at
  FROM
    income_statement
  WHERE
    label IN(
      '{{ var('int__efficiency_overview')['revenue_labels'] }}'
    )
),

gross_profit_labels AS(
  {{ label_bucket('income_statement', var('int__efficiency_overview')['gross_profit_labels'], 'Gross profit', mode='priority') }}
),

operating_income_labels AS(
  SELECT
    ticker,
    'Operating Income' AS label,
    period,
    quarter,
    year,
    CAST(value AS BIGINT) AS value,
    data_updated_at
  FROM
    income_statement
  WHERE
    label IN(
      '{{ var('int__efficiency_overview')['operating_income_labels'] }}'
    )
),

net_income_labels AS(
  {{ label_bucket('income_statement', var('int__efficiency_overview')['net_income_labels'], 'Net Income', mode='priority') }}
),

income_tax_labels AS(
  SELECT
    ticker,
    'Income Tax' AS label,
    period,
    quarter,
    year,
    CAST(value AS BIGINT) AS value,
    data_updated_at
  FROM
    income_statement
  WHERE
    label IN(
      '{{ var('int__efficiency_overview')['income_tax_labels'] }}'
    )
),

pretax_income_labels AS(
  SELECT
    ticker,
    'Pretax Income' AS label,
    period,
    quarter,
    year,
    CAST(value AS BIGINT) AS value,
    data_updated_at
  FROM
    income_statement
  WHERE
    label IN(
      '{{ var('int__efficiency_overview')['pretax_income_labels'] }}'
    )
),

operating_cash_flow_labels AS(
  SELECT
    ticker,
    'Operating Cash Flow' AS label,
    period,
    quarter,
    year,
    CAST(value AS BIGINT) AS value,
    data_updated_at
  FROM
    cash_flow
  WHERE
    label IN(
      '{{ var('int__efficiency_overview')['operating_cash_flow_labels'] }}'
    )
),

capital_expenditures_labels AS(
  {{ label_bucket('cash_flow', var('int__efficiency_overview')['capital_expenditures_labels'], 'Capital Expenditures', mode='priority') }}
),

stockholders_equity_labels AS(
  SELECT
    ticker,
    'Stockholders Equity' AS label,
    period,
    quarter,
    year,
    CAST(value AS BIGINT) AS value,
    data_updated_at
  FROM
    balance_sheet
  WHERE
    label = "Stockholders' Equity Attributable to Parent"
),

assets_labels AS(
  SELECT
    ticker,
    'Assets' AS label,
    period,
    quarter,
    year,
    CAST(value AS BIGINT) AS value,
    data_updated_at
  FROM
    balance_sheet
  WHERE
    label IN(
      '{{ var('int__efficiency_overview')['assets_labels'] }}'
    )
),

current_liabilities_labels AS(
  SELECT
    ticker,
    'Current Liabilities' AS label,
    period,
    quarter,
    year,
    CAST(value AS BIGINT) AS value,
    data_updated_at
  FROM
    balance_sheet
  WHERE
    label IN(
      '{{ var('int__efficiency_overview')['current_liabilities_labels'] }}'
    )
),

short_term_debt_labels AS(
  {{ label_bucket('balance_sheet', var('int__efficiency_overview')['short_term_debt_labels'], 'Short Term Debt', mode='priority') }}
),

long_term_debt_labels AS(
  {{ label_bucket('balance_sheet', var('int__efficiency_overview')['long_term_debt_labels'], 'Long Term Debt', mode='priority') }}
),

-- TTM of the flow items ----------------------------------------------------------------------------------
revenue_ttm AS( {{ ttm_sum('revenue_labels') }} ),
gross_profit_ttm AS( {{ ttm_sum('gross_profit_labels') }} ),
operating_income_ttm AS( {{ ttm_sum('operating_income_labels') }} ),
net_income_ttm AS( {{ ttm_sum('net_income_labels') }} ),
income_tax_ttm AS( {{ ttm_sum('income_tax_labels') }} ),
pretax_income_ttm AS( {{ ttm_sum('pretax_income_labels') }} ),
operating_cash_flow_ttm AS( {{ ttm_sum('operating_cash_flow_labels') }} ),
capital_expenditures_ttm AS( {{ ttm_sum('capital_expenditures_labels') }} ),

-- Calculations ------------------------------------------------------------------------------------------
gross_margin_calculation AS(
  SELECT
    gpt.ticker,
    'Gross Margin' AS label,
    gpt.period,
    gpt.quarter,
    gpt.year,
    try_divide(gpt.value, rt.value) AS value,
    GREATEST(gpt.data_updated_at, rt.data_updated_at) AS data_updated_at
  FROM
    gross_profit_ttm AS gpt
  INNER JOIN revenue_ttm AS rt
    ON gpt.ticker = rt.ticker
    AND gpt.period = rt.period
),

operating_margin_calculation AS(
  SELECT
    oit.ticker,
    'Operating Margin' AS label,
    oit.period,
    oit.quarter,
    oit.year,
    try_divide(oit.value, rt.value) AS value,
    GREATEST(oit.data_updated_at, rt.data_updated_at) AS data_updated_at
  FROM
    operating_income_ttm AS oit
  INNER JOIN revenue_ttm AS rt
    ON oit.ticker = rt.ticker
    AND oit.period = rt.period
),

net_margin_calculation AS(
  SELECT
    nit.ticker,
    'Net Margin' AS label,
    nit.period,
    nit.quarter,
    nit.year,
    try_divide(nit.value, rt.value) AS value,
    GREATEST(nit.data_updated_at, rt.data_updated_at) AS data_updated_at
  FROM
    net_income_ttm AS nit
  INNER JOIN revenue_ttm AS rt
    ON nit.ticker = rt.ticker
    AND nit.period = rt.period
),

free_cash_flow_margin_calculation AS(
  SELECT
    ocft.ticker,
    'FCF Margin' AS label,
    ocft.period,
    ocft.quarter,
    ocft.year,
    try_divide((ocft.value - cet.value), rt.value) AS value,
    GREATEST(ocft.data_updated_at, rt.data_updated_at, cet.data_updated_at) AS data_updated_at
  FROM
    operating_cash_flow_ttm AS ocft
  INNER JOIN revenue_ttm AS rt
    ON ocft.ticker = rt.ticker
    AND ocft.period = rt.period
  INNER JOIN capital_expenditures_ttm AS cet
    ON ocft.ticker = cet.ticker
    AND ocft.period = cet.period
),

roe_calculation AS(
  SELECT
    nit.ticker,
    'ROE' AS label,
    nit.period,
    nit.quarter,
    nit.year,
    try_divide(nit.value, try_divide(sel.value + sel_prev.value, 2)) AS value,
    GREATEST(nit.data_updated_at, sel.data_updated_at, sel_prev.data_updated_at) AS data_updated_at
  FROM
    net_income_ttm AS nit
  INNER JOIN stockholders_equity_labels AS sel
    ON nit.ticker = sel.ticker
    AND nit.period = sel.period
  INNER JOIN stockholders_equity_labels AS sel_prev
    ON sel.ticker = sel_prev.ticker
    AND sel.quarter = sel_prev.quarter
    AND sel.year = sel_prev.year + 1
),

roa_calculation AS(
  SELECT
    nit.ticker,
    'ROA' AS label,
    nit.period,
    nit.quarter,
    nit.year,
    try_divide(nit.value, try_divide(al.value + al_prev.value, 2)) AS value,
    GREATEST(nit.data_updated_at, al.data_updated_at, al_prev.data_updated_at) AS data_updated_at
  FROM
    net_income_ttm AS nit
  INNER JOIN assets_labels AS al
    ON nit.ticker = al.ticker
    AND nit.period = al.period
  INNER JOIN assets_labels AS al_prev
    ON al.ticker = al_prev.ticker
    AND al.quarter = al_prev.quarter
    AND al.year = al_prev.year + 1
),

roce_calculation AS(
  SELECT
    oit.ticker,
    'ROCE' AS label,
    oit.period,
    oit.quarter,
    oit.year,
    try_divide(oit.value, try_divide(al.value - cll.value + al_prev.value - cll_prev.value, 2)) AS value,
    GREATEST(oit.data_updated_at, al.data_updated_at, cll.data_updated_at, al_prev.data_updated_at, cll_prev.data_updated_at) AS data_updated_at
  FROM
    operating_income_ttm AS oit
  INNER JOIN assets_labels AS al
    ON oit.ticker = al.ticker
    AND oit.period = al.period
  INNER JOIN current_liabilities_labels AS cll
    ON oit.ticker = cll.ticker
    AND oit.period = cll.period
  INNER JOIN assets_labels AS al_prev
    ON al.ticker = al_prev.ticker
    AND al.quarter = al_prev.quarter
    AND al.year = al_prev.year + 1
  INNER JOIN current_liabilities_labels AS cll_prev
    ON cll.ticker = cll_prev.ticker
    AND cll_prev.quarter = cll.quarter
    AND cll_prev.year = cll.year - 1
),

nopat_calculation AS(
  SELECT
    oit.ticker,
    'Nopat' AS label,
    oit.period,
    oit.quarter,
    oit.year,
    oit.value * (1 - LEAST(GREATEST(try_divide(itt.value, COALESCE(pit.value, nit.value + itt.value)), 0), 0.5)) AS value,
    GREATEST(oit.data_updated_at, itt.data_updated_at, nit.data_updated_at, pit.data_updated_at) AS data_updated_at
  FROM
    operating_income_ttm AS oit
  INNER JOIN income_tax_ttm AS itt
    ON oit.ticker = itt.ticker
    AND oit.period = itt.period
  INNER JOIN net_income_ttm AS nit
    ON oit.ticker = nit.ticker
    AND oit.period = nit.period
  LEFT JOIN pretax_income_ttm AS pit
    ON oit.ticker = pit.ticker
    AND oit.period = pit.period
),

invested_capital_calculation AS(
  SELECT
    sel.ticker,
    'Invested Capital' AS label,
    sel.period,
    sel.quarter,
    sel.year,
    sel.value + COALESCE(stdl.value, 0) + COALESCE(ltdl.value, 0) AS value,
    GREATEST(sel.data_updated_at, COALESCE(stdl.data_updated_at, sel.data_updated_at), COALESCE(ltdl.data_updated_at, sel.data_updated_at)) AS data_updated_at
  FROM
    stockholders_equity_labels AS sel
  LEFT JOIN short_term_debt_labels AS stdl
    ON sel.ticker = stdl.ticker
    AND sel.period = stdl.period
  LEFT JOIN long_term_debt_labels AS ltdl
    ON sel.ticker = ltdl.ticker
    AND sel.period = ltdl.period
),

roic_calculation AS(
  SELECT
    nc.ticker,
    'ROIC' AS label,
    nc.period,
    nc.quarter,
    nc.year,
    try_divide(nc.value, try_divide(icc.value + icc_prev.value, 2)) AS value,
    GREATEST(nc.data_updated_at, icc.data_updated_at, icc_prev.data_updated_at) AS data_updated_at
  FROM
    nopat_calculation AS nc
  INNER JOIN invested_capital_calculation AS icc
    ON nc.ticker = icc.ticker
    AND nc.period = icc.period
  INNER JOIN invested_capital_calculation AS icc_prev
    ON icc.ticker = icc_prev.ticker
    AND icc.quarter = icc_prev.quarter
    AND icc.year = icc_prev.year + 1
),

combined AS(
  SELECT
    *
  FROM
    gross_margin_calculation
  
  UNION ALL
  SELECT
    *
  FROM
    operating_margin_calculation
  
  UNION ALL
  SELECT
    *
  FROM
    net_margin_calculation
  
  UNION ALL
  SELECT
    *
  FROM
    free_cash_flow_margin_calculation
  
  UNION ALL
  SELECT
    *
  FROM
    roe_calculation
  
  UNION ALL
  SELECT
    *
  FROM
    roa_calculation
  
  UNION ALL
  SELECT
    *
  FROM
    roce_calculation
  
  UNION ALL
  SELECT
    *
  FROM
    nopat_calculation
  
  UNION ALL
  SELECT
    *
  FROM
    invested_capital_calculation
  
  UNION ALL
  SELECT
    *
  FROM
    roic_calculation
)

SELECT * FROM combined WHERE value IS NOT NULL