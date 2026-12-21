select
    event_id,
    session_id,
    user_id,
    order_id,
    restaurant_id,
    lower(trim(event_name)) as event_name,
    event_timestamp,
    ingested_at,
    nullif(upper(trim(promo_code)), '') as promo_code,
    lower(trim(device_platform)) as device_platform,
    app_version,
    trim(city) as city,
    event_properties as event_properties_raw,
    try_parse_json(event_properties) as event_properties
from {{ source('raw', 'app_events') }}
