PROMETHEUS_IMAGE ?= prom/prometheus:v3.16.0

JSONNET_FILES := $(wildcard *.libsonnet alerts/*.libsonnet lib/*.jsonnet)

# Use a local binary with: make test PROMTOOL=promtool
PROMTOOL ?= docker run --rm -v "$(CURDIR):/work:ro" -w /work --entrypoint promtool $(PROMETHEUS_IMAGE)

.PHONY: all fmt lint build test clean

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

test: lint build
	$(PROMTOOL) check rules build/*-rules.yaml

clean:
	rm -rf build
