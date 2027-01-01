# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Install dependencies
flutter pub get

# Analyze code
flutter analyze --suggestions

# Validate dependencies
flutter pub run dependency_validator

# Run tests
flutter test

# Run a single test file
flutter test test/<path_to_test>.dart

# Run the app (dev environment, default)
flutter run

# Run with a specific environment
flutter run -t lib/environments/prod.dart

# Build Android APK
flutter build apk --release -t lib/environments/prod.dart

# Build Android App Bundle
flutter build appbundle --release -t lib/environments/prod.dart
```

Flutter version is pinned in `.tool-versions` (also in the `Dockerfile`). Widgets come from `package:material_ui`, not `package:flutter/material.dart`.

There is a light and a dark theme (`lib/theme.dart`, chosen in the Preferences dialog). Take colours from `Theme.of(context).colorScheme`, not constants, and give any black artwork a `_dark` variant.

## Architecture

This is a Flutter quiz/card game app for Essentiel sharing groups. Cards come from a **Google Sheets spreadsheet**, served by the Go backend in `backend-api/`, and are drawn one at a time from a deck.

### Environment System

The app uses entry-point-based environments under `lib/environments/`:
- `dev.dart` — mobile, backend URL overridable with `--dart-define BACKEND_API_URL=...`
- `prod.dart` — mobile, production backend URL
- `web_dev.dart`, `web_prod.dart` — web, same-origin backend

Never put credentials in the app: anything compiled into it can be extracted. Only the backend holds Google credentials.

The active environment is passed to `main()` and stored in `lib/env.dart` as a global singleton. Always target a specific environment when building for release: `-t lib/environments/prod.dart`.

### Data Flow

1. App starts with an environment config (backend API URL)
2. `Game` widget (in `lib/game/`) fetches data from the backend API in `initState`
3. The backend reads two sheets: "Categories" and "Questions"
4. Cards are drawn, filtered by category, and stored preferences are persisted via `shared_preferences`
5. If the backend does not answer, the app shows the last list it saved, or else `assets/data/cards.json`, and keeps retrying in the background. Run `tool/update_bundled_cards.sh` before a release to refresh that file.

Flutter no longer generates a service worker: `web/offline_worker.js` is what lets the web app open offline. Web release builds pass `--no-web-resources-cdn` so that the rendering engine is served by the app and saved with it.

### Key Directories

- `lib/game/` — Core game UI: main screen (`game.dart`), drawn cards and no repeats (`play_deck.dart`), card and pile (`play_card.dart`), filter chips, reading view
- `lib/environments/` — Environment entry points (dev/prod)
- `lib/resources/` — `Category` model, colours shared with the landing page (`palette.dart`)
- `lib/about.dart` — About screen
- `lib/utils.dart` — Shared utilities

### Android Release Signing

The keystore config is loaded from `~/.droid/essentiel.keystore.properties` (local) or CI secrets. Version codes and names are derived from git tags in `android/app/build.gradle`.

### CI/CD

- **`.github/workflows/build.yml`** — Runs on push/PR: dependency check, tests, Android debug build + analyze
- **`.github/workflows/release.yml`** — Runs on GitHub Release: builds signed APK + AAB and uploads them to the GitHub Release (the Google Play upload is disabled)
- iOS builds are disabled (`if: false`) in both workflows

<!-- SPECKIT START -->
For additional context about technologies to be used, project structure,
shell commands, and other important information, read the current plan at
specs/002-flutter-web-deployment/plan.md
<!-- SPECKIT END -->
