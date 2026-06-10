# BCDR Runbook (Template)

## 1. Recovery Objectives
- Target RTO: 4 hours (adjust to business requirement)
- Target RPO: 1 hour (adjust based on data profile)

## 2. Backup and Restore Baseline
1. Confirm App Service backup strategy and retention.
2. Confirm configuration backups (Bicep, pipeline, policy artifacts in Git).
3. Confirm operational evidence export cadence.

## 3. Failure Scenarios
- Application deployment failure
- Regional platform issue
- Compromise requiring infrastructure rebuild

## 4. Recovery Procedure
1. Recreate infrastructure from `infra/main.bicep`.
2. Restore application package from trusted artifact/repo.
3. Reapply policy initiative assignment.
4. Validate app URL and health endpoint.

## 5. Validation Checklist
- Health endpoint success
- Critical transaction success
- Monitoring and alerts restored
- Access controls and policy compliance restored

## 6. Test Cadence
- Quarterly restore drill
- Annual disaster simulation
