-- Passes when NO rows are returned.
-- Gold totals must equal the totals in the order-level Silver table.
with gold as (
    select
        sum(orders_placed) as g_orders,
        sum(orders_completed) as g_completed,
        sum(commission_amount) as g_commission,
        sum(delivery_fees) as g_fees,
        sum(contribution_margin_complete_orders) as g_margin
    from {{ ref('fct_restaurant_performance') }}
),
silver as (
    select
        count(*) as s_orders,
        count_if(lifecycle_group = 'completed') as s_completed,
        sum(case when lifecycle_group = 'completed' then commission_amount end) as s_commission,
        sum(case when lifecycle_group = 'completed' then delivery_fee end) as s_fees,
        sum(contribution_margin) as s_margin
    from {{ ref('int_orders') }}
)
select *
from gold
cross join silver
where g_orders != s_orders
   or g_completed != s_completed
   or abs(g_commission - s_commission) > 0.01
   or abs(g_fees - s_fees) > 0.01
   or abs(g_margin - s_margin) > 0.01
