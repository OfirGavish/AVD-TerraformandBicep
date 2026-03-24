# Security Policy

## Reporting a Vulnerability

If you discover a security vulnerability in this project, please report it responsibly:

1. **Do NOT** open a public GitHub issue for security vulnerabilities
2. Email the maintainer directly or use [GitHub's private vulnerability reporting](../../security/advisories/new)
3. Include a description of the vulnerability, steps to reproduce, and potential impact

We will acknowledge receipt within 48 hours and provide a timeline for a fix.

## Security Best Practices for Deployment

This project handles sensitive Azure infrastructure. Follow these guidelines:

### Secrets Management
- **Never** commit passwords, tokens, or keys to source control
- Use `readEnvironmentVariable()` in `.bicepparam` files or Azure Key Vault references
- Rotate the Host Pool registration token before each deployment
- Use strong, unique passwords (16+ characters) for VM admin accounts

### Network Security
- Storage accounts use private endpoints with `publicNetworkAccess: 'Disabled'`
- NSGs restrict inbound traffic to VirtualNetwork sources only
- Enable Azure Bastion for administrative access instead of public RDP

### Identity & Access
- Use Entra Join (no traditional AD domain join required)
- Apply least-privilege RBAC assignments via the `rbac.bicep` module
- Use OIDC federated credentials for CI/CD pipelines (no stored secrets)

### Monitoring
- Enable the monitoring module for Log Analytics and diagnostics
- Review AVD Insights workbook for session host health

## Supported Versions

| Version | Supported |
|---------|-----------|
| Latest  | Yes       |
