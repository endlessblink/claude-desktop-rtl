#!/usr/bin/env bash
# Desktop-clickable wrapper for the Claude Desktop RTL/Hebrew patch.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_SCRIPT="$SCRIPT_DIR/patch-claude-rtl.sh"

run_patch='cd "$1"
echo "Claude Desktop RTL/Hebrew CSS fix"
echo "This patches Claude Desktop and may ask for your sudo password."
echo
bash "$2"
status=$?
echo
if [[ $status -eq 0 ]]; then
  echo "Done. Fully quit Claude Desktop from the tray, then reopen it."
else
  echo "Failed with exit code $status."
fi
echo
read -r -p "Press Enter to close..."
exit "$status"'

if command -v konsole >/dev/null 2>&1; then
  exec konsole --hold -e bash -lc "$run_patch" _ "$SCRIPT_DIR" "$PATCH_SCRIPT"
fi

if command -v x-terminal-emulator >/dev/null 2>&1; then
  exec x-terminal-emulator -e bash -lc "$run_patch" _ "$SCRIPT_DIR" "$PATCH_SCRIPT"
fi

cd "$SCRIPT_DIR"
bash "$PATCH_SCRIPT"
