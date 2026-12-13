# Cloud Fortress Prime

## Scope & Status
- **Status:** Personal reference and lab build (not a live production cloud deployment).
- **Primary Track:** Core Terraform configurations and CI security checks (`Terraform Security Checks`) validating network/resource hardening and policy rules.
- **Reference Case Studies:** Subdirectories under `CaseStudies/` are standalone reference/triage designs rather than live deployed infrastructure.

[![Terraform Security Checks](https://github.com/Dwil1730/cloud-fortress-prime/actions/workflows/terraform-security.yml/badge.svg?branch=main)](https://github.com/Dwil1730/cloud-fortress-prime/actions/workflows/terraform-security.yml)

Infrastructure-as-Code (IaC) security patterns, Terraform environment structure, and cloud security triage workflows focused on network segmentation, least-privilege IAM, and automated policy checks.

## Security Architecture & IaC Guardrails
- **Automated IaC Scanning (`Checkov`):** Runs Terraform static policy checks on pushes and pull requests to `main` to catch misconfigurations early.
- **Segmented Terraform Layout:** Separates root configuration (`main.tf`, `backend.tf`), environment layouts (`terraform/`), and security triage case studies (`CaseStudies/`).
- **Repository Hygiene:** Excludes local OS artifacts (`.DS_Store`) and prevents nested repository copies inside environment directories.
