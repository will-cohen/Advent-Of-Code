.DEFAULT_GOAL := help

ROOT_DIR := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
COMPOSE := docker compose -f "$(ROOT_DIR)docker-compose.yml"
YEAR ?= 2026
DAY ?= 01
PART ?= 1
DATA ?= data-set
STATEMENT_TIMEOUT ?= 15s

# Each year has its own database so day schemas (e.g. day_01) do not collide.
DB := aoc$(YEAR)
DAY_DIR := $(YEAR)/day-$(DAY)
PSQL_PGOPTIONS := -c statement_timeout=$(STATEMENT_TIMEOUT)
PSQL := $(COMPOSE) exec -T -e PGOPTIONS="$(PSQL_PGOPTIONS)" postgres psql -X -v ON_ERROR_STOP=1 -v data="$(DATA)" -U aoc -d $(DB)

.PHONY: help up down logs psql db init run part1 part2 check-year check-day FORCE

help:
	@printf '%s\n' \
		'make up                  Start PostgreSQL and wait for readiness' \
		'make down                Stop PostgreSQL (preserve data)' \
		'make logs                Show PostgreSQL logs' \
		'make psql DAY=01         Initialize a day and open a SQL shell in its schema' \
		'make init DAY=01         Run <YEAR>/day-01/init.sql' \
		'make run DAY=01 PART=1   Initialize and run <YEAR>/day-01/part1.sql' \
		'make part1 DAY=01        Initialize and run part 1' \
		'make part2 DAY=01        Initialize and run part 2' \
		'make day-01 PART=1       Shortcut for running a day' \
		'' \
		'YEAR selects the puzzle year directory (default $(YEAR)):' \
		'make run YEAR=2025 DAY=01 PART=1   Use 2025/day-01' \
		'' \
		'DATA selects the input file (default data-set):' \
		'make part1 DAY=01 DATA=example   Use <YEAR>/day-01/example.dat' \
		'' \
		'STATEMENT_TIMEOUT limits each SQL statement (default 15s):' \
		'make run DAY=01 STATEMENT_TIMEOUT=5min'

up:
	$(COMPOSE) up -d --wait postgres

down:
	$(COMPOSE) down

logs:
	$(COMPOSE) logs postgres

psql: init
	$(COMPOSE) exec -e PGOPTIONS="$(PSQL_PGOPTIONS) -c search_path=day_$(DAY),public" postgres \
		psql -X -U aoc -d $(DB) -v PROMPT1='$(YEAR)/day_$(DAY)=# '

check-year:
	@case "$(YEAR)" in \
		[0-9][0-9][0-9][0-9]) ;; \
		*) echo 'YEAR must be four digits, e.g. 2025' >&2; exit 1 ;; \
	esac
	@test -d "$(ROOT_DIR)$(YEAR)" || \
		{ echo "Missing $(YEAR)/ directory" >&2; exit 1; }

check-day:
	@case "$(DAY)" in \
		0[1-9]|1[0-9]|2[0-5]) ;; \
		*) echo 'DAY must be two digits from 01 to 25' >&2; exit 1 ;; \
	esac

# Create the year's database on first use; \gexec runs the generated
# CREATE DATABASE statement only when the SELECT returns a row.
db: check-year
	$(MAKE) -C "$(ROOT_DIR)" up
	@printf '%s\n' "SELECT 'CREATE DATABASE $(DB)' WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = '$(DB)') \gexec" | \
		$(COMPOSE) exec -T -e PGOPTIONS="$(PSQL_PGOPTIONS)" postgres psql -X -q -v ON_ERROR_STOP=1 -U aoc -d postgres

init: check-year check-day
	@test -f "$(ROOT_DIR)$(DAY_DIR)/init.sql" || \
		{ echo "Missing $(DAY_DIR)/init.sql" >&2; exit 1; }
	@test -f "$(ROOT_DIR)$(DAY_DIR)/$(DATA).dat" || \
		{ echo "Missing $(DAY_DIR)/$(DATA).dat" >&2; exit 1; }
	$(MAKE) -C "$(ROOT_DIR)" db
	$(PSQL) -f "/aoc/$(DAY_DIR)/init.sql"

run: check-year check-day
	@case "$(PART)" in \
		1|2) ;; \
		*) echo 'PART must be 1 or 2' >&2; exit 1 ;; \
	esac
	@test -f "$(ROOT_DIR)$(DAY_DIR)/part$(PART).sql" || \
		{ echo "Missing $(DAY_DIR)/part$(PART).sql" >&2; exit 1; }
	$(MAKE) -C "$(ROOT_DIR)" init DAY="$(DAY)"
	$(PSQL) -f "/aoc/$(DAY_DIR)/part$(PART).sql"

part1:
	$(MAKE) -C "$(ROOT_DIR)" run PART=1

part2:
	$(MAKE) -C "$(ROOT_DIR)" run PART=2

FORCE:

day-%: FORCE
	$(MAKE) -C "$(ROOT_DIR)" run DAY="$*"
