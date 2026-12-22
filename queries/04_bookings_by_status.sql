set time zone 'Europe/Moscow';

-- Количество бронирований с заездом в ноябре 2025 года по статусам.
-- Администратор сравнивает статусы ноябрьских заездов, включая отменённые брони.
select status, count(*)::int as bookings_count
from booking
where lower(stay) >= date '2025-11-01'
  and lower(stay) < date '2025-12-01'
group by status
order by bookings_count desc, status;
