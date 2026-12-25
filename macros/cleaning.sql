{#
  Reusable cleaning functions. Each one returns null (never an error) for a
  value it can't read, so the row can be flagged instead of breaking the build.
#}


{# Placeholders that mean "no value". "na" is NOT here: in this data it means North America. #}
{% macro missing_value_words() -%}
    '', 'n/a', 'null', 'none', 'unknown', '-', 'tbd'
{%- endmacro %}


{# Trim, lower-case, and turn placeholders into real nulls.   ' N/A ' -> null,  'EU ' -> 'eu' #}
{% macro clean_text(column) -%}
    case
        when lower(trim({{ column }})) in ({{ missing_value_words() }}) then null
        else lower(trim({{ column }}))
    end
{%- endmacro %}


{# clean_text, then map known alternatives to one value.   'e-mail' -> 'email',  'p1' -> 'urgent' #}
{% macro clean_label(column, alternatives={}) -%}
    {%- if alternatives | length == 0 -%}
        {{ clean_text(column) }}
    {%- else -%}
        case {{ clean_text(column) }}
            {%- for raw, standard in alternatives.items() %}
            when '{{ raw }}' then '{{ standard }}'
            {%- endfor %}
            else {{ clean_text(column) }}
        end
    {%- endif -%}
{%- endmacro %}


{#
  Read a date-time written in any of the formats the source systems use (all UTC):
    2025-08-31T03:13:47Z   2025-08-31 03:13:47   08/31/2025 03:13:47   1756610027
  Day-first dates (31/08/2025) are rejected on purpose: 03/02/2025 is ambiguous.
#}
{% macro parse_datetime(column) -%}
    coalesce(
        try_strptime(trim({{ column }}), '%Y-%m-%dT%H:%M:%SZ'),
        try_strptime(trim({{ column }}), '%Y-%m-%d %H:%M:%S'),
        try_strptime(trim({{ column }}), '%m/%d/%Y %H:%M:%S'),
        case
            when regexp_full_match(trim({{ column }}), '[0-9]{9,10}')
                then make_timestamp(cast(trim({{ column }}) as bigint) * 1000000)
        end
    )
{%- endmacro %}


{# Read a whole number stored as text.   ' 4' -> 4,  '4.0' -> 4,  'five' -> null #}
{% macro parse_whole_number(column) -%}
    case
        when regexp_full_match(trim({{ column }}), '-?[0-9]+(\.0+)?')
            then cast(cast(trim({{ column }}) as double) as integer)
    end
{%- endmacro %}
