package provider

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"net/url"
	"strconv"
	"time"
)

const (
	defaultBaseURL = "https://api.deezer.com"
	maxAttempts    = 3
	defaultRetry   = 400 * time.Millisecond
)

var (
	// ErrRateLimited means Deezer returned error code 4 (quota exceeded).
	ErrRateLimited = errors.New("deezer rate limit exceeded")
	// ErrUnavailable means Deezer could not answer a valid request.
	ErrUnavailable = errors.New("deezer unavailable")

	errBusy = errors.New("deezer busy")
)

// Track is the subset of a Deezer track the app needs.
type Track struct {
	ID       int64
	Title    string
	Rank     int
	Duration int
	Preview  string
	Artist   string
	Album    string
	Cover    string
}

// Client talks to the public Deezer API.
type Client struct {
	http      *http.Client
	baseURL   string
	retryWait time.Duration
}

func New(httpClient *http.Client) *Client {
	if httpClient == nil {
		httpClient = &http.Client{Timeout: 5 * time.Second}
	}
	return &Client{http: httpClient, baseURL: defaultBaseURL, retryWait: defaultRetry}
}

// Search returns up to limit tracks, retrying only when Deezer reports 700 (busy).
func (c *Client) Search(ctx context.Context, query string, limit int) ([]Track, error) {
	endpoint, err := url.Parse(c.baseURL + "/search")
	if err != nil {
		return nil, fmt.Errorf("build deezer url: %w", err)
	}
	params := endpoint.Query()
	params.Set("q", query)
	params.Set("limit", strconv.Itoa(limit))
	endpoint.RawQuery = params.Encode()

	var lastErr error
	for attempt := 1; attempt <= maxAttempts; attempt++ {
		tracks, err := c.do(ctx, endpoint.String())
		if err == nil {
			return tracks, nil
		}
		lastErr = err
		if !errors.Is(err, errBusy) || attempt == maxAttempts {
			break
		}
		select {
		case <-ctx.Done():
			return nil, ctx.Err()
		case <-time.After(c.retryWait * time.Duration(attempt)):
		}
	}
	return nil, lastErr
}

func (c *Client) do(ctx context.Context, endpoint string) ([]Track, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, endpoint, nil)
	if err != nil {
		return nil, fmt.Errorf("build deezer request: %w", err)
	}

	res, err := c.http.Do(req)
	if err != nil {
		return nil, fmt.Errorf("%w: %v", ErrUnavailable, err)
	}
	defer res.Body.Close()

	if res.StatusCode == http.StatusTooManyRequests {
		return nil, ErrRateLimited
	}
	if res.StatusCode >= http.StatusInternalServerError {
		return nil, fmt.Errorf("%w: http %d", ErrUnavailable, res.StatusCode)
	}

	// Deezer reports its own errors with HTTP 200, so the body is the source of truth.
	var payload struct {
		Data  []apiTrack `json:"data"`
		Error *apiError  `json:"error"`
	}
	if err := json.NewDecoder(res.Body).Decode(&payload); err != nil {
		return nil, fmt.Errorf("%w: invalid json: %v", ErrUnavailable, err)
	}
	if payload.Error != nil {
		switch payload.Error.Code {
		case 4:
			return nil, ErrRateLimited
		case 700:
			return nil, fmt.Errorf("%w: %s", errBusy, payload.Error.Message)
		default:
			return nil, fmt.Errorf("%w: %s (code %d)", ErrUnavailable, payload.Error.Message, payload.Error.Code)
		}
	}

	tracks := make([]Track, 0, len(payload.Data))
	for _, t := range payload.Data {
		cover := t.Album.CoverMedium
		if cover == "" {
			cover = t.Album.Cover
		}
		tracks = append(tracks, Track{
			ID:       t.ID,
			Title:    t.Title,
			Rank:     t.Rank,
			Duration: t.Duration,
			Preview:  t.Preview,
			Artist:   t.Artist.Name,
			Album:    t.Album.Title,
			Cover:    cover,
		})
	}
	return tracks, nil
}

type apiTrack struct {
	ID       int64  `json:"id"`
	Title    string `json:"title"`
	Rank     int    `json:"rank"`
	Duration int    `json:"duration"`
	Preview  string `json:"preview"`
	Artist   struct {
		Name string `json:"name"`
	} `json:"artist"`
	Album struct {
		Title       string `json:"title"`
		Cover       string `json:"cover"`
		CoverMedium string `json:"cover_medium"`
	} `json:"album"`
}

type apiError struct {
	Code    int    `json:"code"`
	Message string `json:"message"`
}
