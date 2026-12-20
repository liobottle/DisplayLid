# SPDX-License-Identifier: GPL-3.0-only
CC := /usr/bin/clang
FLAGS := -std=c11 -Wall -Wextra -Werror -O2
BIN := build/DisplayLid

.PHONY: all test status install uninstall clean
all: $(BIN)

build:
	mkdir -p build

$(BIN): src/main.m src/policy.h src/display.inc src/display.h | build
	$(CC) $(FLAGS) -fobjc-arc -framework Foundation -framework IOKit $< -o $@

build/test-policy: tests/policy.c src/policy.h | build
	$(CC) $(FLAGS) -Isrc $< -o $@

build/test-display: tests/display.c src/display.h src/policy.h | build
	$(CC) $(FLAGS) -Isrc $< -o $@

test: $(BIN) build/test-policy build/test-display
	./build/test-display
	./build/test-policy
	/bin/sh -n scripts/service.sh
	/bin/sh scripts/service.sh check

status: $(BIN)
	./$(BIN) --status

install: test
	/bin/sh scripts/service.sh install

uninstall:
	/bin/sh scripts/service.sh uninstall

VERSION := 1.2.1
DMGBUILD ?= dmgbuild
.PHONY: app dmg test-help
build/DisplayLid-arm64: src/main.m src/policy.h src/display.inc src/display.h | build
	$(CC) $(FLAGS) -arch arm64 -mmacosx-version-min=13.0 -fobjc-arc -framework Foundation -framework IOKit $< -o $@
	/usr/bin/codesign --force --sign - --identifier local.displaylid.agent $@

app: test build/DisplayLid-arm64
	/bin/bash packaging/app.sh $(VERSION)

test-help: app
	CLANG_MODULE_CACHE_PATH="$(CURDIR)/build/modules" swiftc -swift-version 5 -D HELP_PANEL_TEST app/main.swift tests/HelpPanel.swift build/Embedded.swift -o build/test-help
	./build/test-help

dmg: app
	/bin/bash packaging/dmg.sh $(VERSION) "$(DMGBUILD)"

clean:
	rm -f build/test-help build/DisplayLid build/test-policy build/test-display build/DisplayLid-arm64
	rm -rf build/DisplayLid.app build/DisplayLid.iconset build/dist
