WITH income_statement AS(
  SELECT
    *
  FROM
    {{ ref('stg_financial__income_statements_quarterly') }}
),

revenue_labels AS(
  {{ label_bucket('income_statement', var('int__earnings_waterfall')['revenue_labels'], 'Revenue', mode='priority') }}
),

cost_of_revenue_labels AS(
  SELECT
    ticker,
    'Cost of Revenue' AS label,
    period,
    quarter,
    year,
    SUM(CAST(value AS BIGINT)) AS value,
    MAX(data_updated_at) AS data_updated_at
  FROM
    income_statement
  WHERE
    label IN(
      {%- for label in var('int__earnings_waterfall')['cost_of_revenue_labels'] %}
      '{{ label }}'{% if not loop.last %},{% endif %}
      {%- endfor %}
    )
  GROUP BY
    ticker,
    period,
    quarter,
    year
),

gross_profit_labels AS(
  {{ label_bucket('income_statement', var('int__earnings_waterfall')['gross_profit_labels'], 'Gross Profit', mode='priority') }}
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
      '{{ var('int__earnings_waterfall')['operating_income_labels'] }}'
    )
),

net_income_labels AS(
  {{ label_bucket('income_statement', var('int__earnings_waterfall')['net_income_labels'], 'Net Income', mode='priority') }}
),

-- Calculations ----------------------------------------------------------------------------
operating_expenses_calculation AS(
  SELECT
    gpl.ticker,
    'Operating Expenses' AS label,
    gpl.period,
    gpl.quarter,
    gpl.year,
    (gpl.value - oil.value) AS value,
    GREATEST(gpl.data_updated_at, oil.data_updated_at) AS data_updated_at
  FROM
    gross_profit_labels AS gpl
  INNER JOIN operating_income_labels AS oil
    ON oil.ticker = gpl.ticker
    AND oil.period = gpl.period
),

other_expenses_calculation AS(
  SELECT
    nil.ticker,
    'Other Expenses' AS label,
    nil.period,
    nil.quarter,
    nil.year,
    (nil.value - oil.value) AS value,
    GREATEST(nil.data_updated_at, oil.data_updated_at) AS data_updated_at
  FROM
    net_income_labels AS nil
  INNER JOIN operating_income_labels AS oil
    ON oil.ticker = nil.ticker
    AND oil.period = nil.period
),

combined AS(
  SELECT
    *
  FROM
    revenue_labels

  UNION ALL
  SELECT
    *
  FROM
    cost_of_revenue_labels

  UNION ALL
  SELECT
    *
  FROM
    gross_profit_labels

  UNION ALL
  SELECT
    *
  FROM
    operating_expenses_calculation

  UNION ALL
  SELECT
    *
  FROM
    operating_income_labels

  UNION ALL
  SELECT
    *
  FROM
    other_expenses_calculation

  UNION ALL
  SELECT
    *
  FROM
    net_income_labels
),

reconciled AS(
  SELECT
    c.* EXCEPT(value),
    CASE
      WHEN c.label = 'Cost of Revenue'
        AND rl.value IS NOT NULL
        AND gpl.value IS NOT NULL
        AND ABS(rl.value - c.value - gpl.value) > 1000000
        THEN rl.value - gpl.value
      ELSE c.value
    END AS value
  FROM combined AS c
  LEFT JOIN revenue_labels AS rl
    ON rl.ticker = c.ticker
    AND rl.period = c.period
  LEFT JOIN gross_profit_labels AS gpl
    ON gpl.ticker = c.ticker
    AND gpl.period = c.period
)

SELECT * FROM reconciled