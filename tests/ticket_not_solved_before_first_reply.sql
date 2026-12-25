-- A ticket can't be solved before anyone replied to it.
select ticket_id
from {{ ref('fct_tickets') }}
where resolution_minutes < first_reply_minutes
