WITH source AS(
  SELECT
    *
  FROM
    {{ source('financial', 'raw_income_statements_quarterly') }}
),

yearly_source AS(
  SELECT
    ticker,
    label,
    CAST(regexp_extract(period, '(\\d{4})') AS INT) AS year
  FROM
    {{ source('financial', 'raw_income_statements_yearly') }}
  WHERE
    is_abstract = false
    AND value IS NOT NULL
),

cleaned AS(
  SELECT
    ticker,
    CASE
      WHEN
        label = 'Earnings Per Share (Derived)' AND concept = 'EarningsPerShareDiluted'
        THEN 'Earnings Per Share, Diluted'
      WHEN
        label = 'Earnings Per Share (Derived)' AND concept = 'EarningsPerShareBasic'
        THEN 'Earnings Per Share, Basic'
      ELSE
        label
    END AS label,
    concept,
    depth,
    is_total,
    CASE
      WHEN section IS NULL THEN 'Main'
      ELSE 'Additional'
    END AS section,
    period,
    CAST(regexp_extract(period, 'Q(\\d)') AS INT) AS quarter,
    CAST(regexp_extract(period, '(\\d{4})') AS INT) AS year,
    value,
    ingested_at AS data_updated_at
  FROM
    source
  WHERE
    is_abstract = false
    AND value IS NOT NULL
),

filing_primary_dates AS(
  SELECT
    ticker,
    to_date(filed) AS filed_date,
    MAX(to_date(end)) AS primary_date
  FROM
    {{ source('financial', 'raw_supplemental_facts') }}
  WHERE
    fact_kind = 'instant'
    AND value IS NOT NULL
    AND form IN ('10-K', '10-Q', '10-K/A', '10-Q/A')
  GROUP BY
    ticker,
    to_date(filed)
),

filing_period_facts AS(
  SELECT
    s.ticker,
    to_date(s.end) AS end_date,
    CAST(
      CASE
        WHEN s.fp = 'FY' THEN '4'
        ELSE regexp_extract(s.fp, 'Q(\\d)')
      END AS INT
    ) AS fq,
    s.fy,
    to_date(s.filed) AS filed_date
  FROM
    {{ source('financial', 'raw_supplemental_facts') }} AS s
  INNER JOIN filing_primary_dates AS p
    ON p.ticker = s.ticker
    AND p.filed_date = to_date(s.filed)
    AND p.primary_date = to_date(s.end)
  WHERE
    s.fact_kind = 'instant'
    AND s.value IS NOT NULL
),

ranked_filing_period_facts AS(
  SELECT
    *,
    ROW_NUMBER() OVER(
      PARTITION BY ticker, end_date
      ORDER BY filed_date DESC
    ) AS rn
  FROM
    filing_period_facts
),

period_map_raw AS(
  SELECT
    ticker,
    end_date,
    fq,
    fy
  FROM
    ranked_filing_period_facts
  WHERE
    rn = 1
),

ranked_period_map AS(
  SELECT
    *,
    ROW_NUMBER() OVER(
      PARTITION BY ticker, fq, fy
      ORDER BY ABS(year(end_date) - fy), end_date DESC
    ) AS rn
  FROM
    period_map_raw
),

period_map AS(
  SELECT
    ticker,
    end_date,
    fq,
    fy
  FROM
    ranked_period_map
  WHERE
    rn = 1
),

supplement_source AS(
  SELECT
    s.ticker,
    s.label,
    s.concept,
    s.value,
    s.ingested_at,
    to_date(s.end) AS end_date,
    to_date(s.filed) AS filed_date,
    datediff(to_date(s.end), to_date(s.start)) AS duration_days
  FROM
    {{ source('financial', 'raw_supplemental_facts') }} AS s
  WHERE
    s.fact_kind = 'duration'
    AND s.value IS NOT NULL
),

quarterly_supplement_source AS(
  SELECT
    ticker,
    label,
    concept,
    value,
    ingested_at,
    end_date,
    filed_date
  FROM
    supplement_source
  WHERE
    duration_days BETWEEN 80 AND 100
),

ranked_supplement AS(
  SELECT
    *,
    ROW_NUMBER() OVER(
      PARTITION BY ticker, label, end_date
      ORDER BY filed_date DESC
    ) AS rn
  FROM
    quarterly_supplement_source
),

latest_supplement AS(
  SELECT
    ticker,
    label,
    concept,
    value,
    ingested_at,
    end_date
  FROM
    ranked_supplement
  WHERE
    rn = 1
),

mapped_supplement AS(
  SELECT
    s.ticker,
    s.label,
    s.concept,
    s.value,
    s.ingested_at,
    m.fq,
    m.fy
  FROM
    latest_supplement AS s
  INNER JOIN period_map AS m
    ON m.ticker = s.ticker
    AND m.end_date = s.end_date
),

supplement AS(
  SELECT
    ticker,
    label,
    concept,
    CAST(NULL AS BIGINT) AS depth,
    CAST(NULL AS BOOLEAN) AS is_total,
    'Supplement' AS section,
    CONCAT('Q', CAST(fq AS STRING), ' ', CAST(fy AS STRING)) AS period,
    fq AS quarter,
    fy AS year,
    value,
    ingested_at AS data_updated_at
  FROM
    mapped_supplement
),

supplement_without_statement_match AS(
  SELECT
    s.*
  FROM
    supplement AS s
  LEFT ANTI JOIN cleaned AS c
    ON c.ticker = s.ticker
    AND c.label = s.label
),

supplement_yearly_status AS(
  SELECT
    s.*,
    CASE
      WHEN EXISTS(
        SELECT
          1
        FROM
          yearly_source AS y
        WHERE
          y.ticker = s.ticker
          AND y.label = s.label
          AND y.year = s.year
      ) THEN TRUE
      ELSE FALSE
    END AS has_yearly_match
  FROM
    supplement_without_statement_match AS s
),

supplement_for_output AS(
  SELECT
    ticker,
    label,
    concept,
    depth,
    is_total,
    section,
    period,
    quarter,
    year,
    value,
    data_updated_at
  FROM
    supplement_yearly_status
  WHERE
    NOT (quarter = 4 AND has_yearly_match)
),

combined AS(
  {{ combine_ctes(['cleaned', 'supplement_for_output']) }}
)

SELECT
  *
FROM
  combined
