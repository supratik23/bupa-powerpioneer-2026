#!/usr/bin/env bash
set -e

PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
export PYTHONPATH="${PROJECT_DIR}/langgraph-agent:${PROJECT_DIR}${PYTHONPATH:+:${PYTHONPATH}}"

exec uvicorn app.main:app --host 0.0.0.0 --port 8001
