LUA ?= lua
STYLUA ?= stylua
SELENE ?= selene
PYTHON ?= python3

.PHONY: run fmt fmt-check lint test bridge-check docs-check check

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
	find . -type f -name '*.lua' -print0 | xargs -0 -n1 luac -p

bridge-check:
	$(PYTHON) -m py_compile scripts/ringcon_bridge.py
	$(PYTHON) scripts/ringcon_bridge.py --help >/dev/null

docs-check:
	bash scripts/check-public-docs.sh

check: fmt-check lint test bridge-check docs-check
