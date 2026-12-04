WITH quarterly AS(
  SELECT
    *
  FROM
    {{ ref('int_free_cash_flow_analysis__quarterly') }}
  WHERE
    label IN(
      'Net Income',
      'Operating Cash Flow',
      'Capital Expenditures',
      'Free Cash Flow'
    )
),

calculation AS(
  {{ ttm_sum('quarterly') }}
)

SELECT * FROM calculation WHERE value IS NOT NULL
