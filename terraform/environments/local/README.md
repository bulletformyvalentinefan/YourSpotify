# Local — AWS Emulator

Entorno sin costo para validar el grafo de Terraform contra el AWS Emulator.

## Requisitos

- Emulador corriendo en `https://127.0.0.1:9297`:

```bash
nohup /usr/bin/aws-emulator > /tmp/aws-emulator.log 2>&1 &
```

- Variables de entorno del emulador (bash; en fish usá `set -gx`):

```bash
export EMULATOR_ENDPOINT="https://127.0.0.1:9297"
export EMULATOR_DIR="$HOME/.aws/emulator/9297"
export AWS_SHARED_CREDENTIALS_FILE="$EMULATOR_DIR/emulator_credentials"
export AWS_CONFIG_FILE="$EMULATOR_DIR/config"
export AWS_CA_BUNDLE="$EMULATOR_DIR/ca.pem"
export AWS_REGION="us-east-1"
export AWS_DEFAULT_REGION="us-east-1"
export AWS_EC2_METADATA_DISABLED="true"
export AWS_DISABLE_HOST_PREFIX_INJECTION="true"
```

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
