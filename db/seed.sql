-- Демонстрационные данные гостиницы. Латиница используется в идентификаторах,
-- русские имена и описания разрешены: база создаётся в UTF-8.
insert into guest (full_name, email, phone, registered_on, guest_type, company_name) values
    ('Anna Sokolova', 'anna.sokolova@example.com', '+79001000001', date '2024-02-01', 'loyalty', null),
    ('Boris Lebedev', 'boris.lebedev@example.com', '+79001000002', date '2024-03-15', 'corporate', 'Northline LLC'),
    ('Vera Orlova', 'vera.orlova@example.com', '+79001000003', date '2024-05-20', 'individual', null),
    ('Gleb Morozov', 'gleb.morozov@example.com', '+79001000004', date '2024-06-01', 'loyalty', 'Morozov Studio'),
    ('Daria Kim', 'daria.kim@example.com', '+79001000005', date '2024-07-11', 'individual', null),
    ('Egor Pavlov', 'egor.pavlov@example.com', '+79001000006', date '2024-08-02', 'corporate', 'Pavlov Audit'),
    ('Zhanna Volkova', 'zhanna.volkova@example.com', '+79001000007', date '2024-09-09', 'loyalty', null),
    ('Ilya Semenov', 'ilya.semenov@example.com', '+79001000008', date '2024-10-01', 'individual', 'Semenov Design'),
    ('Kira Belova', 'kira.belova@example.com', '+79001000009', date '2025-01-14', 'loyalty', null),
    ('Leonid Fomin', 'leonid.fomin@example.com', '+79001000010', date '2025-02-28', 'corporate', 'Fomin Logistics'),
    ('Marina Yudina', 'marina.yudina@example.com', '+79001000011', date '2025-04-03', 'individual', null),
    ('Nikita Egorov', 'nikita.egorov@example.com', '+79001000012', date '2025-05-19', 'individual', null),
    ('Olga Chernova', 'olga.chernova@example.com', '+79001000013', date '2025-08-22', 'loyalty', 'Chernova Partners'),
    ('Pavel Sidorov', 'pavel.sidorov@example.com', '+79001000014', date '2025-09-30', 'corporate', 'Sidorov Media'),
    ('Rita Antonova', 'rita.antonova@example.com', '9001000015', date '2025-11-05', 'individual', null),
    ('Semen Kruglov', 'semen.kruglov@example.com', '+7-900-100-00-16', date '2026-12-31', 'loyalty', null);

insert into room_type (type_code, name, description, max_occupancy, nightly_rate, breakfast_included) values
    ('standard', 'Стандарт', 'Комфортный номер с одной двуспальной кроватью', 2, 6500.00, false),
    ('twin', 'Твин', 'Номер с двумя отдельными кроватями', 2, 7000.00, false),
    ('comfort', 'Комфорт', 'Просторный номер с зоной отдыха', 3, 8900.00, true),
    ('family', 'Семейный', 'Семейный номер с дополнительными спальными местами', 4, 12500.00, true),
    ('business', 'Бизнес', 'Номер для деловых поездок с рабочей зоной', 2, 11000.00, true),
    ('studio', 'Студия', 'Номер с кухонной зоной для длительного проживания', 3, 14500.00, false),
    ('suite', 'Люкс', 'Просторный номер повышенной комфортности', 4, 24000.00, true),
    ('presidential', 'Президентский', 'Групповые апартаменты с гостиной и панорамным видом', 12, 65000.00, true),
    ('accessible', 'Доступный', 'Номер с адаптированной безбарьерной средой', 2, 7800.00, true);

