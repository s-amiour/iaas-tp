# Lab 2 — Notes application with Terraform (Docker provider)

> Fill this README: the teacher must rebuild everything from it. (Graded.)

## Authors
- Name1, Name2

## Versions
- Terraform: `terraform version` →
- kreuzwerker/docker: ~> 3.0 (locked in .terraform.lock.hcl)
- Ubuntu / Docker on dockerhost:

## Prerequisites
dockerhost VM (192.168.56.20), Docker + Terraform installed, Internet (NAT).

## Variables
| Name | Type | Default | Meaning |
|---|---|---|---|

## Commands
```bash
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform fmt -recursive && terraform validate
terraform plan -out tfplan && terraform apply tfplan
curl -s localhost:8080/healthz
terraform destroy
```

## Architecture (frontend / backend / volume / containers)

## State and secrets
Local state, not in Git. Where is the DB password? (explain)

## Known limits
