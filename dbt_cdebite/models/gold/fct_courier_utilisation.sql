-- One row per courier per Lisbon day.
-- Measures RECORDED shift activity, not real working time.
-- "No deliveries" means none was recorded against that courier that day.

with shifts as (
    -- shift hours and base labour cost per courier per shift day
    select
        courier_id,
        shift_date as business_date,
        count(*) as shifts,
        sum(shift_hours) as shift_hours,
        sum(base_labour_cost) as base_labour_cost
    from {{ ref('int_courier_shifts') }}
    group by courier_id, shift_date
),

deliveries as (
    -- completed deliveries and peak bonus per courier per delivery day
    select
        courier_id,
        delivery_date as business_date,
        count(*) as deliveries_completed,
        count_if(is_peak_delivery) as peak_deliveries,
        coalesce(sum(peak_bonus_cost), 0) as peak_bonus_cost
    from {{ ref('int_order_courier_cost') }}
    group by courier_id, delivery_date
),

combined as (
    -- full join keeps shift days with no deliveries AND delivery days with no shift
    select
        coalesce(s.courier_id, d.courier_id) as courier_id,
        coalesce(s.business_date, d.business_date) as business_date,
        coalesce(s.shifts, 0) as shifts,

        -- NULL (not 0) when no shift is recorded: the cost is unknown
        s.shift_hours,
        s.base_labour_cost,

        coalesce(d.deliveries_completed, 0) as deliveries_completed,
        coalesce(d.peak_deliveries, 0) as peak_deliveries,

        -- peak bonus is 0 only when a shift exists; otherwise unknown (NULL)
        case when s.courier_id is not null
             then coalesce(d.peak_bonus_cost, 0)
        end as peak_bonus_cost

    from shifts s
    full outer join deliveries d
        on s.courier_id = d.courier_id
       and s.business_date = d.business_date
)

select
    courier_id,
    business_date,
    shifts,
    shift_hours,
    deliveries_completed,

    -- deliveries per shift hour (NULL when no shift hours are recorded)
    round(deliveries_completed / nullif(shift_hours, 0), 2) as deliveries_per_shift_hour,

    peak_deliveries,

    -- base labour and peak bonus are kept separate
    base_labour_cost,
    peak_bonus_cost,

    -- one combined figure, only when a shift record exists
    case
        when shifts > 0 then base_labour_cost + peak_bonus_cost
    end as total_courier_cost,

    round(base_labour_cost / nullif(deliveries_completed, 0), 2) as base_labour_cost_per_delivery,

    -- labour paid on shift days with no recorded delivery
    case
        when shifts > 0 and deliveries_completed = 0 then base_labour_cost
        else 0
    end as unallocated_labour_cost,

    case
        when shifts > 0 and deliveries_completed > 0 then 'shift_with_deliveries'
        when shifts > 0 then 'shift_no_deliveries'
        else 'deliveries_no_shift'
    end as utilisation_status
from combined
