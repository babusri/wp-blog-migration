SHELL := /bin/bash

.PHONY: up down logs reset bootstrap export-do restore-local deploy-hetzner-sync wp

up:
	docker compose up -d

down:
	docker compose down

logs:
	docker compose logs -f --tail=100

reset:
	rm -rf state

bootstrap:
	./scripts/bootstrap-local.sh

export-do:
	./scripts/export-from-do.sh

restore-local:
	./scripts/restore-local.sh

deploy-hetzner-sync:
	./scripts/deploy-hetzner-sync.sh $(TARGET)

wp:
	docker compose run --rm --profile tools wpcli $(filter-out $@,$(MAKECMDGOALS))

%:
	@:
