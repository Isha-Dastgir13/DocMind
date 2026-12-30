# Optional generative AI endpoint

The Android app is usable without this service. The service is a small Node.js 22+ HTTP API which accepts selected excerpts and a question and calls the Gemini API. Set the model to a currently available Gemini model in your Google AI account.

1. Copy `.env.example` to `.env` on your server.
2. Set `GEMINI_API_KEY`, `GEMINI_MODEL`, and a random `DOCMIND_ACCESS_TOKEN` at least 24 characters long. Never place keys in a Flutter build or a public repo.
3. Run `node --env-file=.env server.mjs`.
4. Deploy behind an HTTPS reverse proxy or on a hosting service with HTTPS. Configure request timeouts and production rate limits.
5. In DocMind, open Settings → Optional online AI and enter `https://your-host/ask` and the access token. Enable online answers for the session.

The service forwards only explicitly submitted excerpts and questions, does not persist them and does not log their contents. The AI provider has its own retention and privacy terms. The included bearer token and in-memory rate limit are appropriate for a personal demo, not a multi-tenant public deployment. Use per-user authentication, abuse controls and deployment secrets before a public production launch.
