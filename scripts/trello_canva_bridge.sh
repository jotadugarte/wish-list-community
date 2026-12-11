#!/usr/bin/env bash
# Trello -> Canva export bridge (bash entrypoint for cloud agents).
# Wraps scripts/trello_canva_bridge.py — see that file header for env vars / parser rules.
#
# Owner intent: Backlog cards on Estatus Amanee App (AREElXrP) with a Canva link
# are design work. Export ALL pages; keep order; attach Ñata page labels from card text.
#
# Examples:
#   ./scripts/trello_canva_bridge.sh refresh
#   ./scripts/trello_canva_bridge.sh export --design-id DAHc5ksKnoE --page-label 1=Dashboard
#   ./scripts/trello_canva_bridge.sh from-trello --card https://trello.com/c/SHORT/...
#   ./scripts/trello_canva_bridge.sh watch-backlog
#   ./scripts/trello_canva_bridge.sh watch-backlog --export
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec python3 "$ROOT/scripts/trello_canva_bridge.py" "$@"
