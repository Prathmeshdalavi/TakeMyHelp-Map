# Spring Boot integration

Contract only. **No second backend lives here** and the existing Takemyhelp backend is not modified.

- `api-contracts/nearby-experts.openapi.yaml`: consumer-side description of the existing endpoint.
- Future, only if approved: an endpoint returning explicitly authorised, privacy-safe coordinates (the web module consumes them through `resolveExpertLocation`).
