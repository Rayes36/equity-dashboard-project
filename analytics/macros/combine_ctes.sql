{% macro combine_ctes(ctes, columns=none) %}
{%- set select_cols = columns | join(', ') if columns else '*' -%}
{%- for cte in ctes %}
  SELECT
    {{ select_cols }}
  FROM
    {{ cte }}
  {%- if not loop.last %}

  UNION ALL
  {%- endif %}
{%- endfor %}
{% endmacro %}