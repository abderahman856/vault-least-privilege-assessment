#!/bin/bash
set -euo pipefail

: "${VAULT_ADDR:=http://127.0.0.1:8200}"
: "${VAULT_TOKEN:?Set the restricted token first}"

TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT

check() {
  local name="$1"
  local expected="$2"
  shift 2

  local actual
  actual=$(curl -sS -o "$TMP" -w '%{http_code}' \
    -H "X-Vault-Token: $VAULT_TOKEN" \
    -H "Content-Type: application/json" \
    "$@")

  if [[ "$actual" == "$expected" ]]; then
    echo "PASS: $name (HTTP $actual)"
  else
    echo "FAIL: $name (expected HTTP $expected, got $actual)"
    exit 1
  fi
}

echo "=== SECRET PERMISSIONS ==="

check "Read demo-a" 200 \
  "$VAULT_ADDR/v1/secret/data/demo-a"

check "Read demo-b denied" 403 \
  "$VAULT_ADDR/v1/secret/data/demo-b"

BODY='{"data":{"value":"replacement"}}'

check "Update demo-a denied" 403 \
  -X POST -d "$BODY" \
  "$VAULT_ADDR/v1/secret/data/demo-a"

check "Update demo-b denied" 403 \
  -X POST -d "$BODY" \
  "$VAULT_ADDR/v1/secret/data/demo-b"

echo
echo "=== ACL ADMINISTRATION ==="

check "List ACL policies denied" 403 \
  -X LIST "$VAULT_ADDR/v1/sys/policies/acl"

check "Read existing ACL policy denied" 403 \
  "$VAULT_ADDR/v1/sys/policies/acl/assessment-existing"

POLICY='path "secret/data/test" { capabilities = ["read"] }'
POLICY_BODY=$(jq -n --arg policy "$POLICY" '{policy: $policy}')

check "Create ACL policy denied" 403 \
  -X POST -d "$POLICY_BODY" \
  "$VAULT_ADDR/v1/sys/policies/acl/assessment-new"

check "Update ACL policy denied" 403 \
  -X POST -d "$POLICY_BODY" \
  "$VAULT_ADDR/v1/sys/policies/acl/assessment-existing"

check "Delete ACL policy denied" 403 \
  -X DELETE \
  "$VAULT_ADDR/v1/sys/policies/acl/assessment-existing"

echo
echo "ALL CHECKS PASSED"