insert into room (room_type_id, room_code, floor_no, is_available, view_name)
select rt.room_type_id, v.room_code, v.floor_no, v.is_available, v.view_name
from (values
    ('standard', '101', 1, true, 'Внутренний двор'),
    ('standard', '102', 1, true, null),
    ('twin', '103', 1, true, 'Сад'),
    ('twin', '201', 2, true, null),
    ('comfort', '202', 2, true, 'Город'),
    ('comfort', '203', 2, true, 'Сад'),
    ('family', '301', 3, true, 'Город'),
    ('family', '302', 3, true, null),
    ('business', '303', 3, true, 'Набережная'),
    ('business', '401', 4, true, 'Набережная'),
    ('studio', '402', 4, true, 'Город'),
    ('studio', '403', 4, false, null),
    ('suite', '501', 5, true, 'Панорама'),
    ('suite', '502', 5, true, 'Город'),
    ('presidential', '601', 6, true, 'Панорама'),
    ('accessible', '104', 1, true, null),
    ('standard', '204', 2, false, 'Внутренний двор'),
    ('comfort', '304', 3, true, 'Парк')
) as v(type_code, room_code, floor_no, is_available, view_name)
join room_type as rt using (type_code);

insert into amenity (code, name, description) values
    ('wifi', 'Wi-Fi', 'Беспроводной доступ в интернет'),
    ('breakfast', 'Доставка завтрака', 'Возможность доставки завтрака в номер, независимо от включения в тариф'),
    ('minibar', 'Мини-бар', 'Холодильник с напитками и закусками'),
    ('balcony', 'Балкон', 'Индивидуальный балкон или лоджия'),
    ('workspace', 'Рабочее место', 'Стол и эргономичное кресло'),
    ('bathtub', 'Ванна', 'Полноразмерная ванна в ванной комнате'),
    ('view_city', 'Вид на город', 'Окна номера выходят на город'),
    ('air_conditioning', 'Кондиционер', 'Индивидуальная система климат-контроля'),
    ('accessible_bathroom', 'Доступная ванная', 'Оборудование для безбарьерного доступа');

insert into room_amenity (room_id, amenity_id, quantity)
select r.room_id, a.amenity_id, v.quantity
from (values
    ('101', 'wifi', 1), ('101', 'workspace', 1), ('101', 'air_conditioning', 1),
    ('102', 'wifi', 1), ('102', 'minibar', 1),
    ('103', 'wifi', 1), ('103', 'balcony', 1),
    ('201', 'wifi', 1), ('201', 'minibar', 1),
    ('202', 'wifi', 1), ('202', 'breakfast', 1), ('202', 'workspace', 1), ('202', 'bathtub', 1),
    ('203', 'wifi', 1), ('203', 'balcony', 1), ('203', 'breakfast', 1),
    ('301', 'wifi', 1), ('301', 'breakfast', 1), ('301', 'minibar', 1),
    ('302', 'wifi', 1), ('302', 'balcony', 1),
    ('303', 'wifi', 1), ('303', 'workspace', 1), ('303', 'air_conditioning', 1),
    ('401', 'wifi', 1), ('401', 'workspace', 1),
    ('402', 'wifi', 1), ('402', 'minibar', 1), ('402', 'balcony', 1),
    ('403', 'wifi', 1), ('403', 'workspace', 1),
    ('501', 'wifi', 1), ('501', 'breakfast', 1), ('501', 'bathtub', 1),
    ('502', 'wifi', 1), ('502', 'balcony', 1),
    ('601', 'wifi', 1), ('601', 'breakfast', 1), ('601', 'minibar', 1), ('601', 'bathtub', 1),
    ('104', 'wifi', 1), ('104', 'accessible_bathroom', 1),
    ('204', 'wifi', 1), ('304', 'wifi', 1), ('304', 'view_city', 1)
) as v(room_code, amenity_code, quantity)
join room as r using (room_code)
join amenity as a on a.code = v.amenity_code;

-- Периоды указаны включительно по дате заезда и исключительно по дате выезда.
-- Отменённое бронирование номера 101 пересекается с активным, но не занимает номер.
insert into booking (guest_id, room_id, stay, guest_count, status, purpose, created_at, cancelled_at)
select g.guest_id, r.room_id, daterange(v.check_in, v.check_out, '[)'), v.guest_count,
       v.status, v.purpose,
       (v.check_in - 10)::timestamp at time zone 'Europe/Moscow',
       case when v.status = 'cancelled' then (v.check_in - 2)::timestamp at time zone 'Europe/Moscow' end
