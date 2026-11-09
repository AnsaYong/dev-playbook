# Single entry point for every routine task (playbook stage 03).
SHELL := /bin/bash
DC := docker compose -f compose.yml
DCDEV := docker compose -f compose.yml -f compose.dev.yml

.PHONY: help dev up down logs monitoring test lint migrate shell backup restore-test deploy rollback audit

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

dev: ## Local dev stack with hot reload
	$(DCDEV) up --build

up: ## Production-like stack
	$(DC) up -d --build

down: ## Stop everything
	$(DC) --profile monitoring down

logs: ## Tail logs
	$(DC) logs -f --tail=100

monitoring: ## Start Prometheus, Grafana, exporters
	$(DC) --profile monitoring up -d

test: ## Backend tests with coverage (uses the dev db container)
	$(DCDEV) run --rm backend pytest --cov --cov-report=term-missing

lint: ## Linters
	$(DCDEV) run --rm --no-deps backend ruff check .
	$(DCDEV) run --rm --no-deps backend ruff format --check .

audit: ## Dependency vulnerability scan
	$(DCDEV) run --rm --no-deps backend pip-audit -r requirements.txt

migrate: ## Apply migrations
	$(DC) run --rm backend python manage.py migrate

shell: ## Django shell
	$(DC) run --rm backend python manage.py shell

backup: ## Dump databases and media to ./backups
	scripts/backup.sh

restore-test: ## Restore latest dump into a throwaway container and verify
	scripts/restore-test.sh

deploy: ## Deploy a tag: make deploy TAG=v1.2.3
	@test -n "$(TAG)" || (echo "TAG is required, e.g. make deploy TAG=v1.2.3" && exit 1)
	scripts/deploy.sh $(TAG)

rollback: ## Redeploy the previous tag
	scripts/deploy.sh --rollback
