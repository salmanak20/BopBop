# AI provider evaluation — Roast-a-Thing

## Evaluation criteria
Image moderation accuracy on people/children/documents, output moderation, data retention/training terms, regional processing, age-data restrictions, latency, structured output controls, reliability, price per image/token, rate limits, abuse tooling and contractual support. Benchmark on a consented, representative safety set before vendor selection.

## Candidate approaches
- OpenAI: candidate for vision generation/moderation; verify current model capabilities, API terms, retention, regional availability, child-data terms and pricing directly before selection.
- Google Gemini/Vertex AI: candidate; compare safety controls, enterprise data terms, regions, latency and variable pricing.
- Anthropic: candidate for text roast generation; pair with a separately evaluated image classifier/moderation path if vision/safety coverage does not meet requirements.
- Self-hosted/open models: greater deployment control but significant security, update, quality, cost and on-call burden.

No provider is selected; current model and price comparisons were not verified and are intentionally not asserted. No account was activated.

## Proposed pipeline and limits to decide
Client resize/metadata strip → informed consent → upload → image screen → AI gateway → structured schema/length/tone checks → output moderation → display/share. Fail closed. Set max dimensions/bytes, image formats, per-account quotas, request timeout, one bounded retry for transient errors, idempotency, transient media retention/deletion, per-market budget alert and emergency kill switch. Provider/API keys only server-side. On outage, show a clear retry-later message; never render an unmoderated result.
