set time zone 'Europe/Moscow';

-- Число подтверждённых бронирований по каждому номеру.
-- Управляющий сравнивает брони со статусом confirmed за весь набор данных; номера без таких броней остаются с нулём.
select r.room_code,
       rt.name as room_type,
       count(b.booking_id)::int as confirmed_count
from room as r
join room_type as rt using (room_type_id)
left join booking as b
  on b.room_id = r.room_id
 and b.status = 'confirmed'
group by r.room_id, r.room_code, rt.name
order by confirmed_count desc, r.room_code;
