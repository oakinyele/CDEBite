select
    contract_id,
    restaurant_id,
    trim(restaurant_name) as restaurant_name,
    try_to_number(commission_pct, 5, 2) as commission_pct,
    try_to_number(onboarding_fee, 12, 2) as onboarding_fee,
    try_to_date(effective_from) as effective_from,
    try_to_date(effective_to) as effective_to,
    _airbyte_extracted_at as loaded_at
from {{ source('raw', 'restaurant_contracts') }}
