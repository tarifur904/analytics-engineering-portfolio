-- Fails if any public table has a column that looks like personal data.
-- Checks the actual warehouse, so it also catches columns nobody documented.
select
    table_name,
    column_name
from information_schema.columns
where
    table_schema = 'public'
    and regexp_matches(lower(column_name), 'email|phone|name|address|birth|passport')
