region              = "us-east-2"
name_prefix         = "yourspotify"
bucket_prefix       = "yourspotify-site"
force_destroy       = true
lambda_zip          = "../../../backend/build/bootstrap-arm64.zip"
lambda_architecture = "arm64"
throttle_burst      = 10
throttle_rate       = 5

# El correo de alertas no se commitea. Pasalo por entorno:
# export TF_VAR_alarm_email="tu-correo@ejemplo.com"
# En GitHub Actions se usa el secret ALARM_EMAIL.
