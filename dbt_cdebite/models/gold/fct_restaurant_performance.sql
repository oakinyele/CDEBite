-- One row per restaurant for all loaded data.
-- All restaurants are kept, including inactive ones and ones with no orders.
-- Order counts cover all lifecycle groups. Money measures cover completed
-- orders only. Pending refunds are reported separately as exposure.

with orders as (
    -- order counts and money per restaurant, from the order-level Silver table
    select
        restaurant_id,
        count(*) as orders_placed,
        count_if(lifecycle_group = 'completed') as orders_completed,
        count_if(lifecycle_group = 'cancelled') as orders_cancelled,
        count_if(lifecycle_group = 'unfinished') as orders_unfinished,

        -- food value uses the subtotal, the same base as commission
        coalesce(sum(case when lifecycle_group = 'completed' then subtotal_amount end), 0) as completed_food_value,
        coalesce(sum(case when lifecycle_group = 'completed' then commission_amount end), 0) as commission_amount,
        coalesce(sum(case when lifecycle_group = 'completed' then delivery_fee end), 0) as delivery_fees,
        coalesce(sum(case when lifecycle_group = 'completed' then discount_amount end), 0) as discounts,
        coalesce(sum(case when lifecycle_group = 'completed' then approved_refund_amount end), 0) as approved_refunds,
        coalesce(sum(case when lifecycle_group = 'completed' then contribution_margin end), 0) as contribution_margin_complete_orders,

        count_if(lifecycle_group = 'completed' and margin_complete) as orders_margin_complete,
        count_if(lifecycle_group = 'completed' and not margin_complete) as orders_margin_incomplete,
        coalesce(sum(pending_refund_amount), 0) as pending_refund_exposure
    from {{ ref('int_orders') }}
    group by restaurant_id
)

select
    r.restaurant_id,
    r.restaurant_name,
    r.cuisine_type,
    r.city,
    r.is_active,
    r.avg_prep_time_mins,

    coalesce(o.orders_placed, 0) as orders_placed,
    coalesce(o.orders_completed, 0) as orders_completed,
    coalesce(o.orders_cancelled, 0) as orders_cancelled,
    coalesce(o.orders_unfinished, 0) as orders_unfinished,

    -- share of placed orders that were cancelled (empty when no orders)
    round(100.0 * o.orders_cancelled / nullif(o.orders_placed, 0), 2) as cancellation_rate_pct,

    coalesce(o.completed_food_value, 0) as completed_food_value,
    round(o.completed_food_value / nullif(o.orders_completed, 0), 2) as avg_completed_food_value,
    coalesce(o.commission_amount, 0) as commission_amount,
    coalesce(o.delivery_fees, 0) as delivery_fees,
    coalesce(o.discounts, 0) as discounts,
    coalesce(o.approved_refunds, 0) as approved_refunds,

    -- margin only where the courier cost is known
    coalesce(o.contribution_margin_complete_orders, 0) as contribution_margin_complete_orders,
    coalesce(o.orders_margin_complete, 0) as orders_margin_complete,
    coalesce(o.orders_margin_incomplete, 0) as orders_margin_incomplete,
    round(100.0 * o.orders_margin_complete / nullif(o.orders_completed, 0), 2) as margin_completeness_pct,

    coalesce(o.pending_refund_exposure, 0) as pending_refund_exposure
from {{ ref('stg_restaurants') }} r
left join orders o
    on o.restaurant_id = r.restaurant_id
