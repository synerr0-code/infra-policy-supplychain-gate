#### `docs/threat-model.md`
```markdown
# Threat Model: Policy & Supply Chain Gate

## Assets Protected
- Cloud infrastructure state and data exposure boundaries (modeled here via S3 public access blocks, ACLs, and tagging).
- Container image integrity and provenance from source commit to runtime deployment.
- CI/CD credentials (eliminating long-lived AWS IAM access keys and static Cosign private keys).

## Threats & Mitigations

| Threat | Mitigation in This Repo |
| :--- | :--- |
| **Misconfigured public storage** | Dual-layer check: custom Conftest Rego rules (`no_public_s3.rego`) on the resolved Terraform plan JSON + Checkov static scanning. |
| **Untagged / unowned cloud resources** | Enforced via `required_tags.rego` checking `Environment`, `Owner`, and `Project` on planned resources. |
| **Static credential leakage** | GitHub Actions OIDC (`id-token: write`) assumes a short-lived IAM role (`AWS_TERRAFORM_PLAN_ROLE_ARN`) and signs images keylessly via Fulcio/Rekor. |
| **Tag mutability / bait-and-switch images** | `release-provenance.yml` captures and verifies the immutable `@sha256:...` digest, never trusting floating tags like `:latest`. |
| **Secret leakage in CI artifacts** | Workflows never upload raw binary `.tfplan` files or full unredacted state snapshots; only structured denial logs and sanitized outputs are uploaded on failure. |
| **Forked PR credential abuse** | `pull_request` workflows from forks cannot access repository secrets or mint privileged OIDC tokens; sensitive plan steps are guarded appropriately. |