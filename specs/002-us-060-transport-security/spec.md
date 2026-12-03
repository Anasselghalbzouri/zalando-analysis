# Feature Specification: US-060 Transport security and caching headers

**Feature Branch**: `feature/002-us-060-transport-security`

**Created**: 2026-12-03

**Status**: Draft

**Input**: Sprint 0 story US-060 from the project’s Spec Kit workflow.

## Traceability

- [US-060 and its acceptance criteria](../../docs/phase-06/04-user-stories.md#us-060--transport-security-and-caching-headers), Sprint 0, Must, depends on US-057.
- [Acceptance criteria](../../docs/requirements/acceptance-criteria.md): AC-NFR-SEC-03-1, AC-NFR-SEC-04-1, AC-NFR-CACHE-01-1.
- [Technical tasks](../../docs/phase-06/05-technical-tasks.md#us-060): T-060-B1, T-060-BT1, T-060-I1.
- [Authentication design, §7](../../docs/architecture/authentication-design.md#7-transport-and-browser-hardening-set-at-nginx) and [API contracts, §1](../../docs/architecture/api/api-contracts.md).

## User Scenarios & Testing

### User Story 1 — Protect navigation and storefront pages (P1)

A visitor can load the storefront over a protected connection with browser controls that restrict framing and content sources. This protects every visit.

**Independent test**: Compare production-like HTTPS responses and local HTTP responses, including an error and an HTML page. Verify static HTML over both HTTPS and the documented local HTTP static mode.

1. **Given** production-like HTTPS, **when** any response is served, including a representative error, **then** the browser receives a one-year HSTS policy that includes subdomains.
2. **Given** local HTTP development, **when** a page is served, **then** the response omits HSTS.
3. **Given** static serving mode over HTTP or HTTPS, **when** a storefront HTML page is served, **then** it carries a CSP that forbids embedding and limits content sources according to the authentication design.

### User Story 2 — Keep session data and availability out of caches (P1)

A member’s session-bound data and current product availability are fetched fresh. This protects private data and avoids stale stock information.

**Independent test**: Verify response headers across the affected route groups using implemented routes or test-only representative routes.

1. **Given** a session-bound API response, including cart and account responses, **when** it is served, **then** it carries `Cache-Control: no-store`.
2. **Given** a response containing live availability, **when** it is served under either catalogue access mode, **then** it carries `Cache-Control: no-store`.

### User Story 3 — Reuse unchanged static assets (P2)

A returning visitor can reuse built assets while receiving updated assets after a release.

**Independent test**: Request an asset from a production-like build and compare its public filename with a build in which its content changed.

1. **Given** a content-hashed built asset, **when** it is served in production-like mode, **then** its response can be cached for one year and is marked immutable.
2. **Given** a change to that asset’s content, **when** a new build is published, **then** the changed asset has a new content-hashed URL.

### Edge Cases

- Error responses in production-like HTTPS retain the transport policy.
- The application HTML and development assets are outside the one-year immutable cache policy.
- An otherwise public catalogue response carrying availability follows the stricter no-store policy.

## Requirements

### Functional Requirements

- **FR-001**: Every production-like HTTPS response MUST carry a one-year HSTS policy including subdomains. Local HTTP MUST omit HSTS. (NFR-SEC-04)
- **FR-002**: Static storefront HTML over HTTP or HTTPS MUST prevent framing and enforce the approved CSP for same-origin scripts and styles and approved image origins. Browser responses MUST apply the MIME-sniffing, referrer and permissions restrictions described in the authentication design. (NFR-SEC-04)
- **FR-003**: Session-bound API responses and responses containing live availability MUST carry `Cache-Control: no-store`. (NFR-SEC-03)
- **FR-004**: Built, content-hashed assets MUST receive a one-year immutable cache policy. (NFR-CACHE-01)

## Success Criteria

### Measurable Outcomes

- **SC-001**: All tested production-like response classes carry the expected transport policy, and all tested local HTTP responses omit it. The tested production-like HTML cannot be framed.
- **SC-002**: All tested session-bound and availability response groups have a no-store directive, including catalogue availability under both access modes.
- **SC-003**: Every sampled hashed production asset receives the one-year immutable policy, and rebuilding a changed asset gives it a different URL.

## Assumptions

- The existing Docker environment supplies local development and a production-like serving mode.
- This story defines response policies. Future account, cart and catalogue routes can be represented by test-only fixtures until their stories are implemented.
- CSP follows the documented first-party and image-origin policy. Third-party analytics and consent origins are deferred until their tools are chosen.
