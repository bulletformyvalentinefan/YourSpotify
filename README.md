## Arquitectura

<br />
<p align="center">
  <img width="1000" alt="Arquitectura del Sistema - Servidor Serverless en AWS con CloudFront, API Gateway, Lambda y S3" src="https://github.com/user-attachments/assets/eb5c2699-bed6-4370-aded-72371fe526d1" />
</p>
<br />

La aplicación se compone de dos planos que comparten un único punto de entrada:

1. **Plano estático (Interfaz):** CloudFront sirve `index.html` y `app.js` desde un bucket S3 privado mediante **Origin Access Control (OAC)**. El bucket no es accesible públicamente; toda petición estática se resuelve directamente en el borde.
2. **Plano de datos (API):** La ruta única `GET /api/search` es recibida por API Gateway y procesada por una función AWS Lambda en Go, que consulta la API pública de Deezer, ordena por popularidad (campo `rank`) y retorna un máximo de 5 resultados.

### Decisiones clave de diseño

- **Intermediación obligatoria:** El navegador nunca contacta a Deezer. Esto resuelve tres limitaciones reales: la API no habilita CORS, la cuota se aplica por dirección IP y todas las invocaciones de Lambda comparten la misma, y los errores de cuota llegan con HTTP 200, por lo que el backend debe inspeccionar el cuerpo de la respuesta y no solo el código de estado.
- **Caché en el borde:** CloudFront cachea las búsquedas con una clave basada en el término normalizado (TTL: 1 hora). Deezer limita a 50 peticiones cada 5 segundos por IP; como todas las invocaciones de Lambda salen con la misma, el caché deja de ser una optimización y pasa a ser un requisito de diseño. Las consultas repetidas no generan tráfico hacia Deezer.
- **Ausencia de zonas de disponibilidad (AZ):** No se delimitan AZs porque todos los recursos son servicios gestionados serverless que distribuyen su alta disponibilidad de forma nativa.
- **Servicios globales vs. regionales:** CloudFront, IAM y Budgets operan a nivel global; Lambda, API Gateway, S3 y CloudWatch se ejecutan regionalmente en `us-east-1`.

---

## Servicios utilizados

- **Amazon CloudFront:** Único punto de entrada público. Resuelve terminación TLS, sirve el frontend estático desde S3 y cachea respuestas de la API bajo un único dominio y certificado.
- **Amazon S3:** Almacenamiento privado de los assets estáticos del sitio, inaccesible directamente desde internet (restringido vía OAC).
- **AWS Certificate Manager (ACM):** Provee el certificado SSL/TLS para el dominio, emitido obligatoriamente en `us-east-1` por requerimiento de CloudFront.
- **Amazon API Gateway (HTTP API):** Expone el endpoint `/api/search`. Implementa *throttling* (límites de peticiones por segundo) como primera defensa del backend.
- **AWS Lambda (Go):** Ejecuta la lógica de búsqueda y transformación de datos. Escrita en Go para minimizar *cold starts* y consumo de recursos.
- **Amazon CloudWatch:** Centralización de logs de la función Lambda, retención acotada y alarma de errores para monitoreo básico.
- **AWS IAM:** Dos identidades con principio de menor privilegio: rol de ejecución para Lambda restringido a logs de CloudWatch, y rol de despliegue mediante OIDC con GitHub Actions (sin credenciales de larga duración).
- **AWS Budgets:** Alertas de costo configuradas a $1 USD y $5 USD para detectar consumos imprevistos de forma temprana.
- **Deezer API:** Catálogo musical comercial. La reproducción se limita a los *previews* de 30 segundos que expone su API pública; el backend no almacena audio ni expone enlaces de descarga al cliente.

---

## Lo que NO se usó (y por qué)

- **Sin VPC:** La función Lambda no accede a bases de datos ni recursos privados. Añadir una VPC implicaría configurar un NAT Gateway con un costo fijo mensual innecesario (~$32 USD/mes).
- **Sin AWS WAF:** El control de tasa (*throttling*) nativo de API Gateway mitiga el abuso básico en esta escala. Introducir WAF agregaría costos fijos desproporcionados para un proyecto público sin autenticación.
- **Sin base de datos:** El backend actúa como proxy e intermediario sin necesidad de persistencia de estado entre consultas.
