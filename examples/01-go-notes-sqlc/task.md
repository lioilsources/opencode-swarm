# Notes HTTP service (Go + sqlc + SQLite)

Build a tiny JSON HTTP service for notes in the root package `notes` (module `example.com/notes`).

## Required API (tests depend on these exact names)
```go
// Migrate applies db/migrations/*.up.sql (embed them with go:embed) in order. Idempotent.
func Migrate(ctx context.Context, db *sql.DB) error
// NewServer returns the HTTP handler.
func NewServer(db *sql.DB) http.Handler
```

## Endpoints
| Method & path | Request | Response |
|---|---|---|
| `POST /notes` | `{"title": "...", "body": "..."}` | `201` + note JSON |
| `GET /notes/{id}` | – | `200` + note JSON, `404` if missing, `400` if id is not a positive integer |
| `GET /notes` | – | `200` + JSON array of notes ordered by `id` ascending (`[]` when empty) |

Note JSON: `{"id": 1, "title": "...", "body": "...", "created_at": "2026-01-02T03:04:05Z"}`.

Validation: `title` is required, trimmed, at most 200 characters → otherwise `400` with `{"error": "<message>"}`. Malformed JSON → `400`.
All responses have `Content-Type: application/json`.

## Constraints
- Data access through sqlc-style code in `internal/db` generated from `db/queries/notes.sql` (`sqlc generate`). If `sqlc` is not installed, hand-write the same shape (`Queries`, `New(DBTX)`, one method per query).
- SQLite driver: `modernc.org/sqlite` (driver name `sqlite`), already in `go.mod`.
- `Migrate` must be safe to call twice (track applied versions or use `IF NOT EXISTS`).

## Done when
`go mod tidy && go test ./...` passes with `tests/notes_test.go` copied to the module root.
