{#
  The answer to the project's question: does a fast first reply (within 60 minutes)
  lower the chance a customer cancels within 90 days?

  Two ways to compare fast-reply and slow-reply customers:

    naive            all fast vs all slow. Misleading: urgent tickets get the fastest
                     replies AND come from customers who were already about to leave.
    same_priority    fast vs slow WITHIN each ticket priority, then averaged using each
                     priority's share of customers. Compares like with like.

  effect_points < 0 means fast replies go with fewer cancellations.
#}
with by_priority as (
    select
        priority,
        count(*)                                                       as customers,
        avg(case when is_fast_reply then churned::int end)             as churn_rate_fast,
        avg(case when not is_fast_reply then churned::int end)         as churn_rate_slow
    from {{ ref('churn_cohort') }}
    group by priority
),

overall as (
    select
        count(*)                                                       as customers,
        avg(case when is_fast_reply then churned::int end)             as churn_rate_fast,
        avg(case when not is_fast_reply then churned::int end)         as churn_rate_slow
    from {{ ref('churn_cohort') }}
)

select
    'naive'                                                            as comparison,
    customers,
    round(100 * (churn_rate_fast - churn_rate_slow), 1)                as effect_points
from overall

union all

select
    'same_priority'                                                    as comparison,
    sum(customers)                                                     as customers,
    round(100 * sum(customers * (churn_rate_fast - churn_rate_slow)) / sum(customers), 1) as effect_points
from by_priority
