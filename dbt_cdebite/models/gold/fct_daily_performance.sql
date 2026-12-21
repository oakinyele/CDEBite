
select
    order_date_lisbon as business_date,

    -- Operational performance
    count(*) as orders_placed,
    count_if(lifecycle_group = 'completed') as orders_completed,
    count_if(lifecycle_group = 'cancelled') as orders_cancelled,
    count_if(lifecycle_group = 'unfinished') as orders_unfinished,

    -- Completed order financial performance
    coalesce(sum(case
        when lifecycle_group = 'completed' then total_amount
    end), 0) as completed_order_value,

    coalesce(sum(case
        when lifecycle_group = 'completed' then commission_amount
    end), 0) as commission_amount,

    coalesce(sum(case
        when lifecycle_group = 'completed' then delivery_fee
    end), 0) as delivery_fees,

    coalesce(sum(case
        when lifecycle_group = 'completed' then discount_amount
    end), 0) as discounts,

    coalesce(sum(case
        when lifecycle_group = 'completed' then approved_refund_amount
    end), 0) as approved_refunds,

    coalesce(sum(case
        when lifecycle_group = 'completed' then courier_cost
    end), 0) as courier_cost,

    -- Margin calculated only for complete orders
    coalesce(sum(case
        when lifecycle_group = 'completed'
         and margin_complete
        then contribution_margin
    end), 0) as contribution_margin_complete_orders,

    count_if(
        lifecycle_group = 'completed'
        and margin_complete
    ) as orders_margin_complete,

    count_if(
        lifecycle_group = 'completed'
        and not margin_complete
    ) as orders_margin_incomplete,

    round(
        100.0 * count_if(
            lifecycle_group = 'completed'
            and margin_complete
        ) / nullif(count_if(lifecycle_group = 'completed'), 0),
        2
    ) as margin_completeness_pct,

    -- Pending refund exposure
    coalesce(sum(pending_refund_amount), 0) as pending_refund_exposure

from {{ ref('int_orders') }}
group by order_date_lisbon

