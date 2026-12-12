# Local — AWS Emulator

Entorno sin costo para validar el grafo de Terraform contra el AWS Emulator.

## Requisitos

- Emulador corriendo en `https://127.0.0.1:9297`.
- Variables de entorno del emulador (ver `AWS-EMULATOR.md` del lab original):
  `EMULATOR_ENDPOINT`, `AWS_SHARED_CREDENTIALS_FILE`, `AWS_CONFIG_FILE`,
  `AWS_CA_BUNDLE`, `AWS_REGION`, etc.

## Construir el zip local

El emulador corre en x86_64, así que el binario debe ser amd64:

```bash
cd ../../../backend
make zip-local
```

## Aplicar

```bash
terraform init
terraform fmt
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
terraform output
```

## Destruir

```bash
terraform destroy -auto-approve
rm -f terraform.tfstate*
```

## Límites

- CloudFront/API Gateway son plano de control; no sirven tráfico real.
- Lambda Go no se ejecuta (`provided.al2023` no está soportado).
- El state es local y efímero: si el emulador se reinicia, borrá `terraform.tfstate*`.
- Para E2E del frontend y la API usá Docker o `make run` en `backend/`.
