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

SHOP_DOMAIN="${SHOP_DOMAIN:-some-shop.myshopify.com}"
SHOPIFY_API_VERSION="${SHOPIFY_API_VERSION:-2026-01}"
WEBHOOK_ID="$(uuidgen | tr '[:upper:]' '[:lower:]')"

BODY='{
  "id": 820982911946154508,
  "admin_graphql_api_id": "gid://shopify/Order/820982911946154508",
  "app_id": null,
  "buyer_accepts_marketing": true,
  "cancel_reason": "customer",
  "cancelled_at": "2021-12-31T19:00:00-05:00",
  "closed_at": null,
  "contact_email": "jon@example.com",
  "created_at": "2021-12-31T19:00:00-05:00",
  "currency": "USD",
  "current_subtotal_price": "414.95",
  "current_total_price": "414.95",
  "financial_status": "paid",
  "fulfillment_status": "fulfilled",
  "email": "jon@example.com",
  "line_items": [
    {
      "id": 866550311766439020,
      "product_id": 632910392,
      "variant_id": 808950810,
      "title": "Example T-Shirt",
      "quantity": 1,
      "price": "199.00"
    }
  ],
  "customer": {
    "id": 115310627314723954,
    "email": "jon@example.com",
    "first_name": "Jon",
    "last_name": "Doe"
  }
}'

SIGNATURE="$(
  printf '%s' "$BODY" |
    openssl dgst -sha256 -hmac "$SHOPIFY_APP_SECRET" -binary |
    openssl base64 -A
)"

echo "Response:"
curl --silent --show-error \
  --request POST "$WEBHOOK_URL" \
  --header "Content-Type: application/json" \
  --header "Accept: application/json" \
  --header "X-Shopify-Topic: orders/fulfilled" \
  --header "X-Shopify-Shop-Domain: $SHOP_DOMAIN" \
  --header "X-Shopify-API-Version: $SHOPIFY_API_VERSION" \
  --header "X-Shopify-Hmac-Sha256: $SIGNATURE" \
  --header "X-Shopify-Webhook-Id: $WEBHOOK_ID" \
  --data-binary "$BODY" \
  --write-out $'\nHTTP status: %{http_code}\n'
