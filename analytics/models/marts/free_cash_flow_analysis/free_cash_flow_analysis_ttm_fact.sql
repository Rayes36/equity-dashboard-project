WITH ttm_fact AS(
  SELECT
    *
  FROM {{ ref('free_cash_flow_analysis__ttm') }}
)

SELECT * FROM ttm_fact
