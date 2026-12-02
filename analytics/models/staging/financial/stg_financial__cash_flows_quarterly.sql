WITH source AS(
  SELECT
    *
  FROM
    {{ source('financial', 'raw_cash_flows_quarterly') }}
),

cleaned AS(
  SELECT
    ticker,
    label,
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

period_map AS(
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

capex_source AS(
  SELECT
    s.ticker,
    s.label,
    s.concept,
    s.value,
    s.ingested_at,
    to_date(s.start) AS start_date,
    to_date(s.end) AS end_date,
    to_date(s.filed) AS filed_date
  FROM
    {{ source('financial', 'raw_supplemental_facts') }} AS s
  WHERE
    s.fact_kind = 'duration'
    AND s.value IS NOT NULL
    AND s.label IN(
      {%- for label in var('stg__cash_flows')['property_plant_equipment_labels'] %}
      '{{ label }}'{% if not loop.last %},{% endif %}
      {%- endfor %}
    )
),

ranked_capex_source AS(
  SELECT
    *,
    ROW_NUMBER() OVER(
      PARTITION BY ticker, label, start_date, end_date
      ORDER BY filed_date DESC
    ) AS rn
  FROM
    capex_source
),

latest_capex_source AS(
  SELECT
    ticker,
    label,
    concept,
    value,
    ingested_at,
    start_date,
    end_date
  FROM
    ranked_capex_source
  WHERE
    rn = 1
),

capex_ytd AS(
  SELECT
    ticker,
    label,
    concept,
    value,
    ingested_at,
    start_date,
    end_date,
    value - LAG(value, 1, 0) OVER(
      PARTITION BY ticker, label, start_date
      ORDER BY end_date
    ) AS quarter_value,
    LAG(end_date) OVER(
      PARTITION BY ticker, label, start_date
      ORDER BY end_date
    ) AS prev_end_date
  FROM
    latest_capex_source
),

mapped_capex_quarters AS(
  SELECT
    c.ticker,
    c.label,
    c.concept,
    c.quarter_value,
    c.ingested_at,
    c.start_date,
    c.end_date,
    c.prev_end_date,
    m.fq,
    m.fy
  FROM
    capex_ytd AS c
  INNER JOIN period_map AS m
    ON m.ticker = c.ticker
    AND m.end_date = c.end_date
),

ranked_capex_quarters AS(
  SELECT
    *,
    ROW_NUMBER() OVER(
      PARTITION BY ticker, label, fq, fy
      ORDER BY end_date DESC
    ) AS rn
  FROM
    mapped_capex_quarters
),

quarter_sized_spans AS(
  SELECT
    *
  FROM
    ranked_capex_quarters
  WHERE
    (prev_end_date IS NULL AND datediff(end_date, start_date) <= 120)
    OR (
      prev_end_date IS NOT NULL
      AND datediff(end_date, prev_end_date) <= 120
    )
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
    quarter_value AS value,
    ingested_at AS data_updated_at
  FROM
    quarter_sized_spans
  WHERE
    rn = 1
    AND quarter_value >= 0
),

supplement_without_statement_match AS(
  SELECT
    s.*
  FROM
    supplement AS s
  LEFT ANTI JOIN cleaned AS c
    ON c.ticker = s.ticker
    AND c.label = s.label
    AND c.quarter = s.quarter
    AND c.year = s.year
),

combined AS(
  SELECT
    *
  FROM
    cleaned

  UNION ALL
  SELECT
    *
  FROM
    supplement_without_statement_match
)

SELECT
  *
FROM
  combined