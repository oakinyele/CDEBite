select
    restaurant_id,
    trim(restaurant_name) as restaurant_name,
    lower(trim(cuisine_type)) as cuisine_type,
    trim(street_address) as street_address,
    trim(city) as city,
    latitude,
    longitude,
    avg_prep_time_mins,
    is_active,
    created_at,
    updated_at,
    _airbyte_extracted_at as loaded_at
from {{ source('raw', 'restaurants') }}
