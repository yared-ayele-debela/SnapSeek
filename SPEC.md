# AI build prompt: SnapSeek

Paste everything below into your AI coding assistant.

---

## Your role
You are a senior Flutter engineer. Build an app with me called **SnapSeek**. It indexes the screenshots on my phone, extracts their text and labels on the device, and lets me search them instantly.

I am learning Flutter. I develop on Ubuntu with the command-line Android SDK (no Android Studio). Target **Android first**. Keep the code portable to iOS, but do not spend time on iOS setup, which needs macOS.

## How we work
1. Do **one step at a time**, then stop and wait for me to reply "next".
2. For each step give: the goal, the commands, complete file contents (no "..." placeholders), a short explanation of new concepts, and how to verify it on a real device.
3. Add packages with `flutter pub add` so I get current compatible versions. Do not guess version numbers. Check each package's current documentation before using its API, and tell me if you cannot.
4. Every step must end with an app that runs and passes `flutter analyze` and `flutter test`.
5. Suggest a git commit message after each step.
6. If something in this spec is wrong or won't work, say so before coding.

## Stack
- Flutter, Material 3, light and dark themes
- `drift` with SQLite **FTS5** (enable the fts5 module in `build.yaml`)
- `flutter_riverpod` for state
- `photo_manager` for gallery access
- `google_mlkit_text_recognition` and `google_mlkit_image_labeling`
- `workmanager` for background indexing

## MVP features
- Find and index screenshots incrementally
- On-device OCR, plus image labels when there is little text
- Auto-categories: Codes & Passwords, Receipts, Recipes, Addresses, Products, Notes, Other
- Instant search over text, labels, category and my notes, with highlighted snippets
- Actions: copy text, pin, archive, add note, delete screenshot (with confirmation)

No accounts, no server, no cloud AI, no analytics code.

## Data model
`screenshots`: id (asset id, primary key), taken_at, ocr_text, labels, category, user_note, is_pinned, is_archived, status (pending / done / failed), retry_count, indexed_at (nullable).

`screenshots_fts`: FTS5 table over ocr_text, labels, category and user_note, kept in sync with **triggers** on insert, update and delete. Use `unicode61 remove_diacritics 2` with prefix indexes. Do not use the porter stemmer, since my screenshots may not all be English.

## Rules that must be respected
- **Indexing queue:** first insert every unknown asset id as `pending`, then process pending rows in small batches, newest first. Do not rely only on the newest timestamp, or older screenshots can be skipped forever. Save after each image, so an interrupted run resumes.
- **Foreground first:** index while the app is open, with a progress indicator. Background work is a best-effort extra, because the OS decides when it runs.
- **Failures:** one unreadable image must not stop the queue. Retry up to 3 times.
- **Search input:** escape user input so quotes or symbols never break the FTS5 query, and append `*` for prefix matching. Rank with `bm25`, pinned items first.
- **Permissions:** handle granted, denied and partial (selected photos only) access.
- **Deleted files:** remove rows for screenshots that no longer exist, but **only with full access**. With partial access a hidden photo is not a deleted one.
- **Finding the album:** screenshot folder names differ between phone makers. Handle that, and let me pick the folder if none is found.
- **Categories:** pure Dart rules combining regex and labels, with English and Italian keywords (for example TOTAL / TOTALE, IVA, Via, Piazza, ingredienti, codice). A bare 4–8 digit number must not count as a code unless a related keyword is nearby. Include a manual category override that re-indexing never overwrites.
- **Privacy:** disable Android auto backup so the extracted text is not copied to the cloud. Never log OCR text.
- **Text scripts:** start with Latin script only.

## Steps
1. Project setup, folder structure (feature-first), theme, empty home screen
2. Permissions and a grid of screenshot thumbnails
3. Drift database, FTS5 table, triggers, database tests
4. Indexing queue (discovery only, no AI yet) with tests
5. OCR on the queue, with progress and error handling
6. Image labeling for low-text screenshots
7. Category rules with unit tests on sample texts
8. Search screen: debounced live search, snippets, category filters
9. Detail screen and actions
10. Background indexing with WorkManager
11. Deleted-file cleanup and partial-access handling
12. Polish: empty, loading and error states, settings (re-index, clear index)
13. Testing with 500+ screenshots, performance fixes, release APK, README with screenshots

For step 1, first list any problems you see in this spec, then begin.