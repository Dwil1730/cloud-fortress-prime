# Engineering Log — CaseStudy2-AI-Security-Triage

## 2026-12-19 — Denial Auditing (422) & Fail-Closed Auth Verification
- **Phase:** Phase 1 (Local Control & Audit Parity — closing out).
- **Change:** Centralized OCSF JSONL audit logging in `triage_api/main.py` for both `200 OK` triage and `422` prompt-injection blocks (`2 ['200', '422']`). Raw prompt payloads are intentionally omitted to prevent sensitive data leakage.
- **Finding:** Initial `curl` checks returned `503 Service Unavailable` because `verify_api_key` in `triage_api/auth.py` fails closed when `TRIAGE_API_KEY` is absent in the server process environment. Exporting the key in the Uvicorn shell restored `422` enforcement.
- **Auth Trade-offs:** Constant-time comparison via `hmac.compare_digest` separates `503` (missing server config) from `401` (invalid/missing key). Known gap: static env-var API key lacks per-caller identity, rotation, and cryptographic binding for `X-Tenant-ID`.
- **AWS Target Mapping:** Secrets Manager (key injection/rotation), API Gateway + IAM/JWT authorizer (tenant binding), CloudWatch Logs + S3/Security Lake (OCSF sink), GitHub Actions + Checkov (CI gates).

## ADR-002 — Audit Sink Failure Semantics (Fail-Closed vs. Fail-Open)
- **Decision:** Default to **fail-closed** (`503` on unrecoverable audit-write failure) for compliance-bound triage paths, with an explicit bounded buffer only for transient sink jitter in production.
- **Trade-off:** Prevents unlogged security decisions (HIPAA/NIST 800-53 posture) at the cost of availability during prolonged log/Security Lake outages; requires separate alerting from auth `503` config failures.
