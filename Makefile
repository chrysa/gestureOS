# makefile-tier: lib
.DEFAULT_GOAL := help

PYTHON := python3
PKG    := gestureos
UV     ?= uv
RUN    ?= $(UV) run --locked --no-sync

.PHONY: help install dev test test-cov docker-test lint format typecheck imports bench clean run build pre-commit lock-check

help:  ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

install:  ## Install runtime dependencies
	$(UV) sync --locked

dev:  ## Install all dev dependencies + pre-commit
	$(UV) sync --locked --extra dev
	$(UV) tool run pre-commit install

test:  ## Run tests
	$(RUN) pytest tests/ -v

test-cov:  ## Run tests with coverage report
	$(RUN) pytest tests/ -v --cov --cov-report=term-missing --cov-report=xml

docker-test:  ## Run tests inside Docker (canonical, mirrors CI deps)
	docker build --target test -f Dockerfile.test -t gestureos-test .
	docker run --rm gestureos-test

lint:  ## Run linter (ruff check)
	$(RUN) ruff check core $(PKG) benchmarks tests

format:  ## Format code (ruff format)
	$(RUN) ruff format core $(PKG) benchmarks tests

typecheck:  ## Run mypy type checking
	$(RUN) mypy core $(PKG) tests benchmarks

imports:  ## Verify core/ extraction invariant (import-linter)
	$(RUN) lint-imports

bench:  ## Run latency harness (p50/p95/p99, per-stage budget)
	$(RUN) python -m benchmarks.latency

build:  ## Build wheel distribution package
	$(UV) build

pre-commit:  ## Run all pre-commit hooks
	$(UV) tool run pre-commit run --all-files

clean:  ## Remove build artefacts
	find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name "*.egg-info" -exec rm -rf {} + 2>/dev/null || true
	rm -rf .coverage coverage.xml .pytest_cache dist build

run:  ## Start gestureOS
	$(RUN) python -m gestureos

.PHONY: ci
lock-check:  ## Check uv.lock is up to date with pyproject.toml
	$(UV) lock --check

ci: lock-check lint typecheck test  ## CI: run all checks (lint + typecheck + test)
