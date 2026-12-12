# s3-bucket

Crea un bucket S3 privado para el frontend estático.

## Recursos

- `aws_s3_bucket.this`: bucket con prefijo y `force_destroy` configurables.
- `aws_s3_bucket_public_access_block.this`: bloquea ACLs y políticas públicas.
- `aws_s3_bucket_versioning.this`: versionado habilitado.
- `aws_s3_bucket_server_side_encryption_configuration.this`: SSE-S3 (AES256).

## Inputs

| Nombre | Tipo | Descripción |
|---|---|---|
| `bucket_prefix` | `string` | Prefijo del nombre; AWS agrega un sufijo. Máximo 37 caracteres. |
| `force_destroy` | `bool` | Borra objetos y versiones al destruir. |
| `tags` | `map(string)` | Tags extra; el entorno usa `default_tags`. |

## Outputs

| Nombre | Descripción |
|---|---|
| `bucket_name` | Nombre del bucket. |
| `bucket_arn` | ARN del bucket. |
| `bucket_regional_domain_name` | Dominio regional para el origen de CloudFront. |

## Notas

- El bucket nunca es público. CloudFront accede vía OAC y la bucket policy está en `modules/edge`.
- `force_destroy = true` es seguro para este sitio porque los assets se regeneran desde el repo.
