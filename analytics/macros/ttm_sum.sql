{% macro ttm_sum(source) %}
  SELECT
    ticker,
    label,
    period,
    quarter,
    year,
    CASE
      WHEN COUNT(*) OVER(PARTITION BY ticker, label ORDER BY year, quarter ROWS BETWEEN 3 PRECEDING AND CURRENT ROW) = 4
       AND (year * 4 + quarter) - MIN(year * 4 + quarter) OVER(PARTITION BY ticker, label ORDER BY year, quarter ROWS BETWEEN 3 PRECEDING AND CURRENT ROW) = 3
      THEN SUM(value) OVER(PARTITION BY ticker, label ORDER BY year, quarter ROWS BETWEEN 3 PRECEDING AND CURRENT ROW)
    END AS value,
    data_updated_at
  FROM {{ source }}
{% endmacro %}