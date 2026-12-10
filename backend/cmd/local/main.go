package main

import (
	"encoding/json"
	"log"
	"net/http"
	"os"

	"github.com/bulletformyvalentinefan/yourspotify/backend/internal/handler"
	"github.com/bulletformyvalentinefan/yourspotify/backend/internal/provider"
	"github.com/bulletformyvalentinefan/yourspotify/backend/internal/search"
)

func main() {
	service := search.New(provider.New(nil))

	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/search", func(w http.ResponseWriter, r *http.Request) {
		status, payload := handler.Search(r.Context(), service, r.URL.Query().Get("q"))
		w.Header().Set("content-type", "application/json; charset=utf-8")
		w.WriteHeader(status)
		_ = json.NewEncoder(w).Encode(payload)
	})
	mux.Handle("/", http.FileServer(http.Dir(envOr("FRONTEND_DIR", "../frontend"))))

	addr := envOr("ADDR", ":8080")
	log.Printf("YourSpotify local en http://localhost%s", addr)
	log.Fatal(http.ListenAndServe(addr, mux))
}

func envOr(key, fallback string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return fallback
}
