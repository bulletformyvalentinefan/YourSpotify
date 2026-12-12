# api

Expone la búsqueda como `GET /api/search` con Lambda y API Gateway HTTP API.

## Recursos

- `aws_cloudwatch_log_group.this`: logs de la función, retención 14 días.
- `aws_iam_role.this` + `aws_iam_role_policy.logs`: rol de ejecución con permiso solo sobre su log group.
- `aws_lambda_function.this`: binario Go `bootstrap`, runtime `provided.al2023`.
- `aws_apigatewayv2_api.this`: HTTP API.
- `aws_apigatewayv2_integration.this`: integración `AWS_PROXY` con payload 2.0.
- `aws_apigatewayv2_route.search`: ruta `GET /api/search`.
- `aws_apigatewayv2_stage.default`: stage `$default` con throttling.
- `aws_lambda_permission.api`: permite invocar solo desde esa ruta.

## Inputs

| Nombre | Tipo | Descripción |
|---|---|---|
| `name_prefix` | `string` | Prefijo de nombres. |
| `zip_path` | `string` | Ruta al zip con el binario `bootstrap`. |
| `architecture` | `string` | `x86_64` en el emulador, `arm64` en AWS. |
| `memory_size` | `number` | Memoria de Lambda. |
| `timeout` | `number` | Timeout de Lambda. |
| `throttle_burst` / `throttle_rate` | `number` | Límites de API Gateway. |
| `tags` | `map(string)` | Tags extra. |

## Outputs

| Nombre | Descripción |
|---|---|
| `function_name` | Nombre de la Lambda. |
| `api_endpoint` | URL de invocación. |
| `api_domain` | Host de la API. |
| `api_host` | Host sin puerto, para CloudFront. |
| `api_origin_path` | Path de origen (solo emulador). |
| `log_group_name` | Log group de CloudWatch. |

## Notas

- El zip se construye antes del plan: `make zip` (arm64) o `make zip-local` (amd64).
- El handler Go espera el evento HTTP API v2.
- API Gateway queda público; CloudFront es la entrada normal, pero el endpoint de `execute-api` también responde.
