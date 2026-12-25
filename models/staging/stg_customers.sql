-- Clean every customer row. Rows that can't be used are kept and flagged in dq_issue.
with cleaned as (
    select
        trim(customer_id)                       as customer_id,
        lower(trim(primary_email))              as email,
        {{ clean_label('plan') }}               as plan,
        upper({{ clean_text('region') }})       as region,
        {{ parse_datetime('signup_at') }}       as signup_at,
        {{ parse_datetime('updated_at') }}      as updated_at
    from {{ ref('raw_customers') }}
)

select
    *,
    case
        when signup_at is null then 'unreadable_date'
        when plan not in ('basic', 'plus', 'premium') or plan is null then 'unknown_plan'
        -- a plan change can leave the old record behind: keep only the newest copy
        when row_number() over (partition by customer_id order by updated_at desc) > 1
            then 'older_copy'
    end as dq_issue
from cleaned
