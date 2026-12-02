#!/bin/bash
# Build the game and launch it, replacing any copy already running.
#   ./scripts/play.sh            build, then launch
#   ./scripts/play.sh --no-build launch the last build as it is
set -euo pipefail
cd "$(dirname "$0")/.."

APP="dist/Train to Zone.app"

if [[ "${1:-}" != "--no-build" ]]; then
    ./scripts/make-app.sh
fi

if [[ ! -d "$APP" ]]; then
    echo "No build at $APP. Run without --no-build first." >&2
    exit 1
fi

# Ask a running copy to quit so the new build is the one that opens. A battle in progress is lost.
if pgrep -xq TrainToZone; then
    osascript -e 'tell application id "local.traintozone" to quit' >/dev/null 2>&1 || true
    for _ in {1..30}; do pgrep -xq TrainToZone || break; sleep 0.1; done
    pkill -x TrainToZone 2>/dev/null || true
fi

open "$APP"
