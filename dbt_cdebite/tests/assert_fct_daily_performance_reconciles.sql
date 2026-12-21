-- Compares the Gold table with its Silver source.
-- The test passes when this query returns NO rows.

with gold as (
    -- totals taken from the Gold daily table
    select
        sum(orders_placed) as g_orders,
        sum(orders_completed) as g_completed,
        sum(commission_amount) as g_commission,
        sum(contribution_margin_complete_orders) as g_margin
    from {{ ref('fct_daily_performance') }}
),

silver as (
    -- the same totals taken straight from the order-level Silver table
    select
        count(*) as s_orders,
        count_if(lifecycle_group = 'completed') as s_completed,
        sum(case when lifecycle_group = 'completed' then commission_amount end) as s_commission,
        sum(contribution_margin) as s_margin
    from {{ ref('int_orders') }}
)

-- return a row only if any total differs (money allowed 1 cent of rounding)
select *
from gold
cross join silver
where g_orders != s_orders 
   or g_completed != s_completed
   or abs(g_commission - s_commission) > 0.01
   or abs(g_margin - s_margin) > 0.01
