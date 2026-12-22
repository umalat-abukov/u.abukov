set time zone 'Europe/Moscow';

-- Номера, свободные на весь период с 20 по 23 декабря 2025 года.
-- Ресепшен проверяет занятость по пересечению полуоткрытых диапазонов [заезд, выезд).
-- Следующее запланированное заселение включено в результат для планирования смены.
select r.room_code,
       rt.name as room_type,
       rt.nightly_rate,
       next_booking.next_check_in
from room as r
join room_type as rt using (room_type_id)
left join lateral (
    select lower(b.stay) as next_check_in
    from booking as b
    where b.room_id = r.room_id
      and b.status in ('confirmed', 'checked_in')
      and lower(b.stay) >= date '2025-12-23'
    order by lower(b.stay), b.booking_id
    limit 1
) as next_booking on true
left join booking as occupied
  on occupied.room_id = r.room_id
 and occupied.status <> 'cancelled'
 and occupied.stay && daterange(date '2025-12-20', date '2025-12-23', '[)')
where r.is_available
  and occupied.booking_id is null
order by rt.nightly_rate, r.room_code;
