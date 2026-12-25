-- Clean every ticket event. The export sometimes writes the same event twice: flag the copies.
with cleaned as (
    select
        trim(event_id)                      as event_id,
        trim(ticket_id)                     as ticket_id,
        {{ clean_text('event_type') }}      as event_type,
        {{ parse_datetime('event_at') }}    as event_at
    from {{ ref('raw_ticket_events') }}
)

select
    *,
    case
        when event_at is null then 'unreadable_date'
        when row_number() over (partition by ticket_id, event_type, event_at order by event_id) > 1
            then 'duplicate'
    end as dq_issue
from cleaned
