SHELL := /bin/bash
APP := build/RightCtrlHints.app
BIN := $(APP)/Contents/MacOS/RightCtrlHints
CLI := /Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli
SOURCES := $(wildcard Sources/*.swift)
FLAGS := -swift-version 5 -target $(shell uname -m)-apple-macos14.0 -module-cache-path build/module-cache
.PHONY: all app rule copy-rule test test-ui
all: app rule
app: $(BIN)

$(BIN): $(SOURCES) Makefile Info.plist LICENSE
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources" build/module-cache
	xcrun swiftc $(FLAGS) -O $(SOURCES) -o "$@"
	cp Info.plist "$(APP)/Contents/"
	cp LICENSE "$(APP)/Contents/Resources/"
	codesign --force --sign - "$(APP)"
	codesign --verify --strict "$(APP)"

rule: $(BIN)
	"$(BIN)" --rule > build/rule.json
	"$(BIN)" --asset > build/RightCtrlHints.json

copy-rule: rule
	pbcopy < build/rule.json

build/tests: $(SOURCES) Tests/Tests.swift Makefile
	mkdir -p build/module-cache
	xcrun swiftc $(FLAGS) -D TESTING $(SOURCES) Tests/Tests.swift -o "$@"

test: rule build/tests
	build/tests --logic
	plutil -lint Info.plist
	@if [[ -x "$(CLI)" ]]; then "$(CLI)" --lint-complex-modifications "$$PWD/build/RightCtrlHints.json"; fi

test-ui: build/tests
	build/tests --test
