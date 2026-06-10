# Incident Response Runbook (Template)

## 1. Scope
- Workload: Contoso Web on Azure App Service
- Severity levels: Sev1 (critical), Sev2 (high), Sev3 (medium), Sev4 (low)

## 2. Detection Sources
- Azure Monitor alerts
- Application Insights failures/performance anomalies
- Microsoft Sentinel incidents (if connected)
- Azure Activity Logs

## 3. Initial Triage
1. Confirm incident and severity.
2. Capture timestamp, scope, and impacted services.
3. Assign incident commander and communications owner.

## 4. Containment
1. Restrict ingress using App Service access restrictions.
2. Revoke risky credentials and rotate impacted secrets in Key Vault.
3. Block malicious IPs at edge controls (WAF/Front Door/App Gateway if enabled).

## 5. Eradication and Recovery
1. Patch or redeploy affected infrastructure via Bicep.
2. Redeploy application package from trusted pipeline.
3. Validate service health endpoint and business transaction checks.

## 6. Evidence and Reporting
- Export incident and activity logs.
- Record timeline, impact, root cause, and remediation.
- Link artifacts in evidence register.

## 7. Post-Incident Actions
- Run post-incident review within 5 business days.
- Update detection rules and runbook steps.
