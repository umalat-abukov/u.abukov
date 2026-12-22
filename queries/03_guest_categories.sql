set time zone 'Europe/Moscow';

-- Категории заказчиков, зарегистрированных в 2025 году.
-- Управляющий определяет состав новых заказчиков за календарный год без повторов категорий.
select distinct guest_type
from guest
where registered_on >= date '2025-01-01'
  and registered_on < date '2026-01-01'
order by guest_type;
