export PGHOST ?= localhost
export PGPORT ?= 5432
PSQL = psql -X -v ON_ERROR_STOP=1
DB = u.abukov

.PHONY: db dump check

db:
	$(PSQL) -d postgres -f $(DB).sql

dump:
	@printf '%s\n' '-- Бронирование номеров гостиницы. PostgreSQL 17, UTF-8.' \
		'-- Самостоятельный SQL-дамп: создание базы, схема и учебные данные.' \
		'-- Собран из db/schema.sql и db/seed.sql командой make dump.' \
		'-- Запуск: psql -X -v ON_ERROR_STOP=1 -d postgres -f $(DB).sql' \
		'' '\set ON_ERROR_STOP on' '\encoding UTF8' \
		'DROP DATABASE IF EXISTS "$(DB)";' \
		'CREATE DATABASE "$(DB)" ENCODING '\''UTF8'\'' TEMPLATE template0;' \
		'\connect "$(DB)"' '' 'SET search_path = public;' \
		'SET standard_conforming_strings = on;' "SET TIME ZONE 'Europe/Moscow';" \
		'' 'BEGIN;' '' '-- Структура базы' > $(DB).sql
	@cat db/schema.sql >> $(DB).sql
	@printf '\n-- Учебные данные\n' >> $(DB).sql
	@cat db/seed.sql >> $(DB).sql
	@printf '\nCOMMIT;\n' >> $(DB).sql

check: db
	@for file in queries/*.sql; do \
		echo "$$file"; \
		$(PSQL) -P pager=off -d $(DB) -f "$$file" || exit 1; \
	done
