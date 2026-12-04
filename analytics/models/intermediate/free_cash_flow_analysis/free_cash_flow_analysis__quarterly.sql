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

net_income_labels AS(
  {{ label_bucket('income_statement', var('int__fcf_analysis')['net_income_labels'], 'Net Income', mode='priority') }}
),

dna_labels AS(
  SELECT
    ticker,
    'D&A' AS label,
    period,
    quarter,
    year,
    MAX(CAST(value AS BIGINT)) AS value,
    MAX(data_updated_at) AS data_updated_at
  FROM
    cash_flow
  WHERE
    label IN(
      '{{ var('int__fcf_analysis')['dna_labels'] }}'
    )
  GROUP BY
    ticker,
    period,
    quarter,
    year
),

sbc_labels AS(
  {{ label_bucket('cash_flow', var('int__fcf_analysis')['sbc_labels'], 'Share-Based Compensation', mode='priority') }}
),

working_capital_labels AS(
  {{ label_bucket('cash_flow', var('int__fcf_analysis')['working_capital_labels'], 'Working Capital', mode='sum') }}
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
      '{{ var('int__fcf_analysis')['operating_cash_flow_labels'] }}'
    )
),

capital_expenditures_labels AS(
  {{ label_bucket('cash_flow', var('int__fcf_analysis')['capital_expenditures_labels'], 'Capital Expenditures', mode='priority') }}
),

-- FCF Calculation --------------------------------------------------------------
others_calculation AS(
  SELECT
    ocf.ticker,
    'Others' AS label,
    ocf.period,
    ocf.quarter,
    ocf.year,
    ocf.value
      - COALESCE(ni.value, 0)
      - COALESCE(dna.value, 0)
      - COALESCE(sbc.value, 0)
      - COALESCE(wc.value, 0) AS value,
    GREATEST(
      ocf.data_updated_at,
      COALESCE(ni.data_updated_at, ocf.data_updated_at),
      COALESCE(dna.data_updated_at, ocf.data_updated_at),
      COALESCE(sbc.data_updated_at, ocf.data_updated_at),
      COALESCE(wc.data_updated_at, ocf.data_updated_at)
    ) AS data_updated_at
  FROM
    operating_cash_flow_labels AS ocf
  LEFT JOIN net_income_labels AS ni
    ON ni.ticker = ocf.ticker
    AND ni.period = ocf.period
  LEFT JOIN dna_labels AS dna
    ON dna.ticker = ocf.ticker
    AND dna.period = ocf.period
  LEFT JOIN sbc_labels AS sbc
    ON sbc.ticker = ocf.ticker
    AND sbc.period = ocf.period
  LEFT JOIN working_capital_labels AS wc
    ON wc.ticker = ocf.ticker
    AND wc.period = ocf.period
),

free_cash_flow_labels AS(
  SELECT
    ocf.ticker,
    'Free Cash Flow' AS label,
    ocf.period,
    ocf.quarter,
    ocf.year,
    ocf.value - ce.value AS value,
    GREATEST(ocf.data_updated_at, ce.data_updated_at) AS data_updated_at
  FROM
    operating_cash_flow_labels AS ocf
  INNER JOIN capital_expenditures_labels AS ce
    ON ce.ticker = ocf.ticker
    AND ce.period = ocf.period
),

combined AS(
  {{ combine_ctes([
    'net_income_labels',
    'dna_labels',
    'sbc_labels',
    'working_capital_labels',
    'operating_cash_flow_labels',
    'capital_expenditures_labels',
    'others_calculation',
    'free_cash_flow_labels'
  ]) }}
)

SELECT * FROM combined