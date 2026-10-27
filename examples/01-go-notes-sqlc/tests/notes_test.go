package notes

import (
	"bytes"
	"context"
	"database/sql"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	_ "modernc.org/sqlite"
)

type note struct {
	ID        int64  `json:"id"`
	Title     string `json:"title"`
	Body      string `json:"body"`
	CreatedAt string `json:"created_at"`
}

func newTestServer(t *testing.T) http.Handler {
	t.Helper()
	db, err := sql.Open("sqlite", "file:"+t.TempDir()+"/notes.db")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { db.Close() })
	ctx := context.Background()
	if err := Migrate(ctx, db); err != nil {
		t.Fatalf("migrate: %v", err)
	}
	if err := Migrate(ctx, db); err != nil {
		t.Fatalf("second migrate must be a no-op: %v", err)
	}
	return NewServer(db)
}

func do(t *testing.T, h http.Handler, method, path, body string) *httptest.ResponseRecorder {
	t.Helper()
	var r *http.Request
	if body != "" {
		r = httptest.NewRequest(method, path, bytes.NewBufferString(body))
		r.Header.Set("Content-Type", "application/json")
	} else {
		r = httptest.NewRequest(method, path, nil)
	}
	w := httptest.NewRecorder()
	h.ServeHTTP(w, r)
	if ct := w.Header().Get("Content-Type"); !strings.HasPrefix(ct, "application/json") {
		t.Errorf("%s %s: Content-Type = %q, want application/json", method, path, ct)
	}
	return w
}

func TestCreateAndGet(t *testing.T) {
	h := newTestServer(t)
	w := do(t, h, "POST", "/notes", `{"title":"  Hello  ","body":"world"}`)
	if w.Code != http.StatusCreated {
		t.Fatalf("POST status = %d, body %s", w.Code, w.Body)
	}
	var n note
	if err := json.Unmarshal(w.Body.Bytes(), &n); err != nil {
		t.Fatal(err)
	}
	if n.ID <= 0 || n.Title != "Hello" || n.Body != "world" || n.CreatedAt == "" {
		t.Fatalf("unexpected note %+v", n)
	}
	w = do(t, h, "GET", "/notes/1", "")
	if w.Code != http.StatusOK {
		t.Fatalf("GET status = %d", w.Code)
	}
	var got note
	json.Unmarshal(w.Body.Bytes(), &got)
	if got != n {
		t.Fatalf("GET = %+v, want %+v", got, n)
	}
}

func TestListOrdered(t *testing.T) {
	h := newTestServer(t)
	w := do(t, h, "GET", "/notes", "")
	if w.Code != 200 || strings.TrimSpace(w.Body.String()) != "[]" {
		t.Fatalf("empty list = %d %q, want 200 []", w.Code, w.Body)
	}
	for _, title := range []string{"a", "b", "c"} {
		do(t, h, "POST", "/notes", `{"title":"`+title+`"}`)
	}
	w = do(t, h, "GET", "/notes", "")
	var list []note
	if err := json.Unmarshal(w.Body.Bytes(), &list); err != nil {
		t.Fatal(err)
	}
	if len(list) != 3 || list[0].Title != "a" || list[2].Title != "c" || list[0].ID >= list[1].ID {
		t.Fatalf("list = %+v", list)
	}
}

func TestValidation(t *testing.T) {
	h := newTestServer(t)
	cases := []struct {
		name, method, path, body string
		want                     int
	}{
		{"missing title", "POST", "/notes", `{"body":"x"}`, 400},
		{"blank title", "POST", "/notes", `{"title":"   "}`, 400},
		{"too long", "POST", "/notes", `{"title":"` + strings.Repeat("x", 201) + `"}`, 400},
		{"max length ok", "POST", "/notes", `{"title":"` + strings.Repeat("x", 200) + `"}`, 201},
		{"bad json", "POST", "/notes", `{"title":`, 400},
		{"not found", "GET", "/notes/999", "", 404},
		{"bad id", "GET", "/notes/abc", "", 400},
		{"zero id", "GET", "/notes/0", "", 400},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			w := do(t, h, tc.method, tc.path, tc.body)
			if w.Code != tc.want {
				t.Fatalf("status = %d, want %d (body %s)", w.Code, tc.want, w.Body)
			}
			if tc.want >= 400 {
				var e map[string]string
				if json.Unmarshal(w.Body.Bytes(), &e) != nil || e["error"] == "" {
					t.Fatalf("error body = %s, want {\"error\": ...}", w.Body)
				}
			}
		})
	}
}
