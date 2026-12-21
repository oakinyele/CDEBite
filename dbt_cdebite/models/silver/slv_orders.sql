with orders as (
    select
        *,
        cast(cast(convert_timezone('Europe/Lisbon', placed_at) as timestamp_ntz) as date) as order_date_lisbon,
        cast(cast(convert_timezone('UTC', placed_at) as timestamp_ntz) as date) as order_date_utc
    from {{ ref('stg_orders') }}
),

refunds as (
    select
        order_id,
        sum(case when status = 'approved' then refund_amount else 0 end) as approved_refund_amount,
        sum(case when status = 'pending' then refund_amount else 0 end) as pending_refund_amount
    from {{ ref('stg_support_refunds') }}
    group by order_id
),

enriched as (
    select
        o.order_id,
        o.user_id,
        o.restaurant_id,
        o.courier_id,
        o.order_status,
        case
            when o.order_status = 'delivered' then 'completed'
            when o.order_status = 'cancelled' then 'cancelled'
            else 'unfinished'
        end as lifecycle_group,
        o.placed_at,
        o.delivered_at,
        o.cancelled_at,
        o.order_date_lisbon,
        o.order_date_utc,
        o.promo_code,
        o.promo_code_raw,
        o.subtotal_amount,
        o.delivery_fee,
        o.discount_amount,
        o.total_amount,
        ct.contract_id,
        ct.commission_pct,
        cast(o.subtotal_amount * ct.commission_pct / 100 as number(14, 4)) as commission_amount,
        coalesce(r.approved_refund_amount, 0) as approved_refund_amount,
        coalesce(r.pending_refund_amount, 0) as pending_refund_amount,
        p.payment_attempts,
        p.is_paid,
        p.amount_paid,
        cc.courier_cost,
        cc.courier_cost_status
    from orders o
    left join {{ ref('stg_restaurant_contracts') }} ct
        on ct.restaurant_id = o.restaurant_id
       and o.order_date_lisbon between ct.effective_from and ct.effective_to
    left join refunds r on r.order_id = o.order_id
    left join {{ ref('slv_order_payments') }} p on p.order_id = o.order_id
    left join {{ ref('slv_order_courier_cost') }} cc on cc.order_id = o.order_id
)

select
    *,
    case
        when lifecycle_group = 'completed'
        then commission_amount + delivery_fee - discount_amount - approved_refund_amount
    end as margin_before_courier_cost,
    case
        when lifecycle_group = 'completed' and courier_cost is not null
        then commission_amount + delivery_fee - discount_amount - approved_refund_amount - courier_cost
    end as contribution_margin,
    (lifecycle_group = 'completed' and courier_cost is not null) as margin_complete
from enriched
