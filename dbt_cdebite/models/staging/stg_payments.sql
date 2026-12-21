select
    payment_id,
    order_id,
    attempt_number,
    lower(trim(payment_status)) as payment_status,
    lower(trim(payment_method)) as payment_method,
    upper(trim(currency)) as currency,
    cast(amount as number(12, 2)) as amount,
    provider_txn_ref,
    created_at,
    updated_at,
    _airbyte_extracted_at as loaded_at
from {{ source('raw', 'payments') }}
