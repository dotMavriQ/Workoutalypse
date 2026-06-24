LUA ?= lua
STYLUA ?= stylua
SELENE ?= selene

.PHONY: run fmt fmt-check lint test docs-check check

run:
	love .

fmt:
	$(STYLUA) .

fmt-check:
	$(STYLUA) --check .

lint:
	$(SELENE) .

test:
	$(LUA) tests/run.lua

docs-check:
	bash scripts/check-public-docs.sh

check: fmt-check lint test docs-check
