# dev/Makefile

SHELL := /bin/bash
COMPOSE := docker compose -f docker-compose.yml
POSTGRES_CONT := tweety-postgres
APP_CONT := tweety-x-backend
DB_USER := postgres
DB_NAME := tweety
DB_HOST_PORT := 5433
API_PORT := 11000
SCHEMA := ../tweety/db/schema.sql
HEALTH_URL := http://localhost:$(API_PORT)/healthz

.PHONY: help
help:
	@echo "Available targets:"
	@echo "  make up        - Build and start Postgres + Go app (hot reload)"
	@echo "  make up-logs   - Start and follow logs in foreground"
	@echo "  make down      - Stop and remove containers (keep volumes)"
	@echo "  make logs      - Follow all service logs"
	@echo "  make migrate   - Apply schema.sql to database"
	@echo "  make reset     - Recreate stack & volumes, then migrate"
	@echo ""
	@echo "ENV: TWITTER_OPENAI_KEY must be available to docker compose (env-file or shell)."

.PHONY: up
up:
	$(COMPOSE) up -d --build

.PHONY: up-logs
up-logs:
	$(COMPOSE) up --build

.PHONY: down
down:
	$(COMPOSE) down

.PHONY: logs
logs:
	$(COMPOSE) logs -f

.PHONY: psql
psql:
	@echo "Connecting to Postgres inside container…"
	docker exec -it $(POSTGRES_CONT) psql -U $(DB_USER) -d $(DB_NAME)

.PHONY: migrate
migrate:
	@echo "Applying schema: $(SCHEMA)"
	@test -f $(SCHEMA) || (echo "Schema file not found: $(SCHEMA)"; exit 1)
	docker exec -i $(POSTGRES_CONT) psql -U $(DB_USER) -d $(DB_NAME) < $(SCHEMA)

.PHONY: reset
reset:
	@echo "Recreating stack and volumes…"
	$(COMPOSE) down -v
	$(COMPOSE) up -d --build
	@echo "Waiting for Postgres to become healthy…"
	@$(COMPOSE) ps | grep postgres >/dev/null || (echo "Compose up failed?"; exit 1)
	@sleep 3
	$(MAKE) migrate