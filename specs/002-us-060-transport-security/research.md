# Research: US-060

## R-01 — Secure transport signal

- **Decision** — Verify HSTS on a real HTTPS listener with an explicitly trusted certificate and the shipped Nginx response policy. Verify CSP on static HTML over HTTP and HTTPS because static serving is available on either transport. Nginx can own the headers when it terminates TLS. When a trusted deployment edge terminates TLS, it owns the HTTPS assertion and may emit HSTS at that edge.
- **Rationale** — The static SPA flag selects the asset source. It does not establish HTTPS. Docker architecture §5 allows either TLS termination point.
- **Alternatives considered** — Enabling HSTS whenever static mode is active would affect plain HTTP traffic. Trusting client-supplied forwarded-protocol headers would let the requester choose transport policy.

## R-02 — Nginx header inheritance

- **Decision** — Use server-level security headers with `always` where coverage includes errors and use supported inheritance merging for locations with their own cache directives.
- **Rationale** — The running Nginx reports 1.30.8, which supports `add_header_inherit merge`. The exact HTML location and hashed asset location already set distinct cache policies.
- **Alternatives considered** — Repeating the security headers in each location creates opportunities for drift. Moving all cache logic to the server would complicate success-only immutable caching and the existing SPA fallback.

## R-03 — API policy ownership

- **Decision** — Classify no-store responses with existing session route grouping, documented auth coverage and explicit availability marking. Apply the same policy on affected rendered problems when a route or auth contract has been identified.
- **Rationale** — A catalogue access group does not imply availability. Laravel renders downstream exceptions into responses within the routing pipeline, but a route-group middleware can still run too late. Place the policy wrapper before JSON validation and future session guards, using matched-route metadata to classify responses. Verify early validation and guard errors before considering a renderer fallback. Policy tests assert the final headers and preserve the problem response body.
- **Alternatives considered** — Applying no-store to the entire API would erase the catalogue caching distinction. Maintaining an Nginx list of future Laravel routes would duplicate route ownership.

## R-04 — Verification baseline

- **Decision** — Exercise representative Laravel test routes until the business routes exist and verify real response headers at Nginx.
- **Rationale** — In the current Cloud stack, Nginx configuration validation passed. The SPA, health check and settings route returned 200 over local HTTP. Settings already sent no-store, and these HTTP responses omitted HSTS. HTTPS and the new policy checks belong to implementation verification.
- **Alternatives considered** — A configuration syntax check alone cannot demonstrate wire behavior. Laravel tests alone cannot verify transport headers or asset inheritance.
