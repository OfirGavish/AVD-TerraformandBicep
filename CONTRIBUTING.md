# Contributing to AVD Infrastructure as Code

Thank you for your interest in contributing! This project provides Bicep and Terraform templates for deploying Azure Virtual Desktop with Entra Join.

## How to Contribute

### Reporting Issues

- Use [GitHub Issues](../../issues) to report bugs or request features
- Include your deployment method (Bicep/Terraform/azd), Azure region, and error messages
- Do **not** include secrets, tokens, passwords, or subscription IDs in issues

### Pull Requests

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/my-improvement`)
3. Make your changes
4. Test your changes with `az bicep build` or `terraform validate`
5. Commit with a descriptive message (`git commit -m 'Add scaling configuration option'`)
6. Push to your branch (`git push origin feature/my-improvement`)
7. Open a Pull Request

### Code Guidelines

- **Bicep**: Follow the [Bicep best practices](https://learn.microsoft.com/azure/azure-resource-manager/bicep/best-practices)
- **Terraform**: Follow the [HashiCorp style conventions](https://developer.hashicorp.com/terraform/language/syntax/style)
- Use descriptive parameter/variable names with `@description` decorators
- Mark sensitive parameters with `@secure()` in Bicep or `sensitive = true` in Terraform
- Never commit secrets, tokens, passwords, or real subscription/tenant IDs
- Add validation rules for new parameters where appropriate

### Testing

Before submitting a PR, verify:

```powershell
# Bicep
az bicep build --file bicep/main.bicep
az deployment sub what-if --location <region> --template-file bicep/main.bicep --parameters bicep/main.bicepparam

# Terraform
cd terraform
terraform init
terraform validate
terraform plan
```

## Code of Conduct

Be respectful and constructive in all interactions. We are committed to providing a welcoming and inclusive experience for everyone.
