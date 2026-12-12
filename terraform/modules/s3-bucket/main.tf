# Bucket privado del sitio.
#
# El módulo solo crea almacenamiento: no conoce CloudFront ni el entorno.
# CloudFront entra por OAC y la bucket policy vive en el módulo `edge`.

resource "aws_s3_bucket" "this" {
  # `bucket_prefix` deja que AWS agregue un sufijo aleatorio. El nombre final
  # es único a nivel global y no se puede predecir antes del apply.
  bucket_prefix = var.bucket_prefix
  force_destroy = var.force_destroy
  tags          = var.tags
}

# Bloquea ACLs y políticas públicas. La bucket policy de CloudFront no es
# pública: autoriza a un service principal con condición sobre el ARN de la
# distribución.
resource "aws_s3_bucket_public_access_block" "this" {
  bucket = aws_s3_bucket.this.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Versionado: permite recuperar objetos y es lo que usa `force_destroy` para
# borrar también las versiones al destruir.
resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status = "Enabled"
  }
}

# SSE-S3 (AES256), sin KMS propio: cifra en reposo sin costo adicional.
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
