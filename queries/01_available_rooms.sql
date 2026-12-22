set time zone 'Europe/Moscow';

-- Открытые для бронирования номера на первом–третьем этажах.
-- Администратор подбирает нижние этажи по пожеланию гостя; занятость на даты здесь не проверяется.
select room_id, room_code, floor_no, view_name
from room
where is_available
  and floor_no between 1 and 3
order by floor_no, room_code;
