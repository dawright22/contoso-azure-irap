# IRAP-Aligned Control Matrix (Starter)

This matrix is a working baseline. It is not an IRAP certification artifact by itself.

| Control domain | Control objective | Implementation in this repo | Evidence artifact | Status |
|---|---|---|---|---|
| IAM | Workload uses federated auth and managed identity | GitHub OIDC in workflow; system-assigned managed identity in Bicep | `.github/workflows/deploy.yml`, `infra/main.bicep` | Implemented |
| Network/Gateway | Harden ingress and reduce attack surface | App-level IP restriction support and diagnostics baseline | `infra/main.bicep` | Partial |
| Cryptography | TLS and secret controls in place | HTTPS-only, TLS 1.2, Key Vault RBAC baseline | `infra/main.bicep` | Partial |
| Logging/Monitoring | Centralized security/ops telemetry | Log Analytics, App Insights, diagnostic settings | `infra/main.bicep` | Implemented |
| Governance | Guardrails continuously enforced | Policy initiative artifacts + assignment script | `policy/*`, `scripts/assign-policy.ps1` | Partial |
| Vulnerability Mgmt | IaC scanned before deploy | Checkov and bicep validation in workflow | `.github/workflows/deploy.yml` | Implemented |
| Incident Response | Operational response documented | IR runbook template | `docs/compliance/incident-response-runbook.md` | Partial |
| BCDR | Recovery objectives and procedures documented | BCDR runbook template | `docs/compliance/bcdr-runbook.md` | Partial |
