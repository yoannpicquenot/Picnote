# Picnote commands. The Supabase build reads its settings from env.json
# (see env.example.json).

ENV := --dart-define-from-file=env.json

.PHONY: run run-demo apk distribute appbundle ipa test analyze l10n

## Run against Supabase on a device or emulator
run:
	flutter run $(ENV)

## Run with the in-memory demo data (no backend)
run-demo:
	flutter run -t lib/main_development.dart

## Android APK
apk:
	flutter build apk --release $(ENV)

## Build the APK and send it to the "home" testers on Firebase App
## Distribution. Bump the build number in pubspec.yaml first.
## With release notes: make distribute NOTES="Pense-bête"
## To other groups (their IDs, comma-separated): make distribute GROUP="home,friends"
FIREBASE_APP := 1:1055647633275:android:3df4ff10c3c671247fb7de
NOTES ?=
GROUP ?= home
distribute: apk
	firebase appdistribution:distribute build/app/outputs/flutter-apk/app-release.apk \
		--app $(FIREBASE_APP) --groups "$(GROUP)" --release-notes "$(NOTES)"

## Android App Bundle, for the Play Store
appbundle:
	flutter build appbundle --release $(ENV)

## iOS archive, for the App Store (macOS only)
ipa:
	flutter build ipa --release $(ENV)

test:
	flutter test

analyze:
	flutter analyze

## Regenerate translations after editing lib/l10n/*.arb
l10n:
	flutter gen-l10n
