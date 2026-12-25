-- One row per customer: plan, region, and whether (and when) they cancelled.
with customers as (
    select * from {{ ref('stg_customers') }}
    where dq_issue is null
),

cancellations as (
    select
        customer_id,
        min(event_at) as cancelled_at
    from {{ ref('stg_subscription_events') }}
    where event_type = 'cancelled'
    group by customer_id
),

ticket_counts as (
    select
        customer_id,
        count(*) as ticket_count
    from {{ ref('fct_tickets') }}
    where customer_id is not null
    group by customer_id
)

select
    customers.customer_id,
    customers.plan,
    coalesce(customers.region, 'UNKNOWN')       as region,
    customers.signup_at,
    cancellations.cancelled_at,
    cancellations.cancelled_at is not null      as is_cancelled,
    coalesce(ticket_counts.ticket_count, 0)     as ticket_count
from customers
left join cancellations on customers.customer_id = cancellations.customer_id
left join ticket_counts on customers.customer_id = ticket_counts.customer_id
