select
    shift_id,
    courier_id,
    trim(city) as city,
    lower(trim(vehicle_type)) as vehicle_type,
    shift_start_ts,
    shift_end_ts,
    cast(convert_timezone('America/Los_Angeles', shift_start_ts) as timestamp_ntz) as shift_start_wall,
    cast(convert_timezone('America/Los_Angeles', shift_end_ts) as timestamp_ntz) as shift_end_wall,
    cast(base_hourly_rate as number(12, 2)) as base_hourly_rate,
    cast(peak_bonus_per_order as number(12, 2)) as peak_bonus_per_order,
    _airbyte_extracted_at as loaded_at
from {{ source('raw', 'courier_shifts') }}
