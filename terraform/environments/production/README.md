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

Verificá que el state tenga recursos:

```bash
terraform state list
```

Si sale vacío, el apply no quedó trackeado: no ejecutes `destroy` todavía, porque sería un no-op silencioso. Ese fue un problema real en este proyecto.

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
- `destroy` exige escribir `destroy` en el input de confirmación.
- Solo corre desde `main`.

Necesita las variables de repositorio `AWS_ROLE_ARN` y `TF_STATE_BUCKET`, el secret `ALARM_EMAIL` (opcional) y el environment `production` (sin reviewers en el plan actual).

El plan gratuito de GitHub no permite required reviewers en repos privados. El environment existe sin reglas; la protección real es que el workflow es manual, solo corre desde `main` y `destroy` pide confirmación. Si el repo pasa a público o a un plan pago, se pueden agregar reviewers.

## Destruir

```fish
gh workflow run infrastructure \
  --repo bulletformyvalentinefan/yourspotify \
  -f action=destroy \
  -f confirm=destroy
```

El workflow construye el zip (necesario para `filebase64sha256`), hace `plan -destroy` y `apply`. El bucket del sitio tiene `force_destroy = true`, así que borra objetos y versiones. CloudFront es lo que más tarda.

Antes de destruir, el workflow verifica que `terraform state list` no esté vacío. Si el state está vacío, aborta en vez de reportar “No changes” con recursos todavía vivos.

## Notas

- El backend S3 usa `use_lockfile = true`; no hace falta DynamoDB.
- El TTL de `/api/*` es 300 s, menor a los 15 min que dura el token del preview de Deezer.
- Sin dominio propio: CloudFront usa su certificado por defecto.
- El endpoint de API Gateway es público; CloudFront es la entrada normal, no la única posible.
- El destroy no toca el bootstrap: state bucket, OIDC, rol de deploy y budget sobreviven.
