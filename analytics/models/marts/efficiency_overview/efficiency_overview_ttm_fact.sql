WITH ttm_fact AS(
  SELECT
    *
  FROM {{ ref('int_efficiency_overview__ttm') }}
)

SELECT * FROM ttm_fact
