select
    shift_id,
    courier_id,
    city,
    vehicle_type,
    shift_start_ts,
    shift_end_ts,
    shift_start_wall,
    shift_end_wall,
    cast(shift_start_wall as date) as shift_date,
    cast(datediff('minute', shift_start_wall, shift_end_wall) / 60.0 as number(6, 2)) as shift_hours,
    cast(shift_end_wall as date) > cast(shift_start_wall as date) as crosses_midnight,
    base_hourly_rate,
    peak_bonus_per_order,
    cast(datediff('minute', shift_start_wall, shift_end_wall) / 60.0 * base_hourly_rate as number(12, 2)) as base_labour_cost
from {{ ref('stg_courier_shifts') }}
