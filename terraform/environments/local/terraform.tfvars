# Valores no secretos del entorno local.

region            = "us-east-1"
emulator_endpoint = "https://127.0.0.1:9297"

# Prefijo estable: cambiar el valor reemplaza el bucket en el próximo apply.
bucket_prefix = "bucket-yourspotify"
force_destroy = true

name_prefix         = "yourspotify-local"
lambda_zip          = "../../../backend/build/bootstrap-amd64.zip"
lambda_architecture = "x86_64"
throttle_burst      = 10
throttle_rate       = 5

# El emulador no envía emails; la suscripción SNS queda deshabilitada.
alarm_email = ""
