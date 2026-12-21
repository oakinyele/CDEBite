-- Passes when NO rows are returned.
-- Each courier may appear only once per day.
select courier_id, business_date, count(*) as row_count
from {{ ref('fct_courier_utilisation') }}
group by courier_id, business_date
having count(*) > 1
