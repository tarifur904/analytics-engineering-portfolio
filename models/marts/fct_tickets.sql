-- One row per usable ticket: who raised it, how fast it was answered, and how it ended.
with tickets as (
    select * from {{ ref('stg_tickets') }}
    where dq_issue is null
),

customers as (
    select
        customer_id,
        email
    from {{ ref('stg_customers') }}
    where dq_issue is null
),

events as (
    select
        ticket_id,
        min(event_at) filter (where event_type = 'agent_reply')    as first_reply_at,
        min(event_at) filter (where event_type = 'solved')         as solved_at,
        count(*) filter (where event_type = 'reopened') > 0        as was_reopened
    from {{ ref('stg_ticket_events') }}
    where dq_issue is null
    group by ticket_id
),

csat as (
    select
        ticket_id,
        csat_score
    from {{ ref('stg_csat_responses') }}
    where dq_issue is null
)

select
    tickets.ticket_id,
    customers.customer_id,              -- null when the email matches no customer (a guest)
    tickets.created_at,
    tickets.channel,
    tickets.priority,
    tickets.category,
    dayofweek(tickets.created_at) in (0, 6)                                     as is_weekend,
    (epoch(events.first_reply_at) - epoch(tickets.created_at)) / 60.0           as first_reply_minutes,
    (epoch(events.first_reply_at) - epoch(tickets.created_at)) / 60.0
    <= {{ var('fast_reply_minutes') }}                                      as is_fast_reply,
    (epoch(events.solved_at) - epoch(tickets.created_at)) / 60.0                as resolution_minutes,
    coalesce(events.was_reopened, false)                                        as was_reopened,
    csat.csat_score
from tickets
left join customers on tickets.email = customers.email
left join events on tickets.ticket_id = events.ticket_id
left join csat on tickets.ticket_id = csat.ticket_id
