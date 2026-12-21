select
    user_id,
    full_name,
    lower(trim(email)) as email,
    phone_number,
    city,
    lower(trim(account_status)) as account_status,
    signup_at,
    updated_at,
    _airbyte_extracted_at as loaded_at
from {{ source('raw', 'users') }}

