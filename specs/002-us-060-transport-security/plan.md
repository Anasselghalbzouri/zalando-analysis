# Implementation Plan: US-060 Transport security and caching headers

**Branch**: `feature/002-us-060-transport-security`

**Date**: 2026-12-03

**Spec**: [spec.md](spec.md)

## Summary

Implement the transport and browser response policies in Nginx. Apply the API no-store policy in Laravel, where route classification and availability are known. Retain the existing Vite development flow and the static SPA caching directives. The [header contract](contracts/response-headers.md) defines the verification surface.

## Technical Context

- **Stack** — Laravel 13, PHP 8.4, Nginx 1.30, Vite and the existing Docker Compose stack.
- **Storage** — No schema, persistence, seed or migration change. Existing MySQL startup remains part of end-to-end checks.
- **Testing** — Laravel feature tests for route groups and problem responses. Automated assertions against the shipped Nginx configuration in Vite HTTP, static HTTP and static HTTPS modes. The harness supplies only listener wiring and temporary TLS material. Use a test CA or certificate trusted by the HTTP client.
- **Scope** — One Sprint 0 story covering NFR-SEC-03, NFR-SEC-04 and NFR-CACHE-01. No new runtime dependency or performance target.
- **Constraints** — Status codes, problem documents, API payloads and same-origin routing retain their existing contracts. Content hashes govern the immutable cache policy.

## Constitution Check

| Principle | Pre-research and post-design result |
|---|---|
| I. Traceability | Requirements and tests map to US-060 and its three approved acceptance criteria. The design adds no product policy. |
| II–IV. Scope, architecture, data | Layer ownership follows the existing architecture. The feature adds no storefront endpoint, module, schema or business behavior. |
| V. Test-first | Write header assertions before policy changes. Keep Laravel tests isolated from the development database and add proxy-level verification for transport and asset behavior. |
| VI–VII. Security and configuration | Enforce no-store for protected and availability responses. Enable HSTS only at the trusted HTTPS serving boundary. Preserve existing storefront configuration validation. |
| VIII–IX. UI and simplicity | Reuse the current Nginx template, Laravel route groups and Vite asset names. Verify the static SPA still loads under CSP and the Vite dev path still works. |

## Project Structure

- `docker/nginx/templates/` and `docker/nginx/snippets/` serve the shared security headers, TLS behavior and existing cache rules.
- `backend/bootstrap/app.php` and `backend/app/Support/Http/Middleware/` wire the Laravel response policy through existing route classification.
- `backend/tests/Feature/Api/` covers representative session, auth, availability, public and error responses.
- `tools/` hosts a project smoke check for proxy behavior in both serving modes.
- This feature directory contains [research](research.md), the [data model](data-model.md), [response contract](contracts/response-headers.md) and [quickstart](quickstart.md).

## Implementation sequence

1. Add route-policy tests for success and rendered error paths. Write and run the transport, CSP and asset-cache checks against the baseline before changing shared Nginx header inheritance.
2. Implement the Laravel no-store policy for session groups and documented auth responses. Give availability routes an explicit policy independent of their access mode. Verify the policy survives early problem responses on matched affected routes.
3. Add production-like security headers at Nginx. Preserve the SPA and asset cache rules through header inheritance. Verify HTTPS at the boundary that emits HSTS and verify the local HTTP path.
4. Run the regression suite and proxy smoke checks. The quickstart defines the verification matrix.

## Complexity Tracking

No constitution exception is required.
