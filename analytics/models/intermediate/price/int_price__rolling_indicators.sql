WITH price_daily AS(
  SELECT
    *
  FROM
    {{ ref('stg_price__price_daily') }}
),

price_with_previous AS(
  SELECT
    *,
    LAG(high) OVER(
      PARTITION BY ticker
      ORDER BY date ASC
    ) AS previous_high,
    LAG(low) OVER(
      PARTITION BY ticker
      ORDER BY date ASC
    ) AS previous_low,
    LAG(close) OVER(
      PARTITION BY ticker
      ORDER BY date ASC
    ) AS previous_close
  FROM
    price_daily
),

calculation AS(
  SELECT
    ticker,
    date,
    high,
    low,
    close,
    adj_close,
    volume,
    ingested_at,
    previous_high,
    previous_low,
    previous_close,

    -- daily_change_pct
    (close - LAG(close) OVER(
      PARTITION BY ticker
      ORDER BY date ASC
    )) / LAG(close) OVER(
      PARTITION BY ticker
      ORDER BY date ASC
    ) * 100 AS daily_change_pct,

    -- SMA
    AVG(close) OVER(
      PARTITION BY ticker
      ORDER BY date ASC
      ROWS BETWEEN 9 PRECEDING AND CURRENT ROW
    ) AS sma_10,
    AVG(close) OVER(
      PARTITION BY ticker
      ORDER BY date ASC
      ROWS BETWEEN 19 PRECEDING AND CURRENT ROW
    ) AS sma_20,
    AVG(close) OVER(
      PARTITION BY ticker
      ORDER BY date ASC
      ROWS BETWEEN 49 PRECEDING AND CURRENT ROW
    ) AS sma_50,
    AVG(close) OVER(
      PARTITION BY ticker
      ORDER BY date ASC
      ROWS BETWEEN 99 PRECEDING AND CURRENT ROW
    ) AS sma_100,
    AVG(close) OVER(
      PARTITION BY ticker
      ORDER BY date ASC
      ROWS BETWEEN 199 PRECEDING AND CURRENT ROW
    ) AS sma_200,

    -- Volume
    AVG(volume) OVER(
      PARTITION BY ticker
      ORDER BY date ASC
      ROWS BETWEEN 49 PRECEDING AND CURRENT ROW
    ) AS avg_vol_50,

    -- high/lows/range
    MAX(close) OVER(
      PARTITION BY ticker
      ORDER BY date ASC
      ROWS BETWEEN 251 PRECEDING AND CURRENT ROW
    ) AS high_52w,
    MIN(close) OVER(
      PARTITION BY ticker
      ORDER BY date ASC
      ROWS BETWEEN 251 PRECEDING AND CURRENT ROW
    ) AS low_52w
  FROM
    price_with_previous
),

pivot_calculation AS(
  SELECT
    *,
    (previous_high + previous_low + previous_close) / 3.0 AS pivot_point_unrounded
  FROM
    calculation
)

SELECT
  ticker,
  date,
  high,
  low,
  close,
  adj_close,
  volume,
  daily_change_pct,
  sma_10,
  sma_20,
  sma_50,
  sma_100,
  sma_200,
  {{ dbt_utils.safe_divide('close - sma_200', 'sma_200') }} * 100 AS pct_from_sma_200,
  CASE
    WHEN close >= sma_200 THEN TRUE
    ELSE FALSE
  END AS above_sma_200,
  avg_vol_50,
  {{ dbt_utils.safe_divide('volume', 'avg_vol_50') }} AS rel_vol,
  high_52w,
  low_52w,
  {{ dbt_utils.safe_divide('close - low_52w', 'high_52w - low_52w') }} AS range_position_52w,
  ROUND(pivot_point_unrounded, 2) AS pivot_point,
  ROUND((2 * pivot_point_unrounded) - previous_low, 2) AS resistance_1,
  ROUND(pivot_point_unrounded + (previous_high - previous_low), 2) AS resistance_2,
  ROUND(previous_high + 2 * (pivot_point_unrounded - previous_low), 2) AS resistance_3,
  ROUND((2 * pivot_point_unrounded) - previous_high, 2) AS support_1,
  ROUND(pivot_point_unrounded - (previous_high - previous_low), 2) AS support_2,
  ROUND(previous_low - 2 * (previous_high - pivot_point_unrounded), 2) AS support_3,
  ingested_at AS data_updated_at
FROM
  pivot_calculation
ORDER BY
  ticker,
  date DESC