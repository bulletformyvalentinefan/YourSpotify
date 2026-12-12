# Valores no secretos de producción.

# Home region del project; la SCP bloquea otras regiones.
region = "us-east-2"

name_prefix   = "yourspotify"
bucket_prefix = "yourspotify-site"

# El sitio se regenera desde el repo; true permite que destroy borre versiones.
force_destroy = true

# `make zip` genera este artefacto antes del plan.
lambda_zip          = "../../../backend/build/bootstrap-arm64.zip"
lambda_architecture = "arm64"

throttle_burst = 10
throttle_rate  = 5

# El correo no se commitea. Pasalo por entorno:
# export TF_VAR_alarm_email="tu-correo@ejemplo.com"
# En GitHub Actions se usa el secret ALARM_EMAIL.
