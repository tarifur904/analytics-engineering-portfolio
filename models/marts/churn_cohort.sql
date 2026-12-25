{#
  The table behind the analysis: each customer's FIRST ticket, whether it got a
  fast reply, and whether the customer cancelled within the next 90 days.

  Customers whose 90 days aren't over yet are left out. Otherwise recent
  tickets would look like they never lead to churn.
#}
with first_tickets as (
    select *
    from {{ ref('fct_tickets') }}
    where customer_id is not null
    qualify row_number() over (partition by customer_id order by created_at, ticket_id) = 1
)

select
    first_tickets.customer_id,
    first_tickets.ticket_id,
    first_tickets.is_fast_reply,
    -- what was known when the ticket arrived (used to make a fair comparison)
    customers.plan,
    customers.region,
    first_tickets.channel,
    first_tickets.priority,
    first_tickets.category,
    first_tickets.is_weekend,
    datediff('day', customers.signup_at, first_tickets.created_at)  as tenure_days,
    -- the outcome
    coalesce(
        customers.cancelled_at <= first_tickets.created_at + to_days({{ var('churn_window_days') }}),
        false
    )                                                               as churned
from first_tickets
inner join {{ ref('dim_customers') }} as customers
    on first_tickets.customer_id = customers.customer_id
where
    first_tickets.created_at + to_days({{ var('churn_window_days') }}) <= timestamp '{{ var("data_end_at") }}'
    and first_tickets.first_reply_minutes is not null
    and (customers.cancelled_at is null or customers.cancelled_at > first_tickets.created_at)
