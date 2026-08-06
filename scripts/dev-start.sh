#!/usr/bin/env bash
# Idempotent start script for the TeamWorks dev environment.
# Launches the Firebase Firestore emulator and a static web server in the
# background, waits until both are reachable, then returns. Safe to run
# repeatedly: it skips any service that is already responding.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

LOG_DIR="/tmp/teamworks"
mkdir -p "$LOG_DIR"

WEB_URL="http://127.0.0.1:8000/index.html"
FIRESTORE_URL="http://127.0.0.1:8080/"

is_up() { curl -sf -o /dev/null "$1" >/dev/null 2>&1; }

if is_up "$FIRESTORE_URL"; then
  echo "Firestore emulator already running."
else
  echo "Starting Firestore emulator..."
  nohup npx firebase emulators:start --only firestore --project demo-teamworks \
    >"$LOG_DIR/firestore-emulator.log" 2>&1 &
fi

if is_up "$WEB_URL"; then
  echo "Web server already running."
else
  echo "Starting static web server on :8000..."
  nohup npx http-server -p 8000 -c-1 -a 0.0.0.0 . \
    >"$LOG_DIR/web-server.log" 2>&1 &
fi

echo "Waiting for services to become ready..."
for _ in $(seq 1 90); do
  if is_up "$WEB_URL" && is_up "$FIRESTORE_URL"; then
    echo "TeamWorks is ready:"
    echo "  App:            http://localhost:8000/index.html"
    echo "  Firestore:      http://127.0.0.1:8080"
    echo "  Emulator UI:    http://127.0.0.1:4000"
    exit 0
  fi
  sleep 2
done

echo "Timed out waiting for services. Recent logs:" >&2
tail -n 40 "$LOG_DIR"/firestore-emulator.log "$LOG_DIR"/web-server.log 2>/dev/null >&2 || true
exit 1
