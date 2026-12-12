# observability

Alarma de errores de Lambda con notificación por SNS.

## Recursos

- `aws_sns_topic.alarms`: topic de avisos.
- `aws_sns_topic_subscription.email`: suscripción opcional; se crea solo si `alarm_email` no está vacío.
- `aws_cloudwatch_metric_alarm.lambda_errors`: `AWS/Lambda Errors >= 1` en 5 minutos.

## Inputs

| Nombre | Tipo | Descripción |
|---|---|---|
| `name_prefix` | `string` | Prefijo de nombres. |
| `function_name` | `string` | Lambda a monitorear. |
| `alarm_email` | `string` | Email de avisos. Vacío = sin suscripción. |
| `tags` | `map(string)` | Tags extra. |

## Outputs

| Nombre | Descripción |
|---|---|
| `topic_arn` | ARN del topic SNS. |
| `alarm_name` | Nombre de la alarma. |

## Notas

- La suscripción por email requiere confirmar el correo que manda AWS.
- La alarma agrupa errores por `FunctionName`.
