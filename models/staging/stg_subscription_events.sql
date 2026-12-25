-- Subscription starts and cancellations, with "canceled" and "cancelled" treated as one.
select
    trim(customer_id)                                           as customer_id,
    {{ clean_label('event_type', {'canceled': 'cancelled'}) }}  as event_type,
    {{ parse_datetime('event_at') }}                            as event_at
from {{ ref('raw_subscription_events') }}
