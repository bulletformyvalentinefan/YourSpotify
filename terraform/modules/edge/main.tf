# Capa de entrada.
#
# CloudFront es el único punto de entrada: sirve el S3 privado con OAC y
# reenvía `/api/*` a la HTTP API. No hay dominio propio ni ACM: CloudFront usa
# su certificado por defecto.

locals {
  s3_origin_id  = "${var.name_prefix}-s3"
  api_origin_id = "${var.name_prefix}-api"
}

# OAC firma las lecturas a S3 con SigV4. La bucket policy de abajo confía
# solo en esta distribución, así que el bucket sigue privado.
resource "aws_cloudfront_origin_access_control" "this" {
  name                              = "${var.name_prefix}-oac"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# Assets estáticos: se pueden cachear agresivamente. La invalidación `/*` del
# deploy limpia los cambios de index.html y de los bundles hasheados.
resource "aws_cloudfront_cache_policy" "static" {
  name        = "${var.name_prefix}-static-cache"
  min_ttl     = 0
  default_ttl = 3600
  max_ttl     = 86400

  parameters_in_cache_key_and_forwarded_to_origin {
    cookies_config {
      cookie_behavior = "none"
    }

    headers_config {
      header_behavior = "none"
    }

    query_strings_config {
      query_string_behavior = "none"
    }

    enable_accept_encoding_brotli = true
    enable_accept_encoding_gzip   = true
  }
}

# Respuestas de búsqueda: TTL corto y clave formada por `q`.
# 300 s queda por debajo de los ~15 min que dura el token del preview de
# Deezer; cachear 1 h serviría URLs de audio expiradas.
resource "aws_cloudfront_cache_policy" "api" {
  name        = "${var.name_prefix}-api-cache"
  min_ttl     = 0
  default_ttl = var.api_cache_ttl
  max_ttl     = var.api_cache_ttl

  parameters_in_cache_key_and_forwarded_to_origin {
    cookies_config {
      cookie_behavior = "none"
    }

    headers_config {
      header_behavior = "none"
    }

    query_strings_config {
      query_string_behavior = "whitelist"
      query_strings {
        items = ["q"]
      }
    }

    enable_accept_encoding_brotli = true
    enable_accept_encoding_gzip   = true
  }
}

resource "aws_cloudfront_distribution" "this" {
  enabled             = true
  is_ipv6_enabled     = true
  default_root_object = "index.html"
  price_class         = "PriceClass_All"

  # Origen estático: S3 privado + OAC.
  origin {
    domain_name              = var.bucket_regional_domain_name
    origin_id                = local.s3_origin_id
    origin_access_control_id = aws_cloudfront_origin_access_control.this.id
  }

  # Origen de API: API Gateway HTTPS. En el emulador `api_origin_path` no es
  # vacío; en AWS real queda en "".
  origin {
    domain_name = var.api_domain
    origin_id   = local.api_origin_id
    origin_path = var.api_origin_path

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "https-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  # Todo lo que no sea /api/* se sirve desde S3.
  default_cache_behavior {
    target_origin_id       = local.s3_origin_id
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    cache_policy_id        = aws_cloudfront_cache_policy.static.id
    compress               = true
  }

  # /api/* se reenvía a API Gateway y usa la cache policy corta.
  ordered_cache_behavior {
    path_pattern           = "/api/*"
    target_origin_id       = local.api_origin_id
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    cache_policy_id        = aws_cloudfront_cache_policy.api.id
    compress               = true
  }

  # Sin dominio propio: certificado gestionado por CloudFront.
  viewer_certificate {
    cloudfront_default_certificate = true
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  tags = var.tags
}

# Solo el service principal de CloudFront puede leer el bucket, y solo la
# distribución creada por este módulo (condición SourceArn). No es una policy
# pública, por eso convive con el public access block.
data "aws_iam_policy_document" "bucket" {
  statement {
    actions   = ["s3:GetObject"]
    resources = ["${var.bucket_arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.this.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "this" {
  bucket = var.bucket_id
  policy = data.aws_iam_policy_document.bucket.json
}
