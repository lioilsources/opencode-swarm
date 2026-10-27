#!/bin/sh
# Run inside the working copy (= starter + agent changes). $1 = example dir.
set -e
cp "$1/tests/notes_test.go" ./notes_test.go
go mod tidy >/dev/null
go vet ./...
go test -count=1 ./...
