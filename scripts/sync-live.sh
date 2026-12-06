#!/usr/bin/env bash
# Safely sync changed files from the fork repo to the live Quickshell tree
# without overwriting files containing live kit/serp-skin/celestia/vm-patch hunks.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)/.config/quickshell/angelos"
LIVE="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/angelos"
DRY_RUN=0
DO_CHECK=0
DO_RESTART=0
while (($#)); do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --check) DO_CHECK=1 ;;
        --restart) DO_RESTART=1 ;;
        -h|--help)
            echo "Usage: sync-live.sh [--dry-run] [--check] [--restart]"
            exit 0 ;;
        *)
            echo "Unknown option: $1" >&2
            exit 2 ;;
    esac
    shift
done

PROTECTED=(
    "shell.qml"
    "services/Sounds.qml"
    "modules/background/Background.qml"
)

is_protected() {
    local rel="$1"
    for p in "${PROTECTED[@]}"; do
        [ "$rel" = "$p" ] && return 0
    done
    if [ -f "$LIVE/$rel" ] && grep -qE "serp-skin|celestia|vm-patch" "$LIVE/$rel" 2>/dev/null; then
        return 0
    fi
    return 1
}

copied=0
skipped=0
while IFS= read -r -d '' src; do
    rel="${src#"$REPO/"}"
    dst="$LIVE/$rel"
    if [ -f "$dst" ] && cmp -s "$src" "$dst"; then
        continue
    fi
    if is_protected "$rel"; then
        echo "SKIP (live patch/protected): $rel"
        skipped=$((skipped + 1))
        continue
    fi
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "WOULD COPY: $rel"
    else
        mkdir -p "$(dirname "$dst")"
        cp -p "$src" "$dst"
        echo "COPIED: $rel"
    fi
    copied=$((copied + 1))
done < <(find "$REPO" -type f -not -path '*/__pycache__/*' -not -name '*.pyc' -print0)

echo "sync-live: $copied synced, $skipped skipped (protected/live-patched)"

if [ "$DRY_RUN" -eq 0 ] && [ "$DO_CHECK" -eq 1 ]; then
    if [ -f "$LIVE/scripts/qml-check.sh" ]; then
        bash "$LIVE/scripts/qml-check.sh" "$LIVE"
    else
        echo "sync-live: qml-check.sh not found in $LIVE/scripts" >&2
        exit 1
    fi
fi

if [ "$DRY_RUN" -eq 0 ] && [ "$DO_RESTART" -eq 1 ]; then
    if [ "$copied" -gt 0 ]; then
        "$LIVE/bin/angelos" restart
    else
        echo "sync-live: nothing changed, restart skipped"
    fi
fi
