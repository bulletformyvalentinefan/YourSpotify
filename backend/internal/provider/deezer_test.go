package provider

import (
	"context"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"testing"
)

func testClient(t *testing.T, handler http.Handler) *Client {
	t.Helper()
	server := httptest.NewServer(handler)
	t.Cleanup(server.Close)

	client := New(server.Client())
	client.baseURL = server.URL
	client.retryWait = 0
	return client
}

func TestSearchMapsTracks(t *testing.T) {
	client := testClient(t, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if got := r.URL.Query().Get("q"); got != "billie jean" {
			t.Errorf("q = %q, want %q", got, "billie jean")
		}
		if got := r.URL.Query().Get("limit"); got != "25" {
			t.Errorf("limit = %q, want %q", got, "25")
		}
		io.WriteString(w, `{"data":[{"id":1,"title":"Billie Jean","rank":971418,"duration":293,"preview":"https://p/1.mp3","artist":{"name":"Michael Jackson"},"album":{"title":"Thriller","cover":"https://c/1.jpg","cover_medium":"https://c/1m.jpg"}}]}`)
	}))

	tracks, err := client.Search(context.Background(), "billie jean", 25)
	if err != nil {
		t.Fatalf("Search() error = %v", err)
	}
	if len(tracks) != 1 {
		t.Fatalf("len(tracks) = %d, want 1", len(tracks))
	}
	got := tracks[0]
	if got.Title != "Billie Jean" || got.Artist != "Michael Jackson" || got.Album != "Thriller" {
		t.Errorf("unexpected track = %+v", got)
	}
	if got.Cover != "https://c/1m.jpg" {
		t.Errorf("cover = %q, want medium cover", got.Cover)
	}
	if got.Rank != 971418 || got.Duration != 293 || got.Preview != "https://p/1.mp3" {
		t.Errorf("unexpected numeric fields = %+v", got)
	}
}

func TestSearchFallsBackToSmallCover(t *testing.T) {
	client := testClient(t, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		io.WriteString(w, `{"data":[{"id":1,"album":{"cover":"https://c/1.jpg"}}]}`)
	}))

	tracks, err := client.Search(context.Background(), "x", 25)
	if err != nil {
		t.Fatalf("Search() error = %v", err)
	}
	if tracks[0].Cover != "https://c/1.jpg" {
		t.Errorf("cover = %q, want fallback cover", tracks[0].Cover)
	}
}

func TestSearchRateLimitWithHTTP200(t *testing.T) {
	client := testClient(t, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		io.WriteString(w, `{"error":{"type":"Exception","message":"Quota limit exceeded","code":4}}`)
	}))

	_, err := client.Search(context.Background(), "x", 25)
	if !errors.Is(err, ErrRateLimited) {
		t.Fatalf("Search() error = %v, want ErrRateLimited", err)
	}
}

func TestSearchMalformedJSON(t *testing.T) {
	client := testClient(t, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		io.WriteString(w, `{"data":`)
	}))

	_, err := client.Search(context.Background(), "x", 25)
	if !errors.Is(err, ErrUnavailable) {
		t.Fatalf("Search() error = %v, want ErrUnavailable", err)
	}
}

func TestSearchRetriesWhenBusy(t *testing.T) {
	calls := 0
	client := testClient(t, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		calls++
		if calls == 1 {
			io.WriteString(w, `{"error":{"message":"Service busy","code":700}}`)
			return
		}
		io.WriteString(w, `{"data":[{"id":1,"title":"Retry","preview":"https://p/1.mp3"}]}`)
	}))

	tracks, err := client.Search(context.Background(), "x", 25)
	if err != nil {
		t.Fatalf("Search() error = %v", err)
	}
	if calls != 2 {
		t.Errorf("calls = %d, want 2", calls)
	}
	if len(tracks) != 1 || tracks[0].Title != "Retry" {
		t.Errorf("unexpected tracks = %+v", tracks)
	}
}

func TestSearchServerError(t *testing.T) {
	client := testClient(t, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusBadGateway)
	}))

	_, err := client.Search(context.Background(), "x", 25)
	if !errors.Is(err, ErrUnavailable) {
		t.Fatalf("Search() error = %v, want ErrUnavailable", err)
	}
}
