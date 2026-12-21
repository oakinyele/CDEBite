with delivered as (
    select
        order_id,
        courier_id,
        cast(cast(convert_timezone('Europe/Lisbon', delivered_at) as timestamp_ntz) as date) as delivery_date,
        hour(cast(convert_timezone('Europe/Lisbon', delivered_at) as timestamp_ntz)) as delivery_hour
    from {{ ref('stg_orders') }}
    where order_status = 'delivered'
      and courier_id is not null
      and delivered_at is not null
),

counted as (
    select
        *,
        count(*) over (partition by courier_id, delivery_date) as deliveries_that_day
    from delivered
),

courier_day as (
    select
        courier_id,
        shift_date,
        sum(base_labour_cost) as day_base_labour_cost,
        avg(peak_bonus_per_order) as day_peak_bonus_per_order
    from {{ ref('slv_courier_shifts') }}
    group by courier_id, shift_date
),

joined as (
    select
        c.order_id,
        c.courier_id,
        c.delivery_date,
        c.delivery_hour,
        c.deliveries_that_day,
        cd.courier_id is not null as has_shift_that_day,
        c.delivery_hour in (12, 13, 14, 19, 20, 21) as is_peak_delivery,
        cast(cd.day_base_labour_cost / c.deliveries_that_day as number(14, 4)) as allocated_base_cost,
        case
            when cd.courier_id is null then null
            when c.delivery_hour in (12, 13, 14, 19, 20, 21) then cast(cd.day_peak_bonus_per_order as number(14, 4))
            else 0
        end as peak_bonus_cost
    from counted c
    left join courier_day cd
        on cd.courier_id = c.courier_id
       and cd.shift_date = c.delivery_date
)

select
    *,
    allocated_base_cost + peak_bonus_cost as courier_cost,
    case when has_shift_that_day then 'allocated' else 'no_shift_that_day' end as courier_cost_status
from joined
