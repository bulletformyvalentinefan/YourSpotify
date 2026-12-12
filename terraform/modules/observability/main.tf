# Observabilidad mínima.
#
# Un topic SNS recibe los avisos de la alarma de errores de Lambda. La
# suscripción por email es opcional: si `alarm_email` está vacío, el topic
# existe pero no se crea suscripción.

resource "aws_sns_topic" "alarms" {
  name = "${var.name_prefix}-alarms"
  tags = var.tags
}

# AWS manda un email de confirmación; hasta que se acepte, la suscripción
# queda en `PendingConfirmation` y la alarma no puede notificar por email.
resource "aws_sns_topic_subscription" "email" {
  count = var.alarm_email == "" ? 0 : 1

  topic_arn = aws_sns_topic.alarms.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}

# Alarma simple: al menos un error de Lambda en una ventana de 5 minutos.
# `notBreaching` evita falsos positivos cuando no hay datos.
resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
  alarm_name          = "${var.name_prefix}-lambda-errors"
  alarm_description   = "Lambda errors in a 5-minute window."
  namespace           = "AWS/Lambda"
  metric_name         = "Errors"
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"

  dimensions = {
    FunctionName = var.function_name
  }

  alarm_actions = [aws_sns_topic.alarms.arn]
  ok_actions    = [aws_sns_topic.alarms.arn]

  tags = var.tags
}
