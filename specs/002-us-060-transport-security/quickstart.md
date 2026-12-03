# Quickstart: Verify US-060 after implementation

Run commands from the repository root. Use the repository’s existing Compose startup documented in the [README](../../README.md) or the saved Cloud startup instructions.

```bash
docker compose exec -T app php artisan test
docker compose exec -T vite npm run build
docker compose exec -T nginx nginx -t
bash tools/us060/check-headers.sh "$HTTP_ORIGIN"
```

Set `HTTP_ORIGIN` to the running Vite-mode Nginx origin before running the script. The script needs Bash, curl and OpenSSL. It starts a disposable static Nginx container on loopback using the shipped templates, checks HTTP and certificate-validated HTTPS, then removes the test container.

## Local HTTP

```bash
curl -fsS -D - -o /dev/null "$HTTP_ORIGIN/"
curl -fsS -D - -o /dev/null "$HTTP_ORIGIN/api/v1/storefront/settings"
```

Expect the SPA and settings responses to succeed, HSTS to be absent, and settings to keep no-store. Load the SPA in Vite mode and verify that its module requests still succeed. Laravel feature tests cover the synthetic route groups, including known-route errors and public availability.

## Static HTTP

Use the documented static serving mode on a local HTTP instance. Set `STATIC_HTTP_ORIGIN` to that instance, then request the root and a client-side deep link. Both responses must carry the static HTML CSP and omit HSTS.

```bash
curl -fsS -D - -o /dev/null "$STATIC_HTTP_ORIGIN/"
curl -fsS -D - -o /dev/null "$STATIC_HTTP_ORIGIN/client-route"
```

## Production-like HTTPS

Serve the static build through the TLS boundary specified by the implementation using the shipped Nginx template and snippets. The test overlay supplies listener wiring and certificates only. All response-header directives under test come from the shipped configuration. Set `HTTPS_ORIGIN` to the HTTPS origin and `TLS_CA_FILE` to the trusted fixture certificate or CA. Use a certificate matching the validation hostname.

When Nginx terminates deployment TLS, mount a listener configuration under `/etc/nginx/tls/*.conf` inside its server block and provide the certificate and key through deployment mounts. When an upstream load balancer terminates TLS and talks HTTP to Nginx, set HSTS at that load balancer. Set `NGINX_IMAGE_ORIGIN` to the approved HTTPS image-storage origin when one is in use.

```bash
curl --cacert "$TLS_CA_FILE" -fsS -D - -o /dev/null "$HTTPS_ORIGIN/"
curl --cacert "$TLS_CA_FILE" -sS -D - -o /dev/null "$HTTPS_ORIGIN/assets/missing.js"
curl --cacert "$TLS_CA_FILE" -fsS -D - -o /dev/null "$HTTPS_ORIGIN$BUILT_ASSET_PATH"
```

Set `BUILT_ASSET_PATH` to a hashed path referenced by the built HTML. Verify the [contract](contracts/response-headers.md) for the HTML, the successful asset and the missing asset. Check a SPA deep link and representative API errors over HTTPS. Confirm the static SPA loads under CSP. Rebuild with a modified asset to verify that its public URL changes.

## Implementation verification

Verified in the Cloud development stack on 2026-12-03.

- Baseline — 143 Laravel tests passed. The new cache-policy test exposed six failing cases. The proxy baseline already preserved HTML revalidation and hashed asset caching and lacked the new security headers.
- Laravel — 151 tests and 587 assertions passed, including eight cache-policy checks. Pint passed for the three PHP files changed.
- Nginx and Vite — Syntax validation and the frontend build passed. The proxy check passed on Vite HTTP, static HTTP and certificate-validated static HTTPS. It checked HTML and deep links, HTTPS API responses and errors, hashed assets, and cache exclusion for missing and unhashed assets.
- Browser — Chromium rendered the static SPA with its stylesheet and a successful Laravel health request under CSP.
- Asset versioning — A build in a disposable copy produced a different JavaScript URL after a source change. The normal application sources and build remained available.
