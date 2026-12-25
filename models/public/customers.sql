-- PUBLIC: customer data that's safe to share. No email, and dates rounded to the month.
select
    customer_id,
    plan,
    region,
    cast(date_trunc('month', signup_at) as date)        as signup_month,
    is_cancelled,
    cast(date_trunc('month', cancelled_at) as date)     as cancelled_month,
    ticket_count
from {{ ref('dim_customers') }}
