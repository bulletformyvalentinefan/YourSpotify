package search

import (
	"context"
	"errors"
	"sort"
	"strings"
	"unicode/utf8"

	"github.com/bulletformyvalentinefan/yourspotify/backend/internal/provider"
)

const (
	MaxQueryLen   = 100
	providerLimit = 25
	topResults    = 5
)

var (
	ErrEmptyQuery   = errors.New("query is empty")
	ErrQueryTooLong = errors.New("query is too long")
	ErrQueryChars   = errors.New("query has invalid characters")
)

// Source is the catalog the service searches.
type Source interface {
	Search(ctx context.Context, query string, limit int) ([]provider.Track, error)
}

type Track struct {
	ID       int64  `json:"id"`
	Title    string `json:"title"`
	Artist   string `json:"artist"`
	Album    string `json:"album"`
	Cover    string `json:"cover"`
	Preview  string `json:"preview"`
	Duration int    `json:"duration"`
}

type Result struct {
	Query   string  `json:"query"`
	Results []Track `json:"results"`
}

type Service struct {
	source Source
}

func New(source Source) *Service {
	return &Service{source: source}
}

// Normalize trims and lowercases the term so the cache key is stable.
func Normalize(raw string) (string, error) {
	query := strings.ToLower(strings.TrimSpace(raw))
	switch {
	case query == "":
		return "", ErrEmptyQuery
	case utf8.RuneCountInString(query) > MaxQueryLen:
		return "", ErrQueryTooLong
	}
	for _, r := range query {
		if r < 0x20 || r == 0x7f {
			return "", ErrQueryChars
		}
	}
	return query, nil
}

func (s *Service) Results(ctx context.Context, raw string) (Result, error) {
	query, err := Normalize(raw)
	if err != nil {
		return Result{}, err
	}

	tracks, err := s.source.Search(ctx, query, providerLimit)
	if err != nil {
		return Result{}, err
	}

	sort.SliceStable(tracks, func(i, j int) bool { return tracks[i].Rank > tracks[j].Rank })

	results := make([]Track, 0, topResults)
	for _, t := range tracks {
		if t.Preview == "" {
			continue
		}
		results = append(results, Track{
			ID:       t.ID,
			Title:    t.Title,
			Artist:   t.Artist,
			Album:    t.Album,
			Cover:    t.Cover,
			Preview:  t.Preview,
			Duration: t.Duration,
		})
		if len(results) == topResults {
			break
		}
	}
	return Result{Query: query, Results: results}, nil
}
