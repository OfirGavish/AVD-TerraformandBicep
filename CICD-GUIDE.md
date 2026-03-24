# CI/CD Setup Guide

This guide explains how to configure CI/CD pipelines for automated AVD deployments.

## GitHub Actions

### Prerequisites

- GitHub repository
- Azure subscription
- Service Principal for authentication

### 1. Create Service Principal

```bash
# Create service principal
az ad sp create-for-rbac \
  --name "sp-avd-github-actions" \
  --role contributor \
  --scopes /subscriptions/<subscription-id> \
  --sdk-auth

# For OIDC (recommended)
az ad sp create-for-rbac \
  --name "sp-avd-github-actions" \
  --role contributor \
  --scopes /subscriptions/<subscription-id>
```

### 2. Configure GitHub Secrets

Navigate to repository Settings → Secrets and variables → Actions

Add the following secrets:

**For OIDC Authentication (Recommended):**
- `AZURE_CLIENT_ID`: Application (client) ID
- `AZURE_TENANT_ID`: Directory (tenant) ID
- `AZURE_SUBSCRIPTION_ID`: Subscription ID

**Additional Secrets:**
- `VM_ADMIN_PASSWORD`: Session host admin password
- `DOMAIN_JOIN_PASSWORD`: Domain join password

### 3. Configure OIDC Federated Credentials

```bash
# Get app object ID
APP_ID=$(az ad sp show --id <client-id> --query appId -o tsv)

# Create federated credential
az ad app federated-credential create \
  --id $APP_ID \
  --parameters '{
    "name": "GitHub-Actions-AVD",
    "issuer": "https://token.actions.githubusercontent.com",
    "subject": "repo:<org>/<repo>:ref:refs/heads/main",
    "audiences": ["api://AzureADTokenExchange"]
  }'
```

### 4. Workflow Files

#### Bicep Workflow

File: `.github/workflows/bicep-deploy.yml`

