#!/bin/sh
set -e
mkdir -p tests && cp "$1/tests/test_pipeline.py" tests/
python3 -m pytest -q tests/test_pipeline.py
