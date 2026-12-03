WITH quarterly AS(
  SELECT
    *
  FROM
    {{ ref('int_revenue_expenses_breakdown__quarterly') }}
),

calculation AS(
  {{ ttm_sum('quarterly') }}
)

SELECT * FROM calculation WHERE value IS NOT NULL