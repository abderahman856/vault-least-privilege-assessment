# Vault Least-Privilege Policy Assessment

## Objective

Configure a Vault policy that allows read-only access to one specific secret (`secret/demo-a`) while denying access to other secrets and ACL policy administration.

## Environment

- Vault version: 2.2.2
- Secrets engine: KV v2
- Mount: `secret/`
- Test paths: `secret/demo-a` and `secret/demo-b`

## Policy

The `demo-a-reader` policy grants read access only to `demo-a`.

```hcl
path "secret/data/demo-a" {
  capabilities = ["read"]
}
```

The KV v2 API path includes `/data/`, even though the CLI command uses `secret/demo-a`.

## Verification Results

### Secret permissions

- Read `demo-a`: Allowed (HTTP 200)
- Read `demo-b`: Denied (HTTP 403)
- Update `demo-a`: Denied (HTTP 403)
- Update `demo-b`: Denied (HTTP 403)
- Create `demo-a` before it existed: Denied (HTTP 403)
- Create `demo-b` before it existed: Denied (HTTP 403)

### ACL administration

- List ACL policies: Denied (HTTP 403)
- Read existing ACL policy: Denied (HTTP 403)
- Create ACL policy: Denied (HTTP 403)
- Update ACL policy: Denied (HTTP 403)
- Delete ACL policy: Denied (HTTP 403)

## Key Findings

1. The restricted token has only the `demo-a-reader` policy assigned.
2. It has no default, root, or identity policies.
3. Read access is limited to the exact `secret/data/demo-a` path.
4. The token cannot create or update secrets.
5. The token cannot read or modify ACL policies.
6. KV v2 uses `/data/` in its API and policy paths.
7. The `update` capability does not automatically grant permission to create a new secret.

## Files

- `demo-a-reader.hcl`: Restricted Vault policy.
- `verify.sh`: Repeatable permission verification script.
- `evidence/`: Verification output and creation-denial evidence.

## Result

All required permission checks passed. The restricted token can read only `demo-a` and is denied access to the other tested operations.
