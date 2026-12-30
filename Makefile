SHELL := /bin/bash
APP := build/RightCtrlHints.app
BIN := $(APP)/Contents/MacOS/RightCtrlHints
CLI := /Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli
SOURCES := $(wildcard Sources/*.swift)
ARCH := $(shell uname -m)
FLAGS := -swift-version 5 -target $(ARCH)-apple-macos14.0 -module-cache-path build/module-cache
.PHONY: all app rule copy-rule copy-standalone test test-ui
all: app rule
app: $(BIN)

$(BIN): $(SOURCES) Makefile Info.plist LICENSE
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources" build/module-cache
	xcrun swiftc $(FLAGS) -O $(SOURCES) -o "$@"
	cp Info.plist "$(APP)/Contents/"
	cp LICENSE "$(APP)/Contents/Resources/"
	codesign --force --sign - "$(APP)"
	codesign --verify --strict "$(APP)"

# Capture each export before opening its destination so a failed or empty
# export cannot truncate a previously generated rule.
rule: $(BIN)
	@json=$$("$(BIN)" --rule) && test -n "$$json" && printf '%s\n' "$$json" > build/rule.json
	@json=$$("$(BIN)" --asset) && test -n "$$json" && printf '%s\n' "$$json" > build/RightCtrlHints.json
	@json=$$("$(BIN)" --rule --standalone) && test -n "$$json" && printf '%s\n' "$$json" > build/standalone.json
	@json=$$("$(BIN)" --asset --standalone) && test -n "$$json" && printf '%s\n' "$$json" > build/RightCtrlHints.standalone.json

copy-rule: rule
	pbcopy < build/rule.json

copy-standalone:
	pbcopy < rules/RightCtrlHints.standalone.json

build/tests: $(SOURCES) Tests/Tests.swift Makefile
	mkdir -p build/module-cache
	xcrun swiftc $(FLAGS) -D TESTING $(SOURCES) Tests/Tests.swift -o "$@"

test: rule build/tests
	build/tests --logic
	@sed "s|/user/$$(id -u)/|/user/__UID__/|g" build/rule.json | cmp - rules/RightCtrlHints.template.json || { \
		echo "Rule template differs from the generated rule. See README.md to regenerate it." >&2; exit 1; \
	}
	cmp build/standalone.json rules/RightCtrlHints.standalone.json
	plutil -lint Info.plist
	@if [[ -x "$(CLI)" ]]; then \
		"$(CLI)" --lint-complex-modifications "$$PWD/build/RightCtrlHints.json" && \
		"$(CLI)" --lint-complex-modifications "$$PWD/build/RightCtrlHints.standalone.json"; \
	fi

test-ui: build/tests
	build/tests --test
