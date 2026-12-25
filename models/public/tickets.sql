-- PUBLIC: ticket-level data for anyone to use. Column names and types are locked by a contract.
select
    ticket_id,
    customer_id,
    created_at,
    channel,
    priority,
    category,
    first_reply_minutes,
    is_fast_reply,
    resolution_minutes,
    was_reopened,
    csat_score
from {{ ref('fct_tickets') }}
