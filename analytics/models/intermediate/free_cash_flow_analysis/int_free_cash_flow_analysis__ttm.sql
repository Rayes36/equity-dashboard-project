WITH quarterly AS(
  SELECT
    *
  FROM
    {{ ref('int_free_cash_flow_analysis__quarterly') }}
),

calculation AS(
  {{ ttm_sum('quarterly') }}
)

SELECT * FROM calculation WHERE value IS NOT NULL
