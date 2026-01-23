RAILS_ENV ?= production

dev:
	RAILS_ENV=dev $(MAKE) all
	foreman start -f Procfile.development

prod:
	RAILS_ENV=production $(MAKE) all
	foreman start -f Procfile.production

all: bundle precompile

precompile:
	bin/rails tailwindcss:build
	bin/rails assets:precompile
	echo "Assets precompiled"

bundle:
	@echo "Installing gems with bundle for $(RAILS_ENV)..."
	RAILS_ENV=$(RAILS_ENV) bundle install || (echo "Bundle install failed" && exit 1)
	@echo "Bundle install successful"

migrate:
	@echo "Running migrations for $(RAILS_ENV)..."
	RAILS_ENV=$(RAILS_ENV) bundle exec rails db:migrate || (echo "Migration failed" && exit 1)
	@echo "Migrations successfully applied"

seed:
	RAILS_ENV=$(RAILS_ENV) bundle exec rails db:seed

deploy:
	$(MAKE) migrate seed
	foreman start -f Procfile.prod

.PHONY: test lint prcheck lintac scan
prcheck:
	$(MAKE) test && $(MAKE) lint && $(MAKE) scan

test:
	$(MAKE) lint
	bin/rails test $(or $(filter-out $@,$(MAKECMDGOALS)), test)

lint:
	bin/rubocop -f github

lintac:
	bin/rubocop -f github -A

scan:
	bin/brakeman --no-pager