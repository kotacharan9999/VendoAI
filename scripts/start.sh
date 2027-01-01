#!/bin/sh
set -e

echo "Running database migrations..."
alembic upgrade head || echo "migrations skipped or failed, continuing..."

echo "Starting uvicorn on port ${PORT:-8000}..."
exec uvicorn apps.api.main:app --host 0.0.0.0 --port "${PORT:-8000}" --workers 1
