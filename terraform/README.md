# Terraform

## Estructura

```
bootstrap/                  state S3, OIDC de GitHub, rol de deploy, budget
modules/
  s3-bucket/                bucket privado
  api/                      Lambda + IAM + HTTP API
  edge/                     CloudFront + OAC + cache
  observability/            SNS + alarma
environments/
  local/                    AWS Emulator, state local
  production/               AWS real, state en S3
```

## Orden

1. `local`: validar el grafo contra el emulador (sin costo).
2. `bootstrap`: se corre **una vez** con credenciales de admin. Crea el state remoto, el rol OIDC y el budget.
3. `production`: usa los mismos módulos, con backend S3 y valores reales.

## Comandos locales

```bash
cd environments/local
terraform init
terraform plan -out=tfplan
terraform apply tfplan
terraform destroy -auto-approve
```

## Producción

Primero `bootstrap/README.md`, después `environments/production/README.md`.

Los workflows están en `.github/workflows/`:

- `ci.yml`: tests y validación en PR/push, sin credenciales AWS.
- `infra.yml`: manual, con selector `deploy`/`destroy`, environment `production` y OIDC.
