select
    order_id,
    count(*) as payment_attempts,
    count_if(payment_status = 'succeeded') as succeeded_attempts,
    count_if(payment_status = 'failed') as failed_attempts,
    count_if(payment_status = 'succeeded') > 0 as is_paid,
    sum(case when payment_status = 'succeeded' then amount else 0 end) as amount_paid,
    max_by(payment_status, attempt_number) as final_status,
    max_by(payment_method, attempt_number) as final_payment_method,
    min(created_at) as first_attempt_at,
    max(created_at) as last_attempt_at
from {{ ref('stg_payments') }}
group by order_id
