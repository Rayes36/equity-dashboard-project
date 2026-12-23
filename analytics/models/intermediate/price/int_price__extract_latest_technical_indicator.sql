WITH technical_indicator_daily AS(
  SELECT
    *
  FROM
    {{ ref('int_price__technical_indicators_daily') }}
),

tagging_latest AS(
  SELECT
    ticker,
    date,
    high,
    low,
    close,
    LAG(close) OVER (PARTITION BY ticker ORDER BY date ASC) AS prev_close,
    daily_change_pct AS change_pct,
    high_52w,
    low_52w,
    range_position_52w,
    sma_10,
    sma_20,
    sma_50,
    sma_100,
    sma_200,
    ema_10,
    ema_20,
    ema_50,
    ema_100,
    ema_200,
    pivot_point,
    resistance_1,
    resistance_2,
    resistance_3,
    support_1,
    support_2,
    support_3,
    pct_from_sma_200,
    rsi_14,
    rel_vol,
    avg_vol_50,
    macd_hist,
    data_updated_at,
    ROW_NUMBER() OVER (PARTITION BY ticker ORDER BY date DESC) AS rn
  FROM
    technical_indicator_daily
)

SELECT
  ticker,
  date,
  high,
  low,
  close,
  prev_close,
  close - prev_close AS change,
  change_pct,
  high_52w,
  low_52w,
  range_position_52w,
  sma_10,
  sma_20,
  sma_50,
  sma_100,
  sma_200,
  ema_10,
  ema_20,
  ema_50,
  ema_100,
  ema_200,
  pivot_point,
  resistance_1,
  resistance_2,
  resistance_3,
  support_1,
  support_2,
  support_3,
  pct_from_sma_200,
  rsi_14,
  rel_vol,
  avg_vol_50,
  macd_hist,
  data_updated_at
FROM
  tagging_latest
WHERE
  rn = 1