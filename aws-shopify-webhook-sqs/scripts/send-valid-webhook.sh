#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${WEBHOOK_URL:-}" ]]; then
  echo "WEBHOOK_URL is required" >&2
  exit 1
fi

if [[ -z "${SHOPIFY_APP_SECRET:-}" ]]; then
  echo "SHOPIFY_APP_SECRET is required" >&2
  exit 1
fi

BODY='{"id":123,"name":"#1001","fulfillment_status":"fulfilled"}'

SIGNATURE="$(
  printf '%s' "$BODY" |
    openssl dgst -sha256 -hmac "$SHOPIFY_APP_SECRET" -binary |
    openssl base64 -A
)"

echo "Response:"
curl --silent --show-error \
  --request POST "$WEBHOOK_URL" \
  --header "Content-Type: application/json" \
  --header "X-Shopify-Hmac-Sha256: $SIGNATURE" \
  --data-binary "$BODY" \
  --write-out $'\nHTTP status: %{http_code}\n'
