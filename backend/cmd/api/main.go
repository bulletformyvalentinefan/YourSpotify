package main

import (
	"context"
	"encoding/json"
	"log"
	"net/http"

	"github.com/aws/aws-lambda-go/events"
	"github.com/aws/aws-lambda-go/lambda"

	"github.com/bulletformyvalentinefan/yourspotify/backend/internal/handler"
	"github.com/bulletformyvalentinefan/yourspotify/backend/internal/provider"
	"github.com/bulletformyvalentinefan/yourspotify/backend/internal/search"
)

func main() {
	service := search.New(provider.New(nil))

	lambda.Start(func(ctx context.Context, req events.APIGatewayV2HTTPRequest) (events.APIGatewayV2HTTPResponse, error) {
		status, payload := handler.Search(ctx, service, req.QueryStringParameters["q"])
		body, err := json.Marshal(payload)
		if err != nil {
			log.Printf("marshal response: %v", err)
			return events.APIGatewayV2HTTPResponse{StatusCode: http.StatusInternalServerError}, nil
		}
		return events.APIGatewayV2HTTPResponse{
			StatusCode: status,
			Headers:    map[string]string{"content-type": "application/json; charset=utf-8"},
			Body:       string(body),
		}, nil
	})
}
