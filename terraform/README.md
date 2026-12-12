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
  local/                    AWS Emulator, state local, us-east-1
  production/               AWS real, state en S3, us-east-2
```

## Región

- `production` y `bootstrap` viven en **`us-east-2`**, la home region del
  project de AWS. La SCP del project bloquea recursos regionales fuera de ella.
- `local` usa **`us-east-1`** solo porque es el emulador; no habla con AWS real.
- CloudFront, IAM, STS y Budgets son globales; S3/Lambda/API/Logs/SNS/CloudWatch
  son regionales.

## Orden

1. `local`: validar el grafo contra el emulador (sin costo).
2. `bootstrap`: se corre **una vez** con credenciales de admin. Crea el state
   remoto, el rol OIDC y el budget.
3. `production`: usa los mismos módulos, con backend S3 y valores reales.

## State

- `local`: archivo local; si el emulador se reinicia, se borra y se vuelve a aplicar.
- `production`: bucket S3 + `use_lockfile = true` (lock nativo, sin DynamoDB).
- `bootstrap`: state local, no se commitea; es la única referencia a sus recursos.
- El state **no se edita a mano** y no se commitea.
- Después de cada apply verificá `terraform state list`. Un `destroy` que dice
  “No changes” con recursos existentes significa state vacío/desincronizado, no
  una limpieza exitosa.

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

El init de producción necesita el bucket de state:

```bash
terraform init -backend-config="bucket=<state_bucket_name>"
```

## Teardown

1. Destroy de producción (workflow `infrastructure` con `action=destroy` y
   `confirm=destroy`, o `terraform destroy` con el backend y el zip arm64).
2. Verificar que no queden S3/Lambda/API/CloudFront/SNS/logs/alarm/rol de la app.
3. Si se quiere borrar también el bootstrap, vaciar el state bucket (incluidas
   las versiones) y ejecutar `terraform destroy` en `bootstrap/`; después borrar
   el state local. Las variables de GitHub quedan sin uso.

## Workflows

- `ci.yml`: tests, `gofmt`, `terraform fmt -check` y `validate` (local/producción),
  sin credenciales AWS.
- `infra.yml`: manual, selector `deploy`/`destroy`, OIDC, environment `production`.
  Incluye guardas para no destruir con un state vacío.

## Notas

- El TTL de `/api/*` es 300 s, menor a los 15 min del token de preview de Deezer.
- No hay dominio propio ni ACM; CloudFront usa su certificado por defecto.
- El emulador no sirve tráfico CloudFront/API ni ejecuta Lambda Go; valida el grafo.
- La policy del rol de deploy se auditó contra Terraform AWS provider 6.75:
  incluye lecturas de Lambda (`GetFunctionCodeSigningConfig`,
  `GetFunctionConcurrency`), tags de API Gateway y `ListInstanceProfilesForRole`.
