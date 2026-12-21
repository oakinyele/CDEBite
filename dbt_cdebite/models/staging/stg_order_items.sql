select
    order_item_id,
    order_id,
    trim(item_name) as item_name,
    lower(trim(item_category)) as item_category,
    quantity,
    cast(unit_price as number(12, 2)) as unit_price,
    cast(line_total as number(12, 2)) as line_total,
    created_at,
    _airbyte_extracted_at as loaded_at
from {{ source('raw', 'order_items') }}
