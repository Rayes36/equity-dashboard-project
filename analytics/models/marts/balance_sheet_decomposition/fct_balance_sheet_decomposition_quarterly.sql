WITH data AS(
  SELECT
    *
  FROM
    {{ ref('int_balance_sheet_decomposition__quarterly') }}
)

SELECT * FROM data