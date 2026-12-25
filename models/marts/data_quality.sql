-- How many raw rows arrived, how many couldn't be used, and why. Nothing is dropped silently.
with flagged as (
    select
        'customers' as raw_table,
        dq_issue
    from {{ ref('stg_customers') }}
    union all
    select
        'tickets' as raw_table,
        dq_issue
    from {{ ref('stg_tickets') }}
    union all
    select
        'ticket_events' as raw_table,
        dq_issue
    from {{ ref('stg_ticket_events') }}
    union all
    select
        'csat_responses' as raw_table,
        dq_issue
    from {{ ref('stg_csat_responses') }}
)

select
    raw_table,
    coalesce(dq_issue, 'ok - used')                         as outcome,
    count(*)                                                as row_count,
    count(*) / sum(count(*)) over (partition by raw_table) as share
from flagged
group by raw_table, dq_issue
order by raw_table asc, row_count desc
