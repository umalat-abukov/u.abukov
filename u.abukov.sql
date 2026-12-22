-- Бронирование номеров гостиницы. PostgreSQL 17, UTF-8.
-- Самостоятельный SQL-дамп: создание базы, схема и учебные данные.
-- Собран из db/schema.sql и db/seed.sql командой make dump.
-- Запуск: psql -X -v ON_ERROR_STOP=1 -d postgres -f u.abukov.sql

\set ON_ERROR_STOP on
\encoding UTF8
DROP DATABASE IF EXISTS "u.abukov";
CREATE DATABASE "u.abukov" ENCODING 'UTF8' TEMPLATE template0;
\connect "u.abukov"

SET search_path = public;
SET standard_conforming_strings = on;
SET TIME ZONE 'Europe/Moscow';

BEGIN;

-- Структура базы
-- Схема базы данных гостиницы, PostgreSQL 17.
create extension if not exists btree_gist;

create table guest (
    guest_id       bigint generated always as identity,
    full_name      text not null,
    email          text not null,
    phone          text not null,
    registered_on  date not null,
    guest_type     text not null,
    company_name   text,
    constraint pk_guest primary key (guest_id),
    constraint uq_guest_email unique (email),
    constraint ck_guest_full_name check (char_length(full_name) between 3 and 80),
    constraint ck_guest_email check (email ~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'),
    constraint ck_guest_phone check (phone ~ '^[0-9+(). -]+$' and char_length(phone) between 10 and 20),
    constraint ck_guest_type check (guest_type in ('individual', 'corporate', 'loyalty')),
    constraint ck_guest_company check (company_name is null or char_length(company_name) between 2 and 80),
    constraint ck_guest_registered check (registered_on between date '2020-01-01' and date '2026-12-31')
);

create table room_type (
    room_type_id    bigint generated always as identity,
    type_code       text not null,
    name            text not null,
    description     text not null,
    max_occupancy   smallint not null,
    nightly_rate    numeric(12, 2) not null,
    breakfast_included boolean not null,
    constraint pk_room_type primary key (room_type_id),
    constraint uq_room_type_code unique (type_code),
    constraint ck_room_type_code check (type_code ~ '^[a-z][a-z0-9_]{1,19}$'),
    constraint ck_room_type_name check (char_length(name) between 2 and 40),
    constraint ck_room_type_description check (char_length(description) between 5 and 200),
    constraint ck_room_type_occupancy check (max_occupancy between 1 and 12),
    constraint ck_room_type_rate check (nightly_rate between 0 and 100000)
);

create table room (
    room_id       bigint generated always as identity,
    room_type_id  bigint not null,
    room_code     text not null,
    floor_no      smallint not null,
    is_available  boolean not null,
    view_name     text,
    constraint pk_room primary key (room_id),
    constraint uq_room_code unique (room_code),
    constraint ck_room_code check (room_code ~ '^[1-9][0-9]{1,3}$'),
    constraint ck_room_floor check (floor_no between 1 and 20),
    constraint ck_room_view check (view_name is null or char_length(view_name) between 2 and 40),
    constraint fk_room_room_type foreign key (room_type_id) references room_type (room_type_id)
        on delete restrict on update cascade
);

create table booking (
    booking_id   bigint generated always as identity,
    guest_id     bigint not null,
    room_id      bigint not null,
    stay         daterange not null,
    guest_count  smallint not null,
    status       text not null,
    purpose      text not null,
    created_at   timestamptz not null,
    cancelled_at timestamptz,
    constraint pk_booking primary key (booking_id),
    constraint ck_booking_stay check (not isempty(stay) and lower_inc(stay) and not upper_inc(stay)
        and not lower_inf(stay) and not upper_inf(stay)
        and isfinite(lower(stay)) and isfinite(upper(stay))),
    constraint ck_booking_guest_count check (guest_count between 1 and 12),
    constraint ck_booking_status check (status in ('confirmed', 'checked_in', 'completed', 'cancelled')),
    constraint ck_booking_purpose check (char_length(purpose) between 3 and 200),
    constraint ck_booking_created check (created_at < lower(stay)::timestamp at time zone 'Europe/Moscow'),
    constraint ck_booking_cancelled check ((status = 'cancelled') = (cancelled_at is not null)),
    constraint ck_booking_cancel_order check (cancelled_at is null or cancelled_at >= created_at),
    constraint fk_booking_guest foreign key (guest_id) references guest (guest_id)
        on delete restrict on update cascade,
    constraint fk_booking_room foreign key (room_id) references room (room_id)
        on delete restrict on update cascade,
    constraint ex_booking_no_overlap exclude using gist (room_id with =, stay with &&)
        where (status <> 'cancelled')
);

create table amenity (
    amenity_id  bigint generated always as identity,
    code        text not null,
    name        text not null,
    description text not null,
    constraint pk_amenity primary key (amenity_id),
    constraint uq_amenity_code unique (code),
    constraint ck_amenity_code check (code ~ '^[a-z][a-z0-9_]{1,19}$'),
    constraint ck_amenity_name check (char_length(name) between 2 and 40),
    constraint ck_amenity_description check (char_length(description) between 5 and 120)
);

create table room_amenity (
    room_amenity_id bigint generated always as identity,
    room_id         bigint not null,
    amenity_id      bigint not null,
    quantity        smallint not null,
    constraint pk_room_amenity primary key (room_amenity_id),
    constraint uq_room_amenity_pair unique (room_id, amenity_id),
    constraint ck_room_amenity_quantity check (quantity between 1 and 20),
    constraint fk_room_amenity_room foreign key (room_id) references room (room_id)
        on delete cascade on update cascade,
    constraint fk_room_amenity_amenity foreign key (amenity_id) references amenity (amenity_id)
        on delete restrict on update cascade
);

-- uq_room_amenity_pair покрывает FK room_id своим ведущим столбцом.
create index ix_room_room_type_id on room (room_type_id);
create index ix_booking_guest_id on booking (guest_id);
create index ix_booking_room_id on booking (room_id);
create index ix_booking_completed_stay on booking using gist (stay) where status = 'completed';
create index ix_booking_room_checkin
    on booking (room_id, lower(stay), booking_id)
    where status in ('confirmed', 'checked_in');
create index ix_room_amenity_amenity_id on room_amenity (amenity_id);
create index ix_room_available_floor on room (floor_no, room_code) where is_available;
create index ix_guest_type_registered on guest (guest_type, registered_on desc, guest_id);

-- Ограничения вместимости номера и статуса доступности зависят от двух таблиц;
-- CHECK не может безопасно обращаться к другой таблице, поэтому проверяем их триггером.
create function validate_booking_room() returns trigger
language plpgsql
as $$
declare
    room_is_available boolean;
    room_capacity smallint;
begin
    select r.is_available, rt.max_occupancy
      into room_is_available, room_capacity
      from room as r
      join room_type as rt using (room_type_id)
     where r.room_id = new.room_id;

    if not found then
        raise exception 'Room % does not exist', new.room_id using errcode = '23503';
    end if;
    if new.status <> 'cancelled' and not room_is_available then
        raise exception 'Room % is not available for new bookings', new.room_id using errcode = '23514';
    end if;
    if new.guest_count > room_capacity then
        raise exception 'Guest count % exceeds room capacity %', new.guest_count, room_capacity using errcode = '23514';
    end if;
    return new;
end;
$$;

create trigger tr_booking_validate_room
before insert or update of room_id, guest_count, status on booking
for each row execute function validate_booking_room();

-- Учебные данные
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

COMMIT;
