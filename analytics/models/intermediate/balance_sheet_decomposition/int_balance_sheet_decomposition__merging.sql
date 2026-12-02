{{ config(materialized='ephemeral') }}
WITH quarterly AS(
  SELECT
    DISTINCT
    ticker,
    label,
    period,
    quarter,
    year,
    value,
    data_updated_at
  FROM
    {{ ref('stg_financial__balance_sheets_quarterly') }}
),

yearly AS(
  SELECT
    DISTINCT
    ticker,
    label,
    year,
    value,
    data_updated_at
  FROM
    {{ ref('stg_financial__balance_sheets_yearly') }}
),

get_q4 AS(
  SELECT
    y.ticker,
    y.label,
    CONCAT('Q4 ', y.year) AS period,
    4 AS quarter,
    y.year,
    y.value,
    y.data_updated_at
  FROM
    yearly AS y
  LEFT ANTI JOIN quarterly AS q
    ON q.ticker = y.ticker
    AND q.year = y.year
    AND q.quarter = 4
    AND q.label = y.label
),

combined AS(
  SELECT
    ticker,
    label,
    period,
    quarter,
    year,
    CAST(value AS BIGINT) AS value,
    data_updated_at
  FROM
    quarterly

  UNION ALL
    SELECT
    ticker,
    label,
    period,
    quarter,
    year,
    CAST(value AS BIGINT) AS value,
    data_updated_at
  FROM
    get_q4
)

SELECT * FROM combined