WITH quarterly AS(
  SELECT
    *
  FROM
    {{ ref('int_earnings_waterfall__quarterly') }}
),

calculation AS(
  {{ ttm_sum('quarterly') }}
)

SELECT * FROM calculation WHERE value IS NOT NULL