from (values
    ('anna.sokolova@example.com', '101', date '2025-11-04', date '2025-11-07', 2, 'completed', 'Отдых в городе'),
    ('boris.lebedev@example.com', '101', date '2025-11-08', date '2025-11-10', 1, 'completed', 'Деловая поездка'),
    ('vera.orlova@example.com', '102', date '2025-11-05', date '2025-11-08', 1, 'completed', 'Выходные в гостинице'),
    ('anna.sokolova@example.com', '101', date '2025-11-18', date '2025-11-21', 2, 'completed', 'Поездка на конференцию'),
    ('gleb.morozov@example.com', '101', date '2025-11-19', date '2025-11-22', 2, 'cancelled', 'Перенос поездки'),
    ('daria.kim@example.com', '103', date '2025-12-02', date '2025-12-05', 1, 'confirmed', 'Тур выходного дня'),
    ('zhanna.volkova@example.com', '202', date '2025-11-06', date '2025-11-09', 2, 'completed', 'Отпуск'),
    ('boris.lebedev@example.com', '201', date '2025-11-12', date '2025-11-14', 1, 'completed', 'Командировка'),
    ('ilya.semenov@example.com', '103', date '2025-11-13', date '2025-11-16', 2, 'completed', 'Семейный визит'),
    ('kira.belova@example.com', '202', date '2025-11-25', date '2025-11-28', 3, 'completed', 'Отдых'),
    ('leonid.fomin@example.com', '301', date '2025-11-07', date '2025-11-11', 4, 'completed', 'Семейная поездка'),
    ('marina.yudina@example.com', '302', date '2025-11-21', date '2025-11-24', 3, 'completed', 'Визит к родственникам'),
    ('olga.chernova@example.com', '303', date '2025-12-03', date '2025-12-06', 1, 'confirmed', 'Деловая встреча'),
    ('zhanna.volkova@example.com', '401', date '2025-12-11', date '2025-12-13', 2, 'confirmed', 'Короткий отдых'),
    ('egor.pavlov@example.com', '501', date '2025-11-05', date '2025-11-08', 2, 'completed', 'Юбилей'),
    ('egor.pavlov@example.com', '502', date '2025-11-20', date '2025-11-23', 2, 'completed', 'Отдых после работы'),
    ('vera.orlova@example.com', '203', date '2025-12-09', date '2025-12-12', 2, 'confirmed', 'Каникулы'),
    ('nikita.egorov@example.com', '104', date '2025-11-14', date '2025-11-16', 1, 'completed', 'Доступное размещение'),
    ('gleb.morozov@example.com', '304', date '2025-12-10', date '2025-12-12', 2, 'confirmed', 'Отдых в городе'),
    ('pavel.sidorov@example.com', '402', date '2025-11-19', date '2025-11-21', 2, 'completed', 'Длительная поездка'),
    ('ilya.semenov@example.com', '601', date '2025-12-12', date '2025-12-15', 4, 'confirmed', 'Семейный праздник'),
    ('anna.sokolova@example.com', '202', date '2025-12-20', date '2025-12-23', 2, 'confirmed', 'Зимний отдых'),
    ('boris.lebedev@example.com', '303', date '2025-12-21', date '2025-12-24', 1, 'confirmed', 'Рабочая поездка'),
    ('marina.yudina@example.com', '501', date '2025-12-26', date '2025-12-29', 2, 'confirmed', 'Новогодние каникулы'),
    ('kira.belova@example.com', '301', date '2025-12-27', date '2025-12-31', 4, 'confirmed', 'Семейные каникулы'),
    ('olga.chernova@example.com', '601', date '2026-01-05', date '2026-01-08', 12, 'confirmed', 'Праздничная поездка группы')
) as v(email, room_code, check_in, check_out, guest_count, status, purpose)
join guest as g on g.email = v.email
join room as r on r.room_code = v.room_code;
