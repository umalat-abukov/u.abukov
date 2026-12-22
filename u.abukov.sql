--
-- PostgreSQL database dump
--

\restrict wOWaBIUMfKPD5x1FAdteRvjXn16icv6bojwFKh0ct6KMMNcWv0IdDRIUOckgGXN

-- Dumped from database version 17.12 (Homebrew)
-- Dumped by pg_dump version 17.12 (Homebrew)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

DROP DATABASE IF EXISTS "u.abukov";
--
-- Name: u.abukov; Type: DATABASE; Schema: -; Owner: -
--

CREATE DATABASE "u.abukov" WITH TEMPLATE = template0 ENCODING = 'UTF8' LOCALE_PROVIDER = libc LOCALE = 'C';


\unrestrict wOWaBIUMfKPD5x1FAdteRvjXn16icv6bojwFKh0ct6KMMNcWv0IdDRIUOckgGXN
\connect "u.abukov"
\restrict wOWaBIUMfKPD5x1FAdteRvjXn16icv6bojwFKh0ct6KMMNcWv0IdDRIUOckgGXN

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: btree_gist; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA public;


--
-- Name: EXTENSION btree_gist; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION btree_gist IS 'support for indexing common datatypes in GiST';


--
-- Name: validate_booking_room(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.validate_booking_room() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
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


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: amenity; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.amenity (
    amenity_id bigint NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    description text NOT NULL,
    CONSTRAINT ck_amenity_code CHECK ((code ~ '^[a-z][a-z0-9_]{1,19}$'::text)),
    CONSTRAINT ck_amenity_description CHECK (((char_length(description) >= 5) AND (char_length(description) <= 120))),
    CONSTRAINT ck_amenity_name CHECK (((char_length(name) >= 2) AND (char_length(name) <= 40)))
);


--
-- Name: amenity_amenity_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.amenity ALTER COLUMN amenity_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.amenity_amenity_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: booking; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.booking (
    booking_id bigint NOT NULL,
    guest_id bigint NOT NULL,
    room_id bigint NOT NULL,
    stay daterange NOT NULL,
    guest_count smallint NOT NULL,
    status text NOT NULL,
    purpose text NOT NULL,
    created_at timestamp with time zone NOT NULL,
    cancelled_at timestamp with time zone,
    CONSTRAINT ck_booking_cancel_order CHECK (((cancelled_at IS NULL) OR (cancelled_at >= created_at))),
    CONSTRAINT ck_booking_cancelled CHECK (((status = 'cancelled'::text) = (cancelled_at IS NOT NULL))),
    CONSTRAINT ck_booking_created CHECK ((created_at < ((lower(stay))::timestamp without time zone AT TIME ZONE 'Europe/Moscow'::text))),
    CONSTRAINT ck_booking_guest_count CHECK (((guest_count >= 1) AND (guest_count <= 12))),
    CONSTRAINT ck_booking_purpose CHECK (((char_length(purpose) >= 3) AND (char_length(purpose) <= 200))),
    CONSTRAINT ck_booking_status CHECK ((status = ANY (ARRAY['confirmed'::text, 'checked_in'::text, 'completed'::text, 'cancelled'::text]))),
    CONSTRAINT ck_booking_stay CHECK (((NOT isempty(stay)) AND lower_inc(stay) AND (NOT upper_inc(stay)) AND (NOT lower_inf(stay)) AND (NOT upper_inf(stay)) AND isfinite(lower(stay)) AND isfinite(upper(stay))))
);


--
-- Name: booking_booking_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.booking ALTER COLUMN booking_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.booking_booking_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: guest; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.guest (
    guest_id bigint NOT NULL,
    full_name text NOT NULL,
    email text NOT NULL,
    phone text NOT NULL,
    registered_on date NOT NULL,
    guest_type text NOT NULL,
    company_name text,
    CONSTRAINT ck_guest_company CHECK (((company_name IS NULL) OR ((char_length(company_name) >= 2) AND (char_length(company_name) <= 80)))),
    CONSTRAINT ck_guest_email CHECK ((email ~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'::text)),
    CONSTRAINT ck_guest_full_name CHECK (((char_length(full_name) >= 3) AND (char_length(full_name) <= 80))),
    CONSTRAINT ck_guest_phone CHECK (((phone ~ '^[0-9+(). -]+$'::text) AND ((char_length(phone) >= 10) AND (char_length(phone) <= 20)))),
    CONSTRAINT ck_guest_registered CHECK (((registered_on >= '2020-01-01'::date) AND (registered_on <= '2026-12-31'::date))),
    CONSTRAINT ck_guest_type CHECK ((guest_type = ANY (ARRAY['individual'::text, 'corporate'::text, 'loyalty'::text])))
);


--
-- Name: guest_guest_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.guest ALTER COLUMN guest_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.guest_guest_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: room; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.room (
    room_id bigint NOT NULL,
    room_type_id bigint NOT NULL,
    room_code text NOT NULL,
    floor_no smallint NOT NULL,
    is_available boolean NOT NULL,
    view_name text,
    CONSTRAINT ck_room_code CHECK ((room_code ~ '^[1-9][0-9]{1,3}$'::text)),
    CONSTRAINT ck_room_floor CHECK (((floor_no >= 1) AND (floor_no <= 20))),
    CONSTRAINT ck_room_view CHECK (((view_name IS NULL) OR ((char_length(view_name) >= 2) AND (char_length(view_name) <= 40))))
);


--
-- Name: room_amenity; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.room_amenity (
    room_amenity_id bigint NOT NULL,
    room_id bigint NOT NULL,
    amenity_id bigint NOT NULL,
    quantity smallint NOT NULL,
    CONSTRAINT ck_room_amenity_quantity CHECK (((quantity >= 1) AND (quantity <= 20)))
);


--
-- Name: room_amenity_room_amenity_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.room_amenity ALTER COLUMN room_amenity_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.room_amenity_room_amenity_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: room_room_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.room ALTER COLUMN room_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.room_room_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: room_type; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.room_type (
    room_type_id bigint NOT NULL,
    type_code text NOT NULL,
    name text NOT NULL,
    description text NOT NULL,
    max_occupancy smallint NOT NULL,
    nightly_rate numeric(12,2) NOT NULL,
    breakfast_included boolean NOT NULL,
    CONSTRAINT ck_room_type_code CHECK ((type_code ~ '^[a-z][a-z0-9_]{1,19}$'::text)),
    CONSTRAINT ck_room_type_description CHECK (((char_length(description) >= 5) AND (char_length(description) <= 200))),
    CONSTRAINT ck_room_type_name CHECK (((char_length(name) >= 2) AND (char_length(name) <= 40))),
    CONSTRAINT ck_room_type_occupancy CHECK (((max_occupancy >= 1) AND (max_occupancy <= 12))),
    CONSTRAINT ck_room_type_rate CHECK (((nightly_rate >= (0)::numeric) AND (nightly_rate <= (100000)::numeric)))
);


--
-- Name: room_type_room_type_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.room_type ALTER COLUMN room_type_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.room_type_room_type_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Data for Name: amenity; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.amenity (amenity_id, code, name, description) FROM stdin;
1	wifi	Wi-Fi	Беспроводной доступ в интернет
2	breakfast	Доставка завтрака	Возможность доставки завтрака в номер, независимо от включения в тариф
3	minibar	Мини-бар	Холодильник с напитками и закусками
4	balcony	Балкон	Индивидуальный балкон или лоджия
5	workspace	Рабочее место	Стол и эргономичное кресло
6	bathtub	Ванна	Полноразмерная ванна в ванной комнате
7	view_city	Вид на город	Окна номера выходят на город
8	air_conditioning	Кондиционер	Индивидуальная система климат-контроля
9	accessible_bathroom	Доступная ванная	Оборудование для безбарьерного доступа
\.


--
-- Data for Name: booking; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.booking (booking_id, guest_id, room_id, stay, guest_count, status, purpose, created_at, cancelled_at) FROM stdin;
1	3	2	[2025-11-05,2025-11-08)	1	completed	Выходные в гостинице	2025-10-26 00:00:00+03	\N
2	4	3	[2025-11-19,2025-11-22)	2	cancelled	Перенос поездки	2025-11-09 00:00:00+03	2025-11-17 00:00:00+03
3	2	3	[2025-11-08,2025-11-10)	1	completed	Деловая поездка	2025-10-29 00:00:00+03	\N
4	1	3	[2025-11-04,2025-11-07)	2	completed	Отдых в городе	2025-10-25 00:00:00+03	\N
5	1	3	[2025-11-18,2025-11-21)	2	completed	Поездка на конференцию	2025-11-08 00:00:00+03	\N
6	2	4	[2025-11-12,2025-11-14)	1	completed	Командировка	2025-11-02 00:00:00+03	\N
7	8	5	[2025-11-13,2025-11-16)	2	completed	Семейный визит	2025-11-03 00:00:00+03	\N
8	5	5	[2025-12-02,2025-12-05)	1	confirmed	Тур выходного дня	2025-11-22 00:00:00+03	\N
9	4	6	[2025-12-10,2025-12-12)	2	confirmed	Отдых в городе	2025-11-30 00:00:00+03	\N
10	3	7	[2025-12-09,2025-12-12)	2	confirmed	Каникулы	2025-11-29 00:00:00+03	\N
11	9	8	[2025-11-25,2025-11-28)	3	completed	Отдых	2025-11-15 00:00:00+03	\N
12	7	8	[2025-11-06,2025-11-09)	2	completed	Отпуск	2025-10-27 00:00:00+03	\N
13	1	8	[2025-12-20,2025-12-23)	2	confirmed	Зимний отдых	2025-12-10 00:00:00+03	\N
14	11	9	[2025-11-21,2025-11-24)	3	completed	Визит к родственникам	2025-11-11 00:00:00+03	\N
15	10	10	[2025-11-07,2025-11-11)	4	completed	Семейная поездка	2025-10-28 00:00:00+03	\N
16	9	10	[2025-12-27,2025-12-31)	4	confirmed	Семейные каникулы	2025-12-17 00:00:00+03	\N
17	7	11	[2025-12-11,2025-12-13)	2	confirmed	Короткий отдых	2025-12-01 00:00:00+03	\N
18	13	12	[2025-12-03,2025-12-06)	1	confirmed	Деловая встреча	2025-11-23 00:00:00+03	\N
19	2	12	[2025-12-21,2025-12-24)	1	confirmed	Рабочая поездка	2025-12-11 00:00:00+03	\N
20	14	14	[2025-11-19,2025-11-21)	2	completed	Длительная поездка	2025-11-09 00:00:00+03	\N
21	6	15	[2025-11-20,2025-11-23)	2	completed	Отдых после работы	2025-11-10 00:00:00+03	\N
22	11	16	[2025-12-26,2025-12-29)	2	confirmed	Новогодние каникулы	2025-12-16 00:00:00+03	\N
23	6	16	[2025-11-05,2025-11-08)	2	completed	Юбилей	2025-10-26 00:00:00+03	\N
24	13	17	[2026-01-05,2026-01-08)	12	confirmed	Праздничная поездка группы	2025-12-26 00:00:00+03	\N
25	8	17	[2025-12-12,2025-12-15)	4	confirmed	Семейный праздник	2025-12-02 00:00:00+03	\N
26	12	18	[2025-11-14,2025-11-16)	1	completed	Доступное размещение	2025-11-04 00:00:00+03	\N
\.


--
-- Data for Name: guest; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.guest (guest_id, full_name, email, phone, registered_on, guest_type, company_name) FROM stdin;
1	Anna Sokolova	anna.sokolova@example.com	+79001000001	2024-02-01	loyalty	\N
2	Boris Lebedev	boris.lebedev@example.com	+79001000002	2024-03-15	corporate	Northline LLC
3	Vera Orlova	vera.orlova@example.com	+79001000003	2024-05-20	individual	\N
4	Gleb Morozov	gleb.morozov@example.com	+79001000004	2024-06-01	loyalty	Morozov Studio
5	Daria Kim	daria.kim@example.com	+79001000005	2024-07-11	individual	\N
6	Egor Pavlov	egor.pavlov@example.com	+79001000006	2024-08-02	corporate	Pavlov Audit
7	Zhanna Volkova	zhanna.volkova@example.com	+79001000007	2024-09-09	loyalty	\N
8	Ilya Semenov	ilya.semenov@example.com	+79001000008	2024-10-01	individual	Semenov Design
9	Kira Belova	kira.belova@example.com	+79001000009	2025-01-14	loyalty	\N
10	Leonid Fomin	leonid.fomin@example.com	+79001000010	2025-02-28	corporate	Fomin Logistics
11	Marina Yudina	marina.yudina@example.com	+79001000011	2025-04-03	individual	\N
12	Nikita Egorov	nikita.egorov@example.com	+79001000012	2025-05-19	individual	\N
13	Olga Chernova	olga.chernova@example.com	+79001000013	2025-08-22	loyalty	Chernova Partners
14	Pavel Sidorov	pavel.sidorov@example.com	+79001000014	2025-09-30	corporate	Sidorov Media
15	Rita Antonova	rita.antonova@example.com	9001000015	2025-11-05	individual	\N
16	Semen Kruglov	semen.kruglov@example.com	+7-900-100-00-16	2026-12-31	loyalty	\N
\.


--
-- Data for Name: room; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.room (room_id, room_type_id, room_code, floor_no, is_available, view_name) FROM stdin;
1	1	204	2	f	Внутренний двор
2	1	102	1	t	\N
3	1	101	1	t	Внутренний двор
4	2	201	2	t	\N
5	2	103	1	t	Сад
6	3	304	3	t	Парк
7	3	203	2	t	Сад
8	3	202	2	t	Город
9	4	302	3	t	\N
10	4	301	3	t	Город
11	5	401	4	t	Набережная
12	5	303	3	t	Набережная
13	6	403	4	f	\N
14	6	402	4	t	Город
15	7	502	5	t	Город
16	7	501	5	t	Панорама
17	8	601	6	t	Панорама
18	9	104	1	t	\N
\.


--
-- Data for Name: room_amenity; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.room_amenity (room_amenity_id, room_id, amenity_id, quantity) FROM stdin;
1	1	1	1
2	2	3	1
3	2	1	1
4	3	8	1
5	3	5	1
6	3	1	1
7	4	3	1
8	4	1	1
9	5	4	1
10	5	1	1
11	6	7	1
12	6	1	1
13	7	4	1
14	7	2	1
15	7	1	1
16	8	6	1
17	8	5	1
18	8	2	1
19	8	1	1
20	9	4	1
21	9	1	1
22	10	3	1
23	10	2	1
24	10	1	1
25	11	5	1
26	11	1	1
27	12	8	1
28	12	5	1
29	12	1	1
30	13	5	1
31	13	1	1
32	14	4	1
33	14	3	1
34	14	1	1
35	15	4	1
36	15	1	1
37	16	6	1
38	16	2	1
39	16	1	1
40	17	6	1
41	17	3	1
42	17	2	1
43	17	1	1
44	18	9	1
45	18	1	1
\.


--
-- Data for Name: room_type; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.room_type (room_type_id, type_code, name, description, max_occupancy, nightly_rate, breakfast_included) FROM stdin;
1	standard	Стандарт	Комфортный номер с одной двуспальной кроватью	2	6500.00	f
2	twin	Твин	Номер с двумя отдельными кроватями	2	7000.00	f
3	comfort	Комфорт	Просторный номер с зоной отдыха	3	8900.00	t
4	family	Семейный	Семейный номер с дополнительными спальными местами	4	12500.00	t
5	business	Бизнес	Номер для деловых поездок с рабочей зоной	2	11000.00	t
6	studio	Студия	Номер с кухонной зоной для длительного проживания	3	14500.00	f
7	suite	Люкс	Просторный номер повышенной комфортности	4	24000.00	t
8	presidential	Президентский	Групповые апартаменты с гостиной и панорамным видом	12	65000.00	t
9	accessible	Доступный	Номер с адаптированной безбарьерной средой	2	7800.00	t
\.


--
-- Name: amenity_amenity_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.amenity_amenity_id_seq', 9, true);


--
-- Name: booking_booking_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.booking_booking_id_seq', 26, true);


--
-- Name: guest_guest_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.guest_guest_id_seq', 16, true);


--
-- Name: room_amenity_room_amenity_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.room_amenity_room_amenity_id_seq', 45, true);


--
-- Name: room_room_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.room_room_id_seq', 18, true);


--
-- Name: room_type_room_type_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.room_type_room_type_id_seq', 9, true);


--
-- Name: booking ex_booking_no_overlap; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.booking
    ADD CONSTRAINT ex_booking_no_overlap EXCLUDE USING gist (room_id WITH =, stay WITH &&) WHERE ((status <> 'cancelled'::text));


--
-- Name: amenity pk_amenity; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.amenity
    ADD CONSTRAINT pk_amenity PRIMARY KEY (amenity_id);


--
-- Name: booking pk_booking; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.booking
    ADD CONSTRAINT pk_booking PRIMARY KEY (booking_id);


--
-- Name: guest pk_guest; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guest
    ADD CONSTRAINT pk_guest PRIMARY KEY (guest_id);


--
-- Name: room pk_room; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.room
    ADD CONSTRAINT pk_room PRIMARY KEY (room_id);


--
-- Name: room_amenity pk_room_amenity; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.room_amenity
    ADD CONSTRAINT pk_room_amenity PRIMARY KEY (room_amenity_id);


--
-- Name: room_type pk_room_type; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.room_type
    ADD CONSTRAINT pk_room_type PRIMARY KEY (room_type_id);


--
-- Name: amenity uq_amenity_code; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.amenity
    ADD CONSTRAINT uq_amenity_code UNIQUE (code);


--
-- Name: guest uq_guest_email; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guest
    ADD CONSTRAINT uq_guest_email UNIQUE (email);


--
-- Name: room_amenity uq_room_amenity_pair; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.room_amenity
    ADD CONSTRAINT uq_room_amenity_pair UNIQUE (room_id, amenity_id);


--
-- Name: room uq_room_code; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.room
    ADD CONSTRAINT uq_room_code UNIQUE (room_code);


--
-- Name: room_type uq_room_type_code; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.room_type
    ADD CONSTRAINT uq_room_type_code UNIQUE (type_code);


--
-- Name: ix_booking_completed_stay; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_booking_completed_stay ON public.booking USING gist (stay) WHERE (status = 'completed'::text);


--
-- Name: ix_booking_guest_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_booking_guest_id ON public.booking USING btree (guest_id);


--
-- Name: ix_booking_room_checkin; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_booking_room_checkin ON public.booking USING btree (room_id, lower(stay), booking_id) WHERE (status = ANY (ARRAY['confirmed'::text, 'checked_in'::text]));


--
-- Name: ix_booking_room_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_booking_room_id ON public.booking USING btree (room_id);


--
-- Name: ix_guest_type_registered; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_guest_type_registered ON public.guest USING btree (guest_type, registered_on DESC, guest_id);


--
-- Name: ix_room_amenity_amenity_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_room_amenity_amenity_id ON public.room_amenity USING btree (amenity_id);


--
-- Name: ix_room_available_floor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_room_available_floor ON public.room USING btree (floor_no, room_code) WHERE is_available;


--
-- Name: ix_room_room_type_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_room_room_type_id ON public.room USING btree (room_type_id);


--
-- Name: booking tr_booking_validate_room; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tr_booking_validate_room BEFORE INSERT OR UPDATE OF room_id, guest_count, status ON public.booking FOR EACH ROW EXECUTE FUNCTION public.validate_booking_room();


--
-- Name: booking fk_booking_guest; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.booking
    ADD CONSTRAINT fk_booking_guest FOREIGN KEY (guest_id) REFERENCES public.guest(guest_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: booking fk_booking_room; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.booking
    ADD CONSTRAINT fk_booking_room FOREIGN KEY (room_id) REFERENCES public.room(room_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: room_amenity fk_room_amenity_amenity; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.room_amenity
    ADD CONSTRAINT fk_room_amenity_amenity FOREIGN KEY (amenity_id) REFERENCES public.amenity(amenity_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: room_amenity fk_room_amenity_room; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.room_amenity
    ADD CONSTRAINT fk_room_amenity_room FOREIGN KEY (room_id) REFERENCES public.room(room_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: room fk_room_room_type; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.room
    ADD CONSTRAINT fk_room_room_type FOREIGN KEY (room_type_id) REFERENCES public.room_type(room_type_id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- PostgreSQL database dump complete
--

\unrestrict wOWaBIUMfKPD5x1FAdteRvjXn16icv6bojwFKh0ct6KMMNcWv0IdDRIUOckgGXN

