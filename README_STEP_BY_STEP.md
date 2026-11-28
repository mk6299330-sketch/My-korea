# My Korea — Native Flutter Port (Step 7 of 7 — 100% Complete)

This archive is a clean, standalone native Flutter codebase ported directly from the My Korea web app without altering any existing React/TypeScript files.

## Completed Modules (Steps 1–7)

- **Step 1**: Secure Flutter architecture (`allowBackup="false"`, `usesCleartextTraffic="false"`, HTTPS URL validation), `AppLaunchScreen`, 10 theme presets, Home grid & Resume Study, Basic Korean (Hangul consonants, vowels, double/compound vowels, Batchim), Korean TTS service, local `.webp` assets.
- **Step 2**: Korean Numbers & 30 Counter categories (`korean_numbers.json`), Daily Phrases (`daily_phrases.json` — 31 categories, 434 phrases with word-by-word breakdown, EN/UR/HI/KO support & RTL Urdu).
- **Step 3**: EPS Library (`BooksLibraryHomeScreen`) with Reading Books, Conversation Audio + Q&A, Vocabulary (Chapters 1–60, 2,510 words), and Grammar (Chapters 1–60).
- **Step 4**: General Dictionary (`dictionary.json`, 100 categories, 1,406 entries), Word Detail View (tense conjugations + examples), and My Words (`SavedWordsService`).
- **Step 5**: Flashcards & 9 Vocabulary Practice Activities (`VocabularyPracticeScreen` + `PracticeProgressService`).
- **Step 6**: EPS-TOPIK Mock Test Engine (`MockTestScreen`, `MockTestEngine`, `MockTestProgressService`, Reading + Listening + Review & Analytics).
- **Step 7 (Final)**:
  - **In-App Offline PDF Reader & Generator**: `InAppPdfReader`, `PdfStorageService` (HTTPS streaming download + local `path_provider` cache), `ChapterPdfGenerator` (pure-Dart + Hangul canvas-rendered multi-page A4 offline study PDF fallback), zoom/single-page/continuous-scroll/thumbnails/immersive mode, and active 10-minute (600s) chapter study timer.
  - **Animation Settings & Motion Parity**: Full `AnimationSettingsScreen` (all 6 Scroll presets, 6 Screen presets, Center Expand transition, Pull/Overscroll, Bounce, and Bottom Bar auto-hide on scroll) wired into `AppShell`.
  - **Full Settings Parity**: Expandable Master Volume + Male/Female Korean Speaker Voice selector with live TTS preview, Voice Pitch, Notifications (4 toggles, Reminder Time picker, Test Reminder banner), and About screen (Privacy Policy & Terms dialogs + inline Reset).
  - **Final Security & Audit**: Zero placeholder screens (`ModulePlaceholderScreen` removed), HTTPS-only network validation, zero cleartext traffic, and clean release error boundaries.

## How to Run on Your Machine

```bash
flutter pub get
flutter analyze
flutter run
```
