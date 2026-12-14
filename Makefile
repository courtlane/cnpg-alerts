PROMETHEUS_IMAGE ?= prom/prometheus:v3.16.0

JSONNET_FILES := $(wildcard *.libsonnet alerts/*.libsonnet lib/*.jsonnet)

# Use a local binary with: make test PROMTOOL=promtool
PROMTOOL ?= docker run --rm -v "$(CURDIR):/work:ro" -w /work --entrypoint promtool $(PROMETHEUS_IMAGE)

.PHONY: all fmt lint build check-build test clean

all: test

fmt:
	jsonnetfmt -i $(JSONNET_FILES)

lint:
	jsonnetfmt --test $(JSONNET_FILES)
	jsonnet-lint mixin.libsonnet $(wildcard lib/*.jsonnet)

# Starts from clean so files of an older build are not left behind.
build: clean
	mkdir -p build
	jsonnet -S -m build lib/rules.jsonnet

# Fails if build/ differs from the commit: changed, deleted or untracked files.
check-build: build
	@if [ -n "$$(git status --porcelain build/)" ]; then \
		git status --short build/; \
		git --no-pager diff build/; \
		echo 'build/ is out of date: run `make build` and commit build/'; \
		exit 1; \
	fi

test: lint build
	$(PROMTOOL) check rules build/*-rules.yaml

clean:
	rm -rf build
