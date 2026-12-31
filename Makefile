SHELL := /bin/bash
APP := build/RightCtrlHints.app
BIN := $(APP)/Contents/MacOS/RightCtrlHints
CLI := /Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli
SOURCES := $(wildcard Sources/*.swift)
ARCH := $(shell uname -m)
FLAGS := -swift-version 5 -target $(ARCH)-apple-macos14.0 -module-cache-path build/module-cache
.PHONY: all app icon rule copy-rule copy-standalone swap test test-ui dmg
all: app rule
app: $(BIN)

$(BIN): $(SOURCES) Makefile Info.plist LICENSE Resources/AppIcon.icns
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources" build/module-cache
	xcrun swiftc $(FLAGS) -O $(SOURCES) -o "$@"
	cp Info.plist "$(APP)/Contents/"
	cp LICENSE Resources/AppIcon.icns "$(APP)/Contents/Resources/"
	codesign --force --sign - "$(APP)"
	codesign --verify --strict "$(APP)"
	touch "$(APP)"

# Only regenerating the checked-in icon needs rsvg-convert (librsvg).
icon: Resources/AppIcon.svg
	mkdir -p build/AppIcon.iconset
	rsvg-convert "$<" -o build/AppIcon.png
	@set -e; for size in 16 32 128 256 512; do \
		name="build/AppIcon.iconset/icon_$${size}x$${size}"; \
		sips -Z "$$size" build/AppIcon.png --out "$$name.png" >/dev/null; \
		sips -Z "$$((size * 2))" build/AppIcon.png --out "$$name@2x.png" >/dev/null; \
	done
	iconutil -c icns build/AppIcon.iconset -o Resources/AppIcon.icns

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

swap: $(BIN)
	"$(BIN)" --configure-swap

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
	@icon=$$(plutil -extract CFBundleIconFile raw "$(APP)/Contents/Info.plist") && \
		cmp Resources/AppIcon.icns "$(APP)/Contents/Resources/$$icon"
	@if [[ -x "$(CLI)" ]]; then \
		"$(BIN)" --asset --swap 12 34 --swap 123 456 > build/test-multi.json && \
		"$(CLI)" --lint-complex-modifications "$$PWD/build/test-multi.json" && \
		"$(CLI)" --lint-complex-modifications "$$PWD/build/RightCtrlHints.json" && \
		"$(CLI)" --lint-complex-modifications "$$PWD/build/RightCtrlHints.standalone.json"; \
	fi

test-ui: build/tests
	build/tests --test

UNIVERSAL := build/universal/RightCtrlHints.app
DMG := build/RightCtrlHints.dmg

build/dmg-tools/bin/dmgbuild:
	python3 -m venv build/dmg-tools
	build/dmg-tools/bin/python -m pip install dmgbuild==1.6.7

build/dmg-background.png: Packaging/background.svg
	mkdir -p build
	rsvg-convert "$<" -o "$@"
	rsvg-convert -z 2 "$<" -o build/dmg-background@2x.png

dmg: build/dmg-tools/bin/dmgbuild build/dmg-background.png
	$(MAKE) app ARCH=arm64 APP=build/arm64/RightCtrlHints.app
	$(MAKE) app ARCH=x86_64 APP=build/x86_64/RightCtrlHints.app
	ditto build/arm64/RightCtrlHints.app "$(UNIVERSAL)"
	xcrun lipo -create build/{arm64,x86_64}/RightCtrlHints.app/Contents/MacOS/RightCtrlHints \
		-output "$(UNIVERSAL)/Contents/MacOS/RightCtrlHints"
	codesign --force --sign - "$(UNIVERSAL)"
	codesign --verify --strict --all-architectures "$(UNIVERSAL)"
	build/dmg-tools/bin/dmgbuild -s Packaging/dmg.py RightCtrlHints "$(DMG)"
	/bin/bash Packaging/verify.sh "$(DMG)"
	cd build && shasum -a 256 "$(notdir $(DMG))" > "$(notdir $(DMG)).sha256" && \
		shasum -a 256 -c "$(notdir $(DMG)).sha256"
