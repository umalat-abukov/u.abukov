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
