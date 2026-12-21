-- Passes when NO rows are returned.
-- Gold totals must equal the Silver totals they were built from.
with gold as (
    select
        sum(shift_hours) as g_hours,
        sum(base_labour_cost) as g_labour,
        sum(deliveries_completed) as g_deliveries,
        sum(peak_bonus_cost) as g_bonus
    from {{ ref('fct_courier_utilisation') }}
),
silver as (
    select
        (select sum(shift_hours) from {{ ref('int_courier_shifts') }}) as s_hours,
        (select sum(base_labour_cost) from {{ ref('int_courier_shifts') }}) as s_labour,
        (select count(*) from {{ ref('int_order_courier_cost') }}) as s_deliveries,
        (select sum(peak_bonus_cost) from {{ ref('int_order_courier_cost') }}) as s_bonus
)
select *
from gold
cross join silver
where abs(g_hours - s_hours) > 0.01
   or abs(g_labour - s_labour) > 0.01
   or g_deliveries != s_deliveries
   or abs(g_bonus - s_bonus) > 0.01
