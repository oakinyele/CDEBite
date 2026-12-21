select
    courier_id,
    trim(full_name) as full_name,
    phone_number,
    trim(city) as city,
    lower(trim(vehicle_type)) as vehicle_type,
    created_at,
    _airbyte_extracted_at as loaded_at
from {{ source('raw', 'couriers') }}
