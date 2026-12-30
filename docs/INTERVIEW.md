# DocMind — interview walkthrough

## 30-second project explanation
DocMind is an offline-first Flutter document assistant. It imports scanned images, PDFs, and text files, extracts readable text using native Android processing, stores documents locally, and provides automatic categorization, relevant search, and source-grounded question answering. I separated the UI, state, repository, and processing services so the codebase remains maintainable. An optional server-side Gemini integration provides generated answers without embedding API keys in the application.

## Live demonstration
1. Show the library and existing fictional sample docs.
2. Select Project launch brief, ask “What is the deadline?” and expand its page citation.
3. Search “payment” and open the receipt.
4. Import a real PDF or photograph a printed paragraph to show actual OCR.
5. Open the extracted text and optionally correct it.
6. Bookmark the document, then find it in Saved.
7. Show optional AI configuration and dark mode.

## Common interview questions

**Why Flutter?** It supports a declarative UI and a maintainable Dart codebase. Android-specific OCR and PDF capabilities are exposed through a platform channel.

**Why Riverpod and MVVM-style separation?** Riverpod provides reactive application state; the controller orchestrates operations without putting database and processing logic directly into views.

**How does OCR work?** The native Kotlin bridge invokes ML Kit's bundled Latin-script recognizer. For scanned PDF pages, Android's PdfRenderer creates bitmaps which are passed to the recognizer.

**How are documents stored?** Original files live in application-private storage, and metadata plus extracted text live in SQLite. This supports offline access and deletion.

**How does search and Q&A work?** Tokenization, stop-word filtering and lightweight stemming create terms. Search weights titles, categories and body text. Q&A scores passages using weighted keyword matches and synonym expansion. It returns text excerpts with page references instead of pretending to generate unsupported answers.

**How is generative AI integrated?** The app optionally sends relevant excerpts (not the full file) and a question to an HTTPS Node.js endpoint. The server keeps the Gemini key in environment variables and invokes the selected model. The local assistant still works without a backend.

**What are limitations and next steps?** Improve OCR language coverage, use embedding models for semantic retrieval, add encrypted storage and cloud sync, persist conversations, add integration tests and production signing. Don't claim these are implemented if they are not.

## Résumé bullet
Built DocMind, an offline-first Flutter Android document assistant with camera/file import, ML Kit OCR, PDF text extraction, SQLite persistence, Riverpod state management, ranked document search, source-grounded question answering, PDF export, and an optional server-side Gemini integration.
