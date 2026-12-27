# Architecture and Product Decisions

Short dated record of decisions that affect implementation. Add a new entry instead of silently reversing an earlier decision.

## 2026-11-10

- **Flutter-native glass UI:** Use Flutter rendering such as BackdropFilter and reusable glass widgets. Do not add Jetpack Compose Haze to this Flutter app; Haze is not a Flutter widget library.
- **Unicode source of truth:** Official Unicode Character Database files define assigned characters, names, properties, ranges and emoji data. Curated style lists are an additional presentation layer, not a replacement for UCD data.
- **Exact text output:** Preserve the exact code-point sequence unless the user explicitly invokes a normalization/conversion operation. Use grapheme-aware editing for cursor and deletion behavior.
- **AI agent workflow:** AGENTS.md and docs/MASTER_PROMPT.md define the mandatory audit-first workflow. docs/PROGRESS.md records verified implementation status.
- **License selection (superseded below):** Earlier entry said no LICENSE until the owner chooses one.
- **License chosen: MIT.** The owner said any license is fine, so MIT (simple, permissive) was added as `LICENSE`. UnicodePad is Apache-2.0 and is used as a behavior reference only; no code is copied. Third-party data, code and fonts keep their own notices (see `SOURCES.md`). The owner can switch license later.
- **Real-UCD check runs via `flutter test`:** `dart run tools/check_real_ucd.dart` failed in CI because the importer pulls Flutter-only packages (`dart:ui`). The manual workflow now runs `flutter test tool_test/real_ucd_test.dart`, which wraps the same script.

## 2026-12-26: Classic Pad

- The fourth tab is now Pad and opens Classic Pad. The old Composer is reachable from its menu ("Decorative frames"). The Classic Pad / Style Studio switch from MASTER_PROMPT B2 is still to be built.
- Export and import use the clipboard for now.
- CI pins Flutter 3.47.9. Stable 3.50 deprecates `package:flutter/material.dart`, which fails `flutter analyze`. Migrating to `material_ui` is a separate task.

## 2026-12-27: Themes, Hindi/English UI, Custom Collections & Direct-on-main workflow

- **Work directly on `main`:** Owner requested working directly on `main` without creating extra branches. PR #4 (green CI) was merged first so Classic Pad is on `main`.
- **Dark / Light / System themes:** Added `AppLightColors`, `buildLightTheme()`, and theme-adaptive `GlassBackground`, `GlassSurface`, `GlassAppBar`, and `GlassButton` controlled by `appSettingsProvider` and persisted via `SharedPreferences`.
- **Zero-dependency Hindi + English localization:** Added pure-Dart `AppStrings` (`en` / `hi`) via `appStringsProvider` so users can toggle English and हिन्दी at runtime offline without extra code-gen packages.
- **Custom Symbol Collections:** Added `SymbolCollectionsService` (`SharedPreferences`) and `/collections` screen with create/rename/delete, literal glyph or `U+XXXX` input, exact sequence preservation, copy, share, and clipboard JSON export/import with merge.
- **Library upgrades:** Added search filtering, Edit, Duplicate, and Share actions in `LibraryScreen` on top of existing `LibraryStorageService`.
