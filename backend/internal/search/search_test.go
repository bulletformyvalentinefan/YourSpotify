package search

import (
	"context"
	"errors"
	"testing"

	"github.com/bulletformyvalentinefan/yourspotify/backend/internal/provider"
)

type fakeSource struct {
	tracks []provider.Track
	err    error
}

func (f fakeSource) Search(context.Context, string, int) ([]provider.Track, error) {
	return f.tracks, f.err
}

func TestNormalize(t *testing.T) {
	cases := []struct {
		name    string
		raw     string
		want    string
		wantErr error
	}{
		{"trims and lowercases", "  Billie Jean  ", "billie jean", nil},
		{"empty", "   ", "", ErrEmptyQuery},
		{"control char", "billie\x00jean", "", ErrQueryChars},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got, err := Normalize(tc.raw)
			if !errors.Is(err, tc.wantErr) {
				t.Fatalf("Normalize() error = %v, want %v", err, tc.wantErr)
			}
			if got != tc.want {
				t.Errorf("Normalize() = %q, want %q", got, tc.want)
			}
		})
	}
}

func TestNormalizeTooLong(t *testing.T) {
	raw := ""
	for i := 0; i <= MaxQueryLen; i++ {
		raw += "a"
	}
	if _, err := Normalize(raw); !errors.Is(err, ErrQueryTooLong) {
		t.Fatalf("Normalize() error = %v, want ErrQueryTooLong", err)
	}
}

func TestResultsSortsByRankAndKeepsFive(t *testing.T) {
	source := fakeSource{tracks: []provider.Track{
		{ID: 1, Title: "rank 10", Rank: 10, Preview: "p1"},
		{ID: 2, Title: "rank 90", Rank: 90, Preview: "p2"},
		{ID: 3, Title: "no preview", Rank: 100},
		{ID: 4, Title: "rank 50", Rank: 50, Preview: "p4"},
		{ID: 5, Title: "rank 70", Rank: 70, Preview: "p5"},
		{ID: 6, Title: "rank 30", Rank: 30, Preview: "p6"},
		{ID: 7, Title: "rank 20", Rank: 20, Preview: "p7"},
	}}

	result, err := New(source).Results(context.Background(), "  Billie Jean ")
	if err != nil {
		t.Fatalf("Results() error = %v", err)
	}
	if result.Query != "billie jean" {
		t.Errorf("Query = %q, want normalized term", result.Query)
	}
	if len(result.Results) != topResults {
		t.Fatalf("len(Results) = %d, want %d", len(result.Results), topResults)
	}
	want := []int64{2, 5, 4, 6, 7}
	for i, id := range want {
		if result.Results[i].ID != id {
			t.Errorf("Results[%d].ID = %d, want %d", i, result.Results[i].ID, id)
		}
	}
}

func TestResultsFewerThanFive(t *testing.T) {
	source := fakeSource{tracks: []provider.Track{
		{ID: 1, Title: "one", Rank: 1, Preview: "p1"},
		{ID: 2, Title: "two", Rank: 2, Preview: "p2"},
	}}

	result, err := New(source).Results(context.Background(), "x")
	if err != nil {
		t.Fatalf("Results() error = %v", err)
	}
	if len(result.Results) != 2 {
		t.Errorf("len(Results) = %d, want 2", len(result.Results))
	}
}

func TestResultsPropagatesSourceError(t *testing.T) {
	_, err := New(fakeSource{err: provider.ErrRateLimited}).Results(context.Background(), "x")
	if !errors.Is(err, provider.ErrRateLimited) {
		t.Fatalf("Results() error = %v, want ErrRateLimited", err)
	}
}
