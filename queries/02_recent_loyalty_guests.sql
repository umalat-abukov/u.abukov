set time zone 'Europe/Moscow';

-- Пять последних зарегистрированных гостей программы лояльности.
-- Ресепшен просматривает пять последних регистраций; при совпадении дат порядок задаёт guest_id.
select guest_id, full_name, email, registered_on, guest_type
from guest
where guest_type = 'loyalty'
order by registered_on desc, guest_id
limit 5;
