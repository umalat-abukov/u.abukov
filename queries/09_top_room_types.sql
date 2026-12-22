set time zone 'Europe/Moscow';

-- Категории с максимальным числом завершённых ночёвок в 2025 году.
-- Руководитель гостиницы сравнивает фактическую загрузку категорий; при равенстве выводятся все лидеры.
with nights_by_type as (
    select rt.room_type_id,
           rt.type_code,
           rt.name,
           coalesce(sum(least(upper(b.stay), date '2026-01-01')
               - greatest(lower(b.stay), date '2025-01-01')) filter (where b.booking_id is not null), 0)::int as occupied_nights
    from room_type as rt
    left join room as r using (room_type_id)
    left join booking as b
      on b.room_id = r.room_id
     and b.status = 'completed'
     and b.stay && daterange(date '2025-01-01', date '2026-01-01', '[)')
    group by rt.room_type_id, rt.type_code, rt.name
), ranked_types as (
    select type_code,
           name,
           occupied_nights,
           rank() over (order by occupied_nights desc) as place
    from nights_by_type
)
select type_code, name, occupied_nights
from ranked_types
where place = 1
order by type_code;
