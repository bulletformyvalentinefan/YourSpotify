package handler

import (
	"context"
	"net/http"
	"testing"

	"github.com/bulletformyvalentinefan/yourspotify/backend/internal/provider"
	"github.com/bulletformyvalentinefan/yourspotify/backend/internal/search"
)

type fakeSource struct {
	tracks []provider.Track
	err    error
}

func (f fakeSource) Search(context.Context, string, int) ([]provider.Track, error) {
	return f.tracks, f.err
}

func TestSearchStatus(t *testing.T) {
	cases := []struct {
		name string
		raw  string
		src  fakeSource
		want int
	}{
		{
			name: "ok",
			raw:  "billie jean",
			src:  fakeSource{tracks: []provider.Track{{ID: 1, Title: "x", Rank: 1, Preview: "p"}}},
			want: http.StatusOK,
		},
		{name: "empty query", raw: "  ", want: http.StatusBadRequest},
		{name: "rate limited", raw: "x", src: fakeSource{err: provider.ErrRateLimited}, want: http.StatusTooManyRequests},
		{name: "unavailable", raw: "x", src: fakeSource{err: provider.ErrUnavailable}, want: http.StatusBadGateway},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			status, _ := Search(context.Background(), search.New(tc.src), tc.raw)
			if status != tc.want {
				t.Errorf("status = %d, want %d", status, tc.want)
			}
		})
	}
}
