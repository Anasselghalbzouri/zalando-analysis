#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
http_origin=${1:-http://127.0.0.1:8080}
export COMPOSE_FILE="${COMPOSE_FILE:-compose.yaml}:tools/us060/compose.test.yaml"
export US060_TEMP_DIR
US060_TEMP_DIR=$(mktemp -d)
container=
cleanup() {
    if [[ -n "$container" ]]; then
        docker rm -f "$container" >/dev/null 2>&1 || true
    fi
    rm -rf -- "$US060_TEMP_DIR"
}
trap cleanup EXIT

US060_TLS_DIR="$US060_TEMP_DIR/tls"
mkdir "$US060_TLS_DIR" "$US060_TEMP_DIR/spa"
cp -R frontend/dist/. "$US060_TEMP_DIR/spa/"
printf "Unhashed fixture\n" > "$US060_TEMP_DIR/spa/assets/fixture.txt"
chmod -R a+rX "$US060_TEMP_DIR/spa"

openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=localhost \
    -addext subjectAltName=DNS:localhost -keyout "$US060_TLS_DIR/localhost.key" \
    -out "$US060_TLS_DIR/localhost.crt" 2>/dev/null
cat > "$US060_TLS_DIR/listener.conf" <<'TLS'
listen 443 ssl;
ssl_certificate /etc/nginx/tls/localhost.crt;
ssl_certificate_key /etc/nginx/tls/localhost.key;
TLS

container=$(docker compose run --no-deps --rm --detach \
    --publish 127.0.0.1::80 --publish 127.0.0.1::443 us060-static)
static_origin="http://$(docker port "$container" 80/tcp)"
https_port=$(docker port "$container" 443/tcp)
https_origin="https://localhost:${https_port##*:}"
curl_opts=(--noproxy '*' --silent --show-error --max-time 5 --cacert "$US060_TLS_DIR/localhost.crt")
headers="$US060_TLS_DIR/headers"
body="$US060_TLS_DIR/body"
failed=0

request() {
    local expected=$1 url=$2 actual
    if ! actual=$(curl "${curl_opts[@]}" -D "$headers" -o "$body" -w '%{http_code}' "$url"); then
        docker logs "$container" >&2
        exit 1
    fi
    if [[ "$actual" != "$expected" ]]; then
        printf 'FAIL %s returned %s (expected %s)\n' "$url" "$actual" "$expected" >&2
        failed=1
    fi
}

expect() {
    if ! grep -Eiq "$1" < <(tr -d '\r' < "$headers"); then
        printf 'FAIL %s missing %s\n' "$2" "$1" >&2
        failed=1
    fi
}

omit() {
    if grep -Eiq "$1" < <(tr -d '\r' < "$headers"); then
        printf 'FAIL %s unexpectedly has %s\n' "$2" "$1" >&2
        failed=1
    fi
}

check_static_html() {
    local origin=$1
    expect "^Content-Security-Policy: .*default-src 'self'.*script-src 'self'.*style-src 'self'.*img-src 'self' https://images\.example\.test.*frame-ancestors 'none'" "$origin"
    expect '^X-Frame-Options: DENY$' "$origin"
    expect '^X-Content-Type-Options: nosniff$' "$origin"
    expect '^Referrer-Policy: strict-origin-when-cross-origin$' "$origin"
    expect '^Permissions-Policy: .*camera=\(\).*microphone=\(\)' "$origin"
    expect '^Cache-Control: no-cache$' "$origin"
}

hsts='^Strict-Transport-Security: max-age=31536000; includeSubDomains$'
immutable='^Cache-Control: public, max-age=31536000, immutable$'
curl "${curl_opts[@]}" --retry 8 --retry-connrefused --fail "$static_origin/" -o /dev/null

request 200 "$http_origin/"
omit '^Strict-Transport-Security:' 'Vite HTML'
request 200 "$http_origin/src/main.jsx"
expect '^Content-Type: .*javascript' 'Vite entry module'

for path in / /client-route; do
    request 200 "$static_origin$path"
    omit '^Strict-Transport-Security:' "static HTTP $path"
    check_static_html "static HTTP $path"
    request 200 "$https_origin$path"
    expect "$hsts" "static HTTPS $path"
    check_static_html "static HTTPS $path"
done

asset=$(grep -oE '/assets/[[:alnum:]_.-]+-[[:alnum:]_-]+\.js' "$body" | sed -n '1p')
if [[ -z "$asset" ]]; then
    printf 'FAIL: no hashed JavaScript asset in static HTML\n' >&2
    exit 1
fi
request 200 "$https_origin$asset"
expect "$hsts" 'HTTPS built asset'
expect "$immutable" 'HTTPS built asset'
request 200 "$https_origin/assets/fixture.txt"
omit '^Cache-Control: .*immutable' 'HTTPS unhashed asset'
request 404 "$https_origin/assets/missing.js"
expect "$hsts" 'HTTPS missing asset'
omit '^Cache-Control: .*immutable' 'HTTPS missing asset'

request 200 "$https_origin/api/v1/storefront/settings"
expect "$hsts" 'HTTPS settings'
expect '^Cache-Control: .*no-store' 'HTTPS settings'
request 404 "$https_origin/api/v1/_us060_missing"
expect "$hsts" 'HTTPS API error'
expect '^Content-Type: application/problem\+json' 'HTTPS API error'

if (( failed == 0 )); then
    printf 'Header checks passed in Vite HTTP, static HTTP and static HTTPS.\n'
fi
exit "$failed"
