# Tasks: US-060 Transport security and caching headers

**Inputs**: [Specification](spec.md), [plan](plan.md), [research](research.md), [response contract](contracts/response-headers.md) and [quickstart](quickstart.md).

**Traceability**: T-060-B1 → T008–T009. T-060-BT1 → T007. T-060-I1 → T002–T006 and T010–T012.

**Test order**: Write each story’s tests before changing its policy and confirm the new failing cases on the current baseline. Existing behavior may already satisfy individual assertions.

## Phase 1 — Setup

- [X] T001 Run the current Laravel suite, build the SPA and check Nginx syntax using the baseline commands in `specs/002-us-060-transport-security/quickstart.md`.

## Phase 2 — Shared proxy verification

- [X] T002 Create a loopback-only test overlay in `tools/us060/compose.test.yaml` for isolated static HTTP and HTTPS Nginx instances using the shipped templates and snippets. Provide listener wiring, temporary certificate material, a matching hostname and a client trust file. Keep all header and cache policy directives in the shipped configuration. Preserve the existing local HTTP Vite instance.
- [X] T003 Create `tools/us060/check-headers.sh` to start and clean up the HTTPS fixture, read response status and headers for Vite HTTP, static HTTP and static HTTPS, and fail on a failed assertion. Keep TLS verification enabled and ensure cleanup only affects resources created by the check.

## Phase 3 — User story 1: Transport and page protection (P1)

**Independent test**: Fetch static HTML, a client-side deep link and a representative error over real HTTPS. Compare those responses with static HTTP and the Vite HTTP origin.

- [X] T004 [US1] Add transport checks in `tools/us060/check-headers.sh` for one-year HSTS with subdomains on HTTPS success and errors, its absence over both local HTTP modes, and the documented CSP, framing, MIME, referrer and permissions policies on static HTML over HTTP and HTTPS. Check a local Vite module request.
- [X] T005 [US1] Scope HSTS to a verified production-like HTTPS boundary in `docker/nginx/templates/default.conf.template`. Reuse the project’s TLS termination model and keep the static asset mode independent of transport. Connect the controlled fixture in `tools/us060/compose.test.yaml` to the shipped HTTPS policy. Keep response-header and cache-policy directives out of the test overlay.
- [X] T006 [US1] Configure the approved browser policies and merge inherited security headers in `docker/nginx/templates/default.conf.template` and `docker/nginx/snippets/spa-static.conf`. Preserve location-specific cache headers and verify that the static SPA loads with the enforced policy.

## Phase 4 — User story 2: Keep sensitive data out of caches (P1)

**Independent test**: Exercise representative Laravel routes in the feature suite using the existing SQLite isolation. Test session, auth and availability responses plus unaffected controls.

- [X] T007 [P] [US2] Add `backend/tests/Feature/Api/ResponseCachePolicyTest.php` with synthetic session routes, documented auth routes, availability reads under both catalogue access modes, and unrelated public responses. Cover success, early JSON errors and a rendered guard error. Assert no-store for affected responses, preserve their contract, and verify the existing settings response.
- [X] T008 [US2] Add a reusable policy in `backend/app/Support/Http/Middleware/PreventResponseCaching.php` that enforces no-store for session routes, documented auth responses and explicitly marked availability reads. Preserve status, body and problem media type.
- [X] T009 [US2] Wire the policy and availability marker in `backend/bootstrap/app.php` through the existing API and access group structure. Run the response wrapper early enough to cover matched-route validation and guard failures, then run `backend/tests/Feature/Api/ResponseCachePolicyTest.php`.

## Phase 5 — User story 3: Cache hashed assets (P2)

**Independent test**: Build and fetch a real hashed asset over HTTPS. Compare its cache policy with the HTML fallback and a missing asset, then verify a changed asset receives a different URL.

- [X] T010 [US3] Add static asset checks in `tools/us060/check-headers.sh` for one-year immutable caching on a successful hashed asset, preserved HSTS, revalidatable SPA HTML and a 404 without immutable caching for a missing asset. Run these checks on the baseline before T005 and T006. Record which existing cache assertions pass and which new security assertions fail.
- [X] T011 [US3] Preserve the existing immutable asset and HTML revalidation rules in `docker/nginx/snippets/spa-static.conf` when integrating shared headers. Adjust the location rules only if the contract checks expose a gap.
- [X] T012 [US3] Document and verify the changed-asset URL check with a disposable frontend input in `specs/002-us-060-transport-security/quickstart.md`. Restore the original build inputs and leave the working build usable.

## Final phase — Integrated verification

- [X] T013 Run the full Laravel suite, Vite build, Nginx syntax check and all three proxy modes through `tools/us060/check-headers.sh`. Record executed outcomes in `specs/002-us-060-transport-security/quickstart.md` for product acceptance.

## Dependencies and execution order

- T001 establishes the baseline. T002–T003 enable the proxy tests.
- Complete T004 and T010 and record both baselines before starting T005–T006. T007 can run alongside US1 because it works in separate Laravel test files and needs no TLS fixture. Complete T008 before T009.
- Start T010 once the proxy harness is ready. Run it after T004 and before T005–T006 because the two test tasks share a script and must see the baseline Nginx configuration. T011 follows T006 and T010 because the Nginx cache rules share header inheritance with the security policy. T012 follows a working static build.
- T013 follows all three stories.

## Parallel execution examples

- While the first proxy checks are being written, develop the synthetic Laravel fixtures in T007.
- After T007 proves the failing API cases, implement the Laravel policy while a separate workstream verifies the Nginx HTTPS fixture.
- Keep edits to the shared proxy script and static Nginx snippet sequential.

## Implementation strategy

Validate HTTPS transport and protected API caching as separate increments. Integrate asset caching after shared header inheritance is verified. All three increments are required for the US-060 acceptance review.
