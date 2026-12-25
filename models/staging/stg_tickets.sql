-- Clean every ticket row. Rows that can't be used are kept and flagged in dq_issue.
with cleaned as (
    select
        trim(ticket_id)                         as ticket_id,
        lower(trim(requester_email))            as email,
        {{ parse_datetime('created_at') }}      as created_at,
        {{ clean_label('channel', {'e-mail': 'email', 'live chat': 'chat'}) }} as channel,
        {{ clean_label('priority', {'p1': 'urgent', 'p2': 'high', 'p3': 'normal', 'p4': 'low'}) }} as priority,
        {{ clean_label('category') }}           as category
    from {{ ref('raw_tickets') }}
)

select
    *,
    case
        when created_at is null then 'unreadable_date'
        when channel not in ('email', 'chat', 'phone') or channel is null then 'unknown_channel'
        when priority not in ('low', 'normal', 'high', 'urgent') or priority is null then 'unknown_priority'
    end as dq_issue
from cleaned