Triggers:
- Push to main branch (bicep/** path)
- Pull requests (bicep/** path)
- Manual workflow dispatch

Stages:
1. **Validate**: Syntax and deployment validation
2. **Preview**: What-if analysis (PRs only)
3. **Deploy**: Deploy to Azure (main branch)

#### Terraform Workflow

File: `.github/workflows/terraform-deploy.yml`

Triggers:
- Push to main branch (terraform/** path)
- Pull requests (terraform/** path)
- Manual workflow dispatch

Stages:
1. **Validate**: Format check and validation
2. **Plan**: Generate Terraform plan
3. **Apply**: Apply infrastructure changes

### 5. Environment Protection

Configure environments in GitHub:

1. Go to Settings → Environments
2. Create environments: `dev`, `test`, `prod`
3. Add protection rules:
   - Required reviewers
   - Wait timer
   - Deployment branches

### 6. Trigger Deployment

**Automatic:**
```bash
git add .
git commit -m "Update AVD configuration"
git push origin main
```

**Manual:**
1. Go to Actions tab
2. Select workflow
3. Click "Run workflow"
4. Select environment and options

---

## Azure DevOps

### Prerequisites

- Azure DevOps organization and project
- Azure subscription
- Service Connection

### 1. Create Service Connection

1. Navigate to Project Settings → Service connections
2. Click "New service connection"
3. Select "Azure Resource Manager"
4. Choose authentication method:
   - **Service Principal (automatic)** - Recommended
   - Service Principal (manual)
   - Managed Identity
5. Select subscription and resource group (optional)
6. Name: `Azure-ServiceConnection`
7. Grant access to all pipelines (or specific ones)

### 2. Create Variable Group

1. Navigate to Pipelines → Library
2. Click "+ Variable group"
3. Name: `AVD-Secrets`
4. Add variables:
   - `VM_ADMIN_PASSWORD` (mark as secret)
   - `DOMAIN_JOIN_PASSWORD` (mark as secret)
5. Save

### 3. Link to Key Vault (Optional)

1. In variable group, toggle "Link secrets from Azure Key Vault"
2. Select Azure subscription
3. Select Key Vault
4. Add secrets:
   - `vm-admin-password`
   - `domain-join-password`

### 4. Import Pipeline

#### Option A: YAML Pipeline

1. Navigate to Pipelines → Pipelines
2. Click "New pipeline"
3. Select "Azure Repos Git" (or GitHub)
4. Select your repository
5. Select "Existing Azure Pipelines YAML file"
6. Choose:
   - `pipelines/azure-pipelines-bicep.yml` OR
   - `pipelines/azure-pipelines-terraform.yml`
7. Review and run

#### Option B: Classic Editor

1. Navigate to Pipelines → Pipelines
2. Click "New pipeline" → "Use the classic editor"
3. Select repository source
4. Choose "YAML" template
5. Browse and select pipeline file
6. Save and queue

### 5. Pipeline Configuration

Update pipeline variables:

```yaml
variables:
  - name: serviceConnection
    value: 'Azure-ServiceConnection'  # Your service connection name
  - name: azureLocation
    value: 'eastus'                   # Your preferred region
```

### 6. Pipeline Features

#### Bicep Pipeline

- **Validate stage**: Build and validate templates
- **Preview stage**: What-if analysis (PR only)
- **Deploy stage**: Deploy to Azure (main branch)

#### Terraform Pipeline

- **Validate stage**: Format check and validation
- **Plan stage**: Generate and publish plan
- **Apply stage**: Apply infrastructure

### 7. Run Pipeline

**Automatic:**
- Commit to main branch (triggers pipeline)
- Create pull request (triggers validation)

**Manual:**
1. Navigate to Pipelines
2. Select pipeline
3. Click "Run pipeline"
4. Select branch and parameters
5. Click "Run"

### 8. Approvals and Checks

Configure environment approvals:

1. Navigate to Pipelines → Environments
2. Create environment: `dev`, `test`, `prod`
3. Click environment → "..." → Approvals and checks
4. Add:
   - **Approvals**: Require approval before deployment
   - **Branch control**: Restrict deployment branch
   - **Business hours**: Deploy only during business hours
   - **Required template**: Ensure pipeline uses approved template

---

## Best Practices

### Security

1. **Never commit secrets** to version control
2. **Use managed identities** when possible
3. **Rotate service principal credentials** regularly
4. **Limit service principal permissions** to minimum required
5. **Use environment-specific secrets**
6. **Enable audit logging** for all deployments

### Pipeline Design

1. **Separate validation from deployment**
2. **Use what-if/plan before apply**
3. **Implement proper error handling**
4. **Add deployment gates** for production
5. **Use artifacts** to pass data between jobs
6. **Tag releases** for rollback capability

### Testing

1. **Deploy to dev first**
2. **Automate validation tests**
3. **Use separate state/subscriptions** per environment
4. **Test rollback procedures**
5. **Monitor deployment metrics**

### Notifications

#### GitHub Actions

Add notification step:

```yaml
- name: Notify on Failure
  if: failure()
  uses: 8398a7/action-slack@v3
  with:
    status: ${{ job.status }}
    webhook_url: ${{ secrets.SLACK_WEBHOOK }}
```

#### Azure DevOps

1. Navigate to Project Settings → Notifications
2. Create subscription
3. Configure:
   - Event: Build completed / failed
   - Filters: Select pipeline
   - Delivery: Email, Teams, Slack

---

## Monitoring Deployments

### GitHub Actions

View deployment history:
1. Go to Actions tab
2. Select workflow run
3. View logs and artifacts

### Azure DevOps

View deployment history:
1. Navigate to Pipelines → Pipelines
2. Select pipeline
3. View runs and logs

### Azure Portal

Monitor deployed resources:
```bash
# Get resource group from outputs
RG_NAME=$(terraform output -raw resource_group_name)

# View deployment history
az deployment group list --resource-group $RG_NAME --output table

# View activity log
az monitor activity-log list --resource-group $RG_NAME
```

---

## Troubleshooting

### Issue: Authentication Failures

**GitHub Actions:**
- Verify secrets are set correctly
- Check service principal has not expired
- Verify OIDC configuration

**Azure DevOps:**
- Verify service connection is authorized
- Check service principal permissions
- Refresh service connection

### Issue: Pipeline Fails on What-If/Plan

**Solution:**
- Check subscription permissions
- Verify resource providers are registered
- Review template/configuration syntax

### Issue: Deployment Timeout

**Solution:**
- Increase pipeline timeout
- Check Azure region capacity
- Review resource dependencies

### Issue: State Lock (Terraform)

**Solution:**
```bash
# Force unlock (use with caution)
terraform force-unlock <lock-id>
```

---

## Example: Complete Setup

### 1. Fork/Clone Repository

```bash
git clone https://github.com/your-org/AVD-TerraformandBicep.git
cd AVD-TerraformandBicep
```

### 2. Configure Secrets (GitHub)

```bash
# Create service principal
SP=$(az ad sp create-for-rbac --name sp-avd-github --role contributor --scopes /subscriptions/<sub-id> --sdk-auth)

# Add secrets via GitHub CLI
gh secret set AZURE_CLIENT_ID -b $(echo $SP | jq -r '.clientId')
gh secret set AZURE_TENANT_ID -b $(echo $SP | jq -r '.tenantId')
gh secret set AZURE_SUBSCRIPTION_ID -b $(echo $SP | jq -r '.subscriptionId')
gh secret set VM_ADMIN_PASSWORD -b "YourSecurePassword"
gh secret set DOMAIN_JOIN_PASSWORD -b "YourDomainPassword"
```

### 3. Push to Trigger Pipeline

```bash
git add .
git commit -m "Initial AVD setup"
git push origin main
```

### 4. Monitor Deployment

- **GitHub**: Actions tab
- **Azure**: Portal → Resource groups

---

## Next Steps

- Configure auto-scaling rules
- Set up disaster recovery
- Implement blue-green deployments
- Add infrastructure testing
- Configure compliance scanning
