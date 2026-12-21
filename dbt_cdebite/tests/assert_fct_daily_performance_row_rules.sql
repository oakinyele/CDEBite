-- Checks two rules on every daily row.
-- The test passes when this query returns NO rows.

select
    business_date,
    orders_placed,
    orders_completed,
    orders_cancelled,
    orders_unfinished,
    orders_margin_complete,
    orders_margin_incomplete
from {{ ref('fct_daily_performance') }}
where
    -- every placed order belongs to exactly one lifecycle group
    orders_placed != orders_completed + orders_cancelled + orders_unfinished
    -- every completed order is either margin-complete or margin-incomplete
    or orders_completed != orders_margin_complete + orders_margin_incomplete
