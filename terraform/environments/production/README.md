# Production

Requiere haber aplicado `terraform/bootstrap` primero.

## Preparación

1. Exportá el correo de la alarma (no se commitea):
   ```bash
   export TF_VAR_alarm_email="tu-correo@ejemplo.com"
   ```
2. Generá el zip arm64:

```bash
cd ../../../backend
make zip
```

## Uso manual

```bash
terraform init -backend-config="bucket=<state_bucket_name del bootstrap>"
terraform plan -out=tfplan
terraform apply tfplan
```

Subir el frontend (Terraform no lo hace):

```bash
BUCKET=$(terraform output -raw bucket_name)
DISTRIBUTION_ID=$(terraform output -raw distribution_id)

cd ../../../frontend
bun run build
aws s3 sync dist "s3://$BUCKET" --delete
aws cloudfront create-invalidation --distribution-id "$DISTRIBUTION_ID" --paths "/*"
```

## Uso por GitHub Actions

El workflow `infrastructure` tiene un selector `deploy`/`destroy`:

- `deploy`: build del zip arm64, build del frontend con Bun, `plan`, `apply`, `s3 sync` e invalidación.
- `destroy`: `plan -destroy` y `apply`. El bucket tiene `force_destroy = true` porque el sitio es reproducible.

Necesita las variables de repositorio `AWS_ROLE_ARN` y `TF_STATE_BUCKET`, el secret `ALARM_EMAIL` (opcional) y el environment `production` con reviewers.

## Notas

- El backend S3 usa `use_lockfile = true`; no hace falta DynamoDB.
- El TTL de `/api/*` es 300 s, menor a los 15 min que dura el token del preview de Deezer.
- Sin dominio propio: CloudFront usa su certificado por defecto.
- El endpoint de API Gateway es público; CloudFront es la entrada normal, no la única posible.
