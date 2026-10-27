---
name: go-backend
description: Go backend conventions for this swarm — HTTP handlers (net/http, chi), sqlc + golang-migrate data layer, SQLite/Postgres, table-driven tests with httptest. Use when writing or changing Go code.
---
# Go backend conventions

## Layout
- `cmd/<app>/main.go` — wiring only (flags/env, DB open, server start).
- `internal/<domain>/` — logic; `internal/db/` — sqlc output (generated, never hand-edit if `sqlc` exists).
- `db/migrations/NNNN_name.up.sql` / `.down.sql` — golang-migrate; `db/queries/*.sql` — sqlc queries.

## Data layer (sqlc)
- Write the query in `db/queries/<table>.sql` with a name comment: `-- name: CreateNote :one`.
- Regenerate: `sqlc generate` (config `sqlc.yaml`). If the binary is missing, hand-write code that mirrors sqlc output: a `Queries` struct with `New(db DBTX) *Queries`, one method per query, params struct `<Query>Params`.
- Every schema change = new migration pair; never edit an applied migration.
- SQLite in tests: `modernc.org/sqlite` (pure Go, no cgo), DSN `file::memory:?cache=shared` or `t.TempDir()`.

## HTTP
- Handlers return JSON via a small helper; set `Content-Type: application/json`.
- Validate input → 400 with `{"error": "..."}`; not found → 404; never leak internal errors (log them, return 500).
- Use `http.NewServeMux` patterns (`"GET /notes/{id}"`, Go ≥1.22) unless the repo already uses chi.
- Pass `r.Context()` to every DB call.

## Errors & style
- Wrap with context: `fmt.Errorf("load note %d: %w", id, err)`; compare with `errors.Is/As`.
- No globals for state; constructor injection (`NewServer(q *db.Queries) *Server`).
- `gofmt` clean, `go vet` clean. Keep functions < ~60 lines.

## Tests
- Table-driven, `t.Run(tc.name, ...)`, `t.Parallel()` where safe.
- HTTP: `httptest.NewRecorder()` / `httptest.NewServer()`; assert status, headers and decoded JSON.
- Commands: `go test ./...`; narrow with `go test ./internal/x -run '^TestFoo$' -count=1`.
