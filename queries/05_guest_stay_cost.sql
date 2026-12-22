set time zone 'Europe/Moscow';

-- Оценка стоимости завершённых проживаний, пересекающих ноябрь 2025 года.
-- Полное проживание оценивается по текущему тарифу категории; это не история платежей.
select b.booking_id,
       g.full_name,
       r.room_code,
       rt.name as room_type,
       upper(b.stay) - lower(b.stay) as nights,
       rt.nightly_rate,
       (upper(b.stay) - lower(b.stay)) * rt.nightly_rate as stay_total
from booking as b
join guest as g using (guest_id)
join room as r using (room_id)
join room_type as rt using (room_type_id)
where b.status = 'completed'
  and b.stay && daterange(date '2025-11-01', date '2025-12-01', '[)')
order by lower(b.stay), b.booking_id;
