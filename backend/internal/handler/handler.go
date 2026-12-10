package handler

import (
	"context"
	"errors"
	"net/http"

	"github.com/bulletformyvalentinefan/yourspotify/backend/internal/provider"
	"github.com/bulletformyvalentinefan/yourspotify/backend/internal/search"
)

type errorBody struct {
	Error string `json:"error"`
}

// Search answers one request and returns the HTTP status plus the JSON body.
func Search(ctx context.Context, service *search.Service, rawQuery string) (int, any) {
	result, err := service.Results(ctx, rawQuery)
	if err == nil {
		return http.StatusOK, result
	}

	switch {
	case errors.Is(err, search.ErrEmptyQuery):
		return http.StatusBadRequest, errorBody{Error: "escribe el nombre de una canción"}
	case errors.Is(err, search.ErrQueryTooLong):
		return http.StatusBadRequest, errorBody{Error: "la búsqueda es demasiado larga (máximo 100 caracteres)"}
	case errors.Is(err, search.ErrQueryChars):
		return http.StatusBadRequest, errorBody{Error: "la búsqueda tiene caracteres inválidos"}
	case errors.Is(err, provider.ErrRateLimited):
		return http.StatusTooManyRequests, errorBody{Error: "demasiadas búsquedas, intenta de nuevo en unos segundos"}
	default:
		return http.StatusBadGateway, errorBody{Error: "el servicio de música no respondió"}
	}
}
