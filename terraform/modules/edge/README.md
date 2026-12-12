# edge

Punto de entrada del sitio: CloudFront + OAC + cache + bucket policy.

## Recursos

- `aws_cloudfront_origin_access_control.this`: identidad SigV4 para leer S3.
- `aws_cloudfront_cache_policy.static`: cache de assets, TTL 1 h / 24 h.
- `aws_cloudfront_cache_policy.api`: cache de API, TTL configurable (300 s) con clave `q`.
- `aws_cloudfront_distribution.this`: un origen S3 y uno API Gateway.
- `aws_s3_bucket_policy.this`: permite `GetObject` solo a CloudFront, condicionado al ARN de la distribución.

## Inputs

| Nombre | Tipo | Descripción |
|---|---|---|
| `name_prefix` | `string` | Prefijo de nombres. |
| `bucket_id` / `bucket_arn` | `string` | Bucket del sitio. |
| `bucket_regional_domain_name` | `string` | Origen S3. |
| `api_domain` | `string` | Host de API Gateway. |
| `api_origin_path` | `string` | Path de origen; vacío en AWS real. |
| `api_cache_ttl` | `number` | TTL de la cache de API. |
| `tags` | `map(string)` | Tags extra. |

## Outputs

| Nombre | Descripción |
|---|---|
| `distribution_id` | ID de CloudFront. |
| `distribution_arn` | ARN de CloudFront. |
| `distribution_domain_name` | Dominio `*.cloudfront.net`. |

## Notas

- No hay dominio propio ni ACM: `cloudfront_default_certificate = true`.
- El TTL de API se mantiene bajo los 15 min del token de preview de Deezer.
- El bucket sigue privado; el OAC firma las lecturas y la policy solo confía en esta distribución.
