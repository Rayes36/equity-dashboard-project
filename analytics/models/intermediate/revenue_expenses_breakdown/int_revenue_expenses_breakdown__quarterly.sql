WITH income_statement AS(
  SELECT
    *
  FROM
    {{ ref('stg_financial__income_statements_quarterly') }}
),

revenue_labels AS(
  {{ label_bucket('income_statement', var('labels')['income_statement']['revenue'], 'Revenue', mode='priority') }}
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
      {%- for label in var('labels')['income_statement']['cost_of_revenue'] %}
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
  {{ label_bucket('income_statement', var('labels')['income_statement']['gross_profit'], 'Gross Profit', mode='priority') }}
),

net_income_labels AS(
  {{ label_bucket('income_statement', var('labels')['income_statement']['net_income'], 'Net Income', mode='priority') }}
),

operating_expenses_labels AS(
  SELECT
    ticker,
    'Operating Expenses' AS label,
    period,
    quarter,
    year,
    SUM(CAST(value AS BIGINT)) AS value,
    MAX(data_updated_at) AS data_updated_at
  FROM
    income_statement
  WHERE
    label IN(
      {%- for label in var('labels')['income_statement']['sgna'] + var('labels')['income_statement']['rnd'] + var('labels')['income_statement']['other_opex'] %}
      '{{ label }}'{% if not loop.last %},{% endif %}
      {%- endfor %}
    )
  GROUP BY
    ticker,
    period,
    quarter,
    year
),

sgna_labels AS(
  {{ label_bucket('income_statement', var('labels')['income_statement']['sgna'], 'SG&A', mode='priority') }}
),

rnd_labels AS(
  SELECT
    ticker,
    'R&D' AS label,
    period,
    quarter,
    year,
    SUM(CAST(value AS BIGINT)) AS value,
    MAX(data_updated_at) AS data_updated_at
  FROM
    income_statement
  WHERE
    label IN(
      {%- for label in var('labels')['income_statement']['rnd'] %}
      '{{ label }}'{% if not loop.last %},{% endif %}
      {%- endfor %}
    )
  GROUP BY
    ticker,
    period,
    quarter,
    year
),

other_labels AS(
  SELECT
    ticker,
    'Other' AS label,
    period,
    quarter,
    year,
    SUM(CAST(value AS BIGINT)) AS value,
    MAX(data_updated_at) AS data_updated_at
  FROM
    income_statement
  WHERE
    label IN(
      {%- for label in var('labels')['income_statement']['other_opex'] %}
      '{{ label }}'{% if not loop.last %},{% endif %}
      {%- endfor %}
    )
  GROUP BY
    ticker,
    period,
    quarter,
    year
),

combined AS(
  {{ combine_ctes([
    'revenue_labels',
    'cost_of_revenue_labels',
    'gross_profit_labels',
    'net_income_labels',
    'operating_expenses_labels',
    'sgna_labels',
    'rnd_labels',
    'other_labels'
  ]) }}
)

SELECT * FROM combined