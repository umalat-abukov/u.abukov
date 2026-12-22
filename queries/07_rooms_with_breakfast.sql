set time zone 'Europe/Moscow';

-- Категории с завтраком и минимум двумя открытыми номерами с Wi-Fi для двух гостей.
-- Ресепшен подбирает категорию для двух пар: каждый номер вмещает минимум двух человек; даты проверяются отдельно.
select rt.type_code,
       rt.name as room_type,
       rt.max_occupancy,
       rt.nightly_rate,
       count(r.room_id)::int as available_rooms
from room_type as rt
join amenity as a on a.code = 'wifi'
join room_amenity as ra on ra.amenity_id = a.amenity_id
join room as r on r.room_id = ra.room_id and r.room_type_id = rt.room_type_id
where rt.breakfast_included
  and rt.max_occupancy >= 2
  and r.is_available
group by rt.room_type_id, rt.type_code, rt.name, rt.max_occupancy, rt.nightly_rate
having count(r.room_id) >= 2
order by rt.nightly_rate, rt.type_code;
