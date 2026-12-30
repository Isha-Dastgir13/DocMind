# DocMind

**Scan. Organize. Search. Understand.**

DocMind is an Android-first Flutter application that transforms documents into a searchable, question-answerable personal library. It is designed as a practical portfolio project, with an offline-first demo that requires no API key or account.

## Features

- Import PDF, JPEG, PNG and plain-text files, or capture a document using the camera.
- Extract text from PDFs with PDFBox and recognize Latin-script text in images with on-device Google ML Kit OCR.
- Preview PDFs page-by-page and view extracted text.
- Automatically categorize documents, rename them, edit extracted text, bookmark and delete.
- Search by title, category and document contents using relevance ranking with basic related-keyword expansion.
- Generate extractive key points and ask grounded questions with page-linked source excerpts entirely on-device.
- Export images or text as PDF, share original files, and open them in supported installed apps.
- Use optional generated answers via an HTTPS Gemini backend; keys never belong in the app.
- Switch between system, light and dark themes.

## Android APK

The verified interview-demo APK will be published under [Releases](https://github.com/Isha-Dastgir13/DocMind/releases) after the automated Android build succeeds. It targets ARM64 Android devices (Android 7+) and uses a development signing key; it is not a Play Store release.

## Quick demo

The app starts with three clearly labeled fictional sample documents. No internet or sign-in is required for the local features.

1. Open **Project launch brief** → **Ask** → “What is the deadline?”
2. Open **Search** and enter “Payment” to find the sample receipt.
3. Open the receipt and ask “What is the total payment?”
4. Capture a readable photo or import your own PDF to test actual extraction.
5. Bookmark a file, then open **Saved**. Try the theme setting.
6. Remove the demo documents in Settings when finished.

## App screenshots

Captured directly from the Flutter UI with the included demo documents (widget-test rendering at 390 × 844 px).

<table>
 <tr>
  <td><img src="docs/screenshots/01-library.png" width="220" alt="Document library" /></td>
  <td><img src="docs/screenshots/02-search.png" width="220" alt="Ranked document search" /></td>
  <td><img src="docs/screenshots/03-document.png" width="220" alt="Document preview and key points" /></td>
  <td><img src="docs/screenshots/04-assistant.png" width="220" alt="Question answering and source excerpts" /></td>
 </tr>
 <tr><td>Library</td><td>Search</td><td>Document</td><td>Assistant</td></tr>
</table>

## Validation

Eight deterministic intelligence/model tests and a Flutter widget test cover ranked search, sample-document navigation, grounded Q&A and data-model behavior. Run them with `flutter test`. Native Android camera, OCR and PDF integration should additionally be smoke-tested on a physical device.

## Architecture

```text
Flutter presentation (Material 3, Riverpod)
           ↓
AppController (view-model / state)
           ↓
DocumentRepository (SQLite + private file storage)
           ↓
DocumentProcessor (Android MethodChannel)
    ├─ PDFBox Android: PDF text
    ├─ Android PdfRenderer: page preview
    └─ Google ML Kit: on-device text recognition

DocumentIntelligence (pure Dart)
    ├─ categorized search / ranking
    ├─ extractive summary
    └─ evidence retrieval + grounded local Q&A
           ↓ optional, explicitly enabled
HTTPS gateway (Node.js) → Gemini API
```

## Tech stack

Flutter / Dart • Riverpod • SQLite • Material 3 • Kotlin • PDFBox Android • ML Kit OCR • optional Node.js and Gemini API • GitHub Actions.

## Build from source

Use Flutter **3.50.4** (Dart 3.14), Java 21 and Android SDK Platform 36. Android min SDK is 24 (Android 7+). Install the Android SDK and accept its licenses through the standard Flutter/Android setup process.

```bash
flutter doctor
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run
flutter build apk --release --target-platform android-arm64
```

The APK is located at `build/app/outputs/flutter-apk/app-release.apk`. The default release configuration is signed using the development key for installable interview demos, not intended for Play Store publication. Use your own protected release keystore for a public production release. The GitHub Actions workflow runs analysis and unit tests, verifies the APK signature, uploads a build artifact and publishes the demo APK to Releases after a successful main-branch build.

## Optional AI

The local feature is **extractive retrieval**, not an LLM or neural/vector search. It returns relevant passages and refuses unanswered queries rather than inventing facts. Online generated responses use retrieved excerpts and the optional backend in [backend/](backend/README.md). The backend must be independently deployed and configured; an API key or hosted endpoint is not included.

## Privacy and limitations

- Local data is stored in application-private files and SQLite. This is not an encrypted vault. Android app sandbox protection applies; users should not use the demo for high-sensitivity records.
- Local functionality does not require online AI. If enabled, only questions and retrieved excerpts are sent to the endpoint. The user must configure and trust the service.
- Supported input size is 30 MB. PDF text extraction covers the first 120 pages; OCR attempts up to eight image-only pages per PDF. The complete original file remains stored. The searchable text index is limited to 1.5 million characters.
- OCR is Latin-script only. Handwriting, low-quality scans, mixed OCR layouts, and password-protected PDFs may not be supported reliably. Text export uses base PDF fonts for Latin text; original image exports preserve the image.
- Local Q&A is lexical retrieval with curated synonym expansion, not full semantic embedding search. Q&A history is scoped to the open document session.
- The app does not use cloud sync or account authentication. This enables an immediate offline demonstration.

## Repository map

```text
lib/
  models/        Document data models
  data/          SQLite repository, sample documents
  services/      OCR bridge, retrieval, export, remote assistant
  state/         Riverpod view-model
  ui/            Material 3 screens and theme
android/         Android application and native Kotlin bridge
backend/         Optional Gemini gateway
test/            Pure-Dart logic tests
.github/          Android build workflow
docs/            Interview demo guide
```
