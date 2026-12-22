set time zone 'Europe/Moscow';

-- Рейтинг гостей по ночам завершённых проживаний в ноябре 2025 года.
-- В зачёт идут завершённые бронирования; в рейтинг попадают гости с двумя и более прожитыми заездами.
-- Совпадающее число ночей даёт одинаковое место благодаря rank().
with november_stays as (
    select b.guest_id,
           least(upper(b.stay), date '2025-12-01')
           - greatest(lower(b.stay), date '2025-11-01') as nights
    from booking as b
    where b.status = 'completed'
      and b.stay && daterange(date '2025-11-01', date '2025-12-01', '[)')
), guest_totals as (
    select guest_id,
           sum(nights)::int as nights_total,
           count(*)::int as stays_count
    from november_stays
    group by guest_id
    having count(*) >= 2
)
select g.full_name,
       gt.nights_total,
       gt.stays_count,
       rank() over (order by gt.nights_total desc) as place
from guest_totals as gt
join guest as g using (guest_id)
order by place, g.full_name, g.guest_id;
