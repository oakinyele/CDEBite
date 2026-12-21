select
    campaign_promo_id,
    upper(trim(promo_code)) as promo_code,
    trim(campaign_name) as campaign_name,
    lower(trim(discount_type)) as discount_type,
    try_to_number(discount_value, 12, 2) as discount_value,
    try_to_number(min_order_subtotal, 12, 2) as min_order_subtotal,
    trim(target_city) as target_city,
    try_to_date(start_date) as start_date,
    try_to_date(end_date) as end_date,
    _airbyte_extracted_at as loaded_at
from {{ source('raw', 'marketing_promos') }}
