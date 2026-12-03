WITH quarterly AS(
  SELECT
    *
  FROM
    {{ ref('int_financial_overview__quarterly') }}
),

calculation AS(
  {{ ttm_sum('quarterly') }}
)

SELECT * FROM calculation WHERE value IS NOT NULL