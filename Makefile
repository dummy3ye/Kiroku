FLUTTER ?= flutter
ADB ?= adb
DEBUG_APK := build/app/outputs/flutter-apk/app-debug.apk

.PHONY: help setup analyze test check debug-apk release-apk install

help:
	@printf '%s\n' \
		'Kiroku development commands:' \
		'  make setup        Fetch Flutter dependencies' \
		'  make analyze      Run the Dart analyzer' \
		'  make test         Run Flutter tests serially' \
		'  make check        Run analysis and tests' \
		'  make debug-apk    Build the debug APK' \
		'  make release-apk  Build the release APK' \
		'  make install      Build and install debug APK with ADB'

setup:
	$(FLUTTER) pub get

analyze:
	$(FLUTTER) analyze

test:
	$(FLUTTER) test --concurrency=1

check: analyze test

debug-apk:
	$(FLUTTER) build apk --debug

release-apk:
	$(FLUTTER) build apk --release

install: debug-apk
	$(ADB) install -r $(DEBUG_APK)
