export PGHOST ?= localhost
export PGPORT ?= 5432
PSQL = psql -X -v ON_ERROR_STOP=1
DB = u.abukov

.PHONY: db dump check

db:
	$(PSQL) -d postgres -f $(DB).sql

dump:
	$(PSQL) -d postgres -c 'DROP DATABASE IF EXISTS "$(DB)"'
	$(PSQL) -d postgres -c "CREATE DATABASE \"$(DB)\" ENCODING 'UTF8' TEMPLATE template0"
	$(PSQL) -d $(DB) -f db/schema.sql -f db/seed.sql
	pg_dump --no-owner --no-privileges --clean --if-exists --create -d $(DB) > $(DB).sql

check: db
	@for file in queries/*.sql; do \
		echo "$$file"; \
		$(PSQL) -P pager=off -d $(DB) -f "$$file" || exit 1; \
	done
