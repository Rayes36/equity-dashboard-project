WITH ttm_fact AS(
  SELECT
    *
  FROM {{ ref('int_earnings_waterfall__ttm') }}
)

SELECT * FROM ttm_fact
