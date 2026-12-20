# SPDX-License-Identifier: GPL-3.0-only
CC := /usr/bin/clang
FLAGS := -std=c11 -Wall -Wextra -Werror -O2
BIN := build/DisplayLid

.PHONY: all test status install uninstall clean
all: $(BIN)

build:
	mkdir -p build

$(BIN): src/main.m src/policy.h | build
	$(CC) $(FLAGS) -fobjc-arc -framework Foundation -framework IOKit $< -o $@

build/test-policy: tests/policy.c src/policy.h | build
	$(CC) $(FLAGS) -Isrc $< -o $@

test: $(BIN) build/test-policy
	./build/test-policy
	/bin/sh -n scripts/service.sh
	/bin/sh scripts/service.sh check

status: $(BIN)
	./$(BIN) --status

install: test
	/bin/sh scripts/service.sh install

uninstall:
	/bin/sh scripts/service.sh uninstall

clean:
	rm -f build/DisplayLid build/test-policy build/DisplayLid-arm64
	rm -f build/packages/DisplayLid-$(VERSION)-arm64.pkg build/packages/DisplayLid-Uninstaller-$(VERSION)-arm64.pkg build/packages/SHA256SUMS.txt

VERSION := 1.0.0
.PHONY: package
build/DisplayLid-arm64: src/main.m src/policy.h | build
	$(CC) $(FLAGS) -arch arm64 -mmacosx-version-min=13.0 -fobjc-arc -framework Foundation -framework IOKit $< -o $@
	/usr/bin/codesign --force --sign - --identifier local.displaylid.agent $@

package: test build/DisplayLid-arm64
	/bin/sh -n packaging/postinstall
	/bin/sh packaging/build.sh $(VERSION)
