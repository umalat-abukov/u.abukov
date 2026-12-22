# Бронирование номеров гостиницы

Курсовая работа по базам данных. Абуков Умалат Уллубиевич, группа 204.
PostgreSQL 17, UTF-8. База: `u.abukov`.

## Запуск

Нужны PostgreSQL 17, `psql` и `make`. Из папки проекта:

```sh
export PGHOST=localhost
export PGPORT=5432
export PGUSER=postgres  # укажите свою роль PostgreSQL
make db
```

Если PostgreSQL запускается через Docker:

```sh
docker compose up -d
export PGHOST=localhost PGPORT=5433 PGUSER=postgres
make db
```

Команды выполняются после готовности сервера к подключениям.

- `make db` — восстановить базу из дампа.
- `make dump` — собрать компактный SQL-дамп из `db/schema.sql` и `db/seed.sql`.
- `make check` — восстановить базу и выполнить 10 запросов.

`make db` и `make check` пересоздают учебную базу. Перед запуском закройте подключения к ней.
`make dump` обновляет только файл: подключение к серверу не требуется.

Импорт без Makefile:

```sh
psql -X -v ON_ERROR_STOP=1 -d postgres -f u.abukov.sql
```

Просмотр таблиц и запуск отдельного запроса:

```sh
psql -d u.abukov -c '\dt'
psql -d u.abukov -f queries/01_available_rooms.sql
```

## Файлы

- `db/schema.sql`, `db/seed.sql` — структура и данные.
- `queries/` — 4 простых, 3 средних и 3 сложных запроса.
- `docs/er.mmd` — ER-диаграмма.
- `docs/u.abukov.pdf` — отчёт.
- `u.abukov.sql` — итоговый дамп.
- `docker-compose.yml` — PostgreSQL 17, порт 5433, постоянный том.
