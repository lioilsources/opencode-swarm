---
name: python-ml
description: Python conventions for data/ML/ETL code — uv or venv environments, pytest, typing, pathlib, pandas/polars, no network in tests, reproducible seeds. Use when writing or changing Python code.
---
# Python / ML conventions

## Environment
- Use the repo's tool: `uv` (`uv run pytest`, `uv add pkg`) if `uv.lock` exists, else the existing `.venv`/`requirements*.txt`. Never `pip install` into the system interpreter.
- Python ≥ 3.11 syntax (`list[int]`, `X | None`, `match`).

## Code
- Type hints on every public function; dataclasses (`@dataclass(frozen=True)`) for records.
- `pathlib.Path` for files, `encoding="utf-8"` explicitly, `csv`/`json` from stdlib before adding dependencies.
- Pure functions for transforms (`parse → clean → aggregate → write`), I/O at the edges.
- Logging via `logging.getLogger(__name__)`, never `print` in library code.
- ML: fixed seeds (`random`, `numpy`, `torch`), configs as dataclasses/YAML, no GPU assumptions in tests.

## Tests
- pytest, files `tests/test_*.py`, fixtures for sample data, `tmp_path` for files, `pytest.mark.parametrize` for tables.
- No network, no GPU, < 1 s per test; mark slow ones `@pytest.mark.slow`.
- Commands: `python -m pytest -q`, narrow with `-k name` or a file path; lint `ruff check .`.
