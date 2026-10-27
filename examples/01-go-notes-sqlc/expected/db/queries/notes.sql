-- name: CreateNote :one
INSERT INTO notes (title, body) VALUES (?, ?)
RETURNING id, title, body, created_at;

-- name: GetNote :one
SELECT id, title, body, created_at FROM notes WHERE id = ?;

-- name: ListNotes :many
SELECT id, title, body, created_at FROM notes ORDER BY id;
