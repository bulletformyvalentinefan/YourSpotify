# syntax=docker/dockerfile:1

# Frontend: Bun bundlea el HTML, el JS y el CSS a estáticos con hash.
FROM oven/bun:1 AS frontend
WORKDIR /src
COPY frontend/index.html frontend/app.js frontend/styles.css ./
RUN bun build ./index.html --outdir=./dist --minify

# Backend: binario estático del servidor que sirve la API y los estáticos.
FROM golang:1.27-alpine AS backend
WORKDIR /src
COPY backend/go.mod backend/go.sum ./
RUN go mod download
COPY backend/ ./
RUN CGO_ENABLED=0 GOOS=linux go build -trimpath -o /out/server ./cmd/local

FROM alpine:3.22
RUN apk add --no-cache ca-certificates
WORKDIR /app
COPY --from=backend /out/server /app/server
COPY --from=frontend /src/dist/ /app/frontend/
ENV ADDR=:8080 \
    FRONTEND_DIR=/app/frontend
EXPOSE 8080
USER nobody
HEALTHCHECK CMD wget -qO- http://127.0.0.1:8080/ >/dev/null || exit 1
CMD ["/app/server"]
