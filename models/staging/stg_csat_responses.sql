-- Satisfaction scores arrive as text: "4", " 4" and "4.0" all mean 4; "five" can't be used.
with cleaned as (
    select
        trim(ticket_id)                         as ticket_id,
        {{ parse_whole_number('score') }}       as csat_score
    from {{ ref('raw_csat_responses') }}
)

select
    *,
    case
        when csat_score is null then 'unreadable_score'
        when csat_score not between 1 and 5 then 'score_out_of_range'
    end as dq_issue
from cleaned
