select
    H3_POINT_TO_CELL_STRING(location, 9) as hex_id,
    hour(ping_ts) as hour,
    count(distinct device_id) as unique_visitors
from {{ source('raw', 'raw_pings') }}
where location is not null
group by 1, 2