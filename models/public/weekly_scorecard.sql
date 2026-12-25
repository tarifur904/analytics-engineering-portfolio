-- PUBLIC: the weekly numbers a support leader checks. Medians, because reply times are skewed.
select
    cast(date_trunc('week', created_at) as date)        as week_start,
    count(*)                                            as tickets,
    median(first_reply_minutes)                         as median_first_reply_minutes,
    avg(cast(is_fast_reply as integer))                 as fast_reply_rate,
    avg(cast(was_reopened as integer))                  as reopen_rate,
    avg(cast(csat_score is not null as integer))        as csat_response_rate,
    avg(csat_score)                                     as avg_csat_score
from {{ ref('fct_tickets') }}
where date_trunc('week', created_at) < date_trunc('week', timestamp '{{ var("data_end_at") }}')
group by date_trunc('week', created_at)
