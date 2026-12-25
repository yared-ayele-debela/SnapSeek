<p align="center">
  <img src="docs/logo.png" alt="SnapSeek Logo" width="140" />
</p>

# SnapSeek

**Smart Screenshot Organizer & Instant Search** — a privacy-first, 100% on-device Flutter app for Android (with iOS-portable Dart code) that indexes screenshots on your phone, extracts their text and semantic image labels locally, auto-categorizes them, and makes them instantly searchable.

- **No accounts, no server, no cloud AI, no analytics.**
- **Android Auto Backup & Device-to-Device transfer disabled** so extracted OCR text never leaves your device.
- **Zero OCR logging** in production or error handlers.

---

## Features

- **Incremental Screenshot Discovery & Indexing Queue**
  - Scans every page of your Screenshots album (never relying only on newest timestamps, so older screenshots are never skipped).
  - Processes `pending` items in small batches, newest first, saving after each image so interrupted runs resume seamlessly.
  - Isolates unreadable-image failures and retries up to 3 times.
  - Foreground-first with a live progress bar + Pause / Resume / Retry, plus best-effort Android background indexing via WorkManager.
- **On-Device AI (Google ML Kit)**
  - Latin-script OCR (`google_mlkit_text_recognition`) on every screenshot.
  - On-device image labeling (`google_mlkit_image_labeling`) for low-text screenshots (`< 25` non-whitespace chars).
- **Auto-Categories (English & Italian Rules + Labels)**
  - **Codes & Passwords** (with ±60-char keyword proximity guard for 4–8 digit codes and Italian *Codice Fiscale* disambiguation)
  - **Receipts** (*TOTAL / TOTALE, IVA, Scontrino, Fattura, Receipt*)
  - **Recipes** (*Ingredients / Ingredienti, Preparazione, Food/Dish labels*)
  - **Addresses** (*Via, Piazza, Street/Avenue, Map labels*)
  - **Products** (*Add to cart / Aggiungi al carrello, Prezzo, Footwear/Clothing/Product labels*)
  - **Notes** (long text, checklists, reminders)
  - **Other**
  - Includes a **manual category override** that re-indexing never overwrites.
- **Instant SQLite FTS5 Search**
  - Indexes `ocr_text`, `labels`, `category`, and `user_note` via SQLite triggers (`unicode61 remove_diacritics 2`, prefix indexes `2 3`, no porter stemmer).
  - Escapes quotes, symbols, and FTS5 operators safely; appends `*` for prefix matching.
  - Ranks results with pinned items first, then `bm25`, with highlighted match snippets and category/archive filter chips.
- **On-Device Duplicate Finder**
  - Compares small local thumbnails with perceptual difference hashes to group exact and visually similar screenshots.
  - Scans the currently selected album with progress and skips unreadable images without stopping.
  - Lets you review and select candidates; deletion requires confirmation and only removes database rows for files the OS confirms were deleted.
- **Detail Actions & Privacy-Safe Permissions**
  - Pinch-to-zoom preview, copy extracted text, pin, archive, add/edit searchable notes, override category, and confirmed deletion.
  - Handles **full**, **partial (Android 14+ selected photos)**, and **denied** gallery access — deleted-file cleanup runs **only under full access** so hidden photos are never deleted.
  - Settings screen for folder switching, Light/Dark/System theme, re-indexing (preserving notes, pins, and manual categories), and clearing the local index.

---

## Screenshots

| Home Grid & Categories | Folder Picker | Screenshot Detail |
| :---: | :---: | :---: |
| ![Home Grid & Categories](docs/5861913456443855419.jpg) | ![Folder Picker](docs/5861913456443855418.jpg) | ![Screenshot Detail](docs/5861913456443855417.jpg) |

| Extracted OCR Text | Add Searchable Note | Settings & Index Status |
| :---: | :---: | :---: |
| ![Extracted OCR Text](docs/5861913456443855414.jpg) | ![Add Searchable Note](docs/5861913456443855415.jpg) | ![Settings & Index Status](docs/5861913456443855416.jpg) |

---

## Tech Stack & Project Structure

- **UI:** Flutter, Material 3 (Light & Dark themes)
- **State:** `flutter_riverpod`
- **Database & Full-Text Search:** `drift` + `drift_flutter` (SQLite WAL + FTS5)
- **Gallery Access:** `photo_manager`
- **On-Device AI:** `google_mlkit_text_recognition`, `google_mlkit_image_labeling`
- **Background Work:** `workmanager`

```text
lib/
├── main.dart                     # App bootstrap + WorkManager init + ProviderScope
├── app/app.dart                  # MaterialApp wired to persisted ThemeMode
├── core/
│   ├── database/                 # Drift schema.drift (FTS5 + triggers), AppDatabase, FtsQueryBuilder
│   ├── theme/                    # Material 3 light/dark themes + ThemeModeController
│   └── widgets/                  # Shared AppStateView (empty/loading/error)
└── features/
    ├── categories/               # Pure Dart ScreenshotCategory & English/Italian rules
    ├── indexing/                 # Discovery, batch queue, ML Kit OCR & labeling, cleanup, WorkManager
    ├── screenshots/              # GalleryRepository, OEM album finder, Home grid & Detail screen
    ├── search/                   # Debounced FTS5 SearchScreen, highlighted snippets, filter chips
    └── settings/                 # SettingsScreen (folder, theme, re-index, clear index)
```

---

## Building & Testing

```bash
# 1. Install dependencies
flutter pub get

# 2. (Only after modifying schema.drift) Regenerate Drift code
dart run build_runner build --delete-conflicting-outputs

# 3. Static analysis & full test suite (including 600-screenshot scale test)
flutter analyze
flutter test

# 4. Run on a connected Android device
adb devices
flutter run

# 5. Build lean split-ABI release APKs for Android
flutter build apk --release --split-per-abi
```

The generated release APKs are written to `build/app/outputs/flutter-apk/` (install `app-arm64-v8a-release.apk` on modern 64-bit Android phones).

---

## Notes & Known Trade-Offs

- **Google Play Services:** On-device ML Kit models require Google Play Services on Android (no user images or OCR text are uploaded).
- **Flutter SDK 3.35.x:** `pubspec.yaml` includes a temporary `dependency_overrides` pin for `workmanager_android: 0.9.2` and `workmanager_platform_interface: 0.9.3` to avoid an upstream interface mismatch in `workmanager 0.9.x` until upgrading to Flutter `>=3.38.0`.
