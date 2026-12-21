select
    ticket_id,
    order_id as order_id_raw,
    lower(regexp_replace(trim(order_id), '^#', '')) as order_id,
    lower(trim(reason)) as reason,
    lower(trim(status)) as status,
    try_to_number(refund_amount, 12, 2) as refund_amount,
    try_to_timestamp_ntz(regexp_replace(trim(created_at), ' (\\d):', ' 0\\1:'), 'YYYY-MM-DD HH24:MI') as created_at,
    _airbyte_extracted_at as loaded_at
from {{ source('raw', 'support_refunds') }}
