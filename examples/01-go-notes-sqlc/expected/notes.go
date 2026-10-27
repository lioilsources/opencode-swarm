// Package notes is a tiny JSON notes service backed by SQLite via sqlc-style queries.
package notes

import (
	"database/sql"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"strconv"
	"strings"

	"example.com/notes/internal/db"
)

const maxTitle = 200

type server struct{ q *db.Queries }

// NewServer returns the HTTP handler of the notes service.
func NewServer(conn *sql.DB) http.Handler {
	s := &server{q: db.New(conn)}
	mux := http.NewServeMux()
	mux.HandleFunc("POST /notes", s.create)
	mux.HandleFunc("GET /notes", s.list)
	mux.HandleFunc("GET /notes/{id}", s.get)
	return mux
}

func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	json.NewEncoder(w).Encode(v)
}

func writeErr(w http.ResponseWriter, status int, msg string) {
	writeJSON(w, status, map[string]string{"error": msg})
}

func (s *server) create(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Title string `json:"title"`
		Body  string `json:"body"`
	}
	if err := json.NewDecoder(r.Body).Decode(&in); err != nil {
		writeErr(w, http.StatusBadRequest, "invalid JSON")
		return
	}
	in.Title = strings.TrimSpace(in.Title)
	switch {
	case in.Title == "":
		writeErr(w, http.StatusBadRequest, "title is required")
		return
	case len([]rune(in.Title)) > maxTitle:
		writeErr(w, http.StatusBadRequest, "title is longer than 200 characters")
		return
	}
	n, err := s.q.CreateNote(r.Context(), db.CreateNoteParams{Title: in.Title, Body: in.Body})
	if err != nil {
		log.Printf("create note: %v", err)
		writeErr(w, http.StatusInternalServerError, "internal error")
		return
	}
	writeJSON(w, http.StatusCreated, n)
}

func (s *server) get(w http.ResponseWriter, r *http.Request) {
	id, err := strconv.ParseInt(r.PathValue("id"), 10, 64)
	if err != nil || id <= 0 {
		writeErr(w, http.StatusBadRequest, "id must be a positive integer")
		return
	}
	n, err := s.q.GetNote(r.Context(), id)
	if errors.Is(err, sql.ErrNoRows) {
		writeErr(w, http.StatusNotFound, "note not found")
		return
	}
	if err != nil {
		log.Printf("get note %d: %v", id, err)
		writeErr(w, http.StatusInternalServerError, "internal error")
		return
	}
	writeJSON(w, http.StatusOK, n)
}

func (s *server) list(w http.ResponseWriter, r *http.Request) {
	notes, err := s.q.ListNotes(r.Context())
	if err != nil {
		log.Printf("list notes: %v", err)
		writeErr(w, http.StatusInternalServerError, "internal error")
		return
	}
	writeJSON(w, http.StatusOK, notes)
}
