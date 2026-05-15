#!/bin/bash
# Mirror local Claude Code session transcripts to the shared journal/transcripts/<device>/.
# Multi-device mode only. Hourly via cron.

set -e

JOURNAL_ROOT="$HOME/.claude/journal"
[ -L "$JOURNAL_ROOT" ] && JOURNAL_ROOT="$(readlink "$JOURNAL_ROOT")"
CONFIG="$JOURNAL_ROOT/config.env"

[ ! -f "$CONFIG" ] && exit 0
# shellcheck disable=SC1090
source "$CONFIG"

[ "$MULTI_DEVICE" != "true" ] && exit 0

LOG="$JOURNAL_ROOT/.logs/mirror.log"
mkdir -p "$(dirname "$LOG")"

PROJECTS_DIR="$HOME/.claude/projects"
[ ! -d "$PROJECTS_DIR" ] && exit 0

HOSTNAME=$(hostname -s)
DEVICE=$(grep "^$HOSTNAME=" "$JOURNAL_ROOT/.device-map" 2>/dev/null | cut -d= -f2)

if [ -z "$DEVICE" ]; then
    echo "[$(date)] ERROR: hostname '$HOSTNAME' not registered in .device-map" >> "$LOG"
    exit 1
fi

TARGET="$JOURNAL_ROOT/transcripts/$DEVICE"
mkdir -p "$TARGET"

cd "$PROJECTS_DIR"
COUNT=0
SKIPPED=0
while IFS= read -r f; do
    # Optional include/exclude filter
    if [ "${TRANSCRIPT_FILTER_ENABLED:-false}" = "true" ]; then
        if [ -n "${TRANSCRIPT_FILTER_INCLUDE_PATHS:-}" ]; then
            MATCH=false
            OLDIFS="$IFS"; IFS=','
            for p in $TRANSCRIPT_FILTER_INCLUDE_PATHS; do
                p=$(echo "$p" | xargs)
                [ -n "$p" ] && case "$f" in *"$p"*) MATCH=true ;; esac
            done
            IFS="$OLDIFS"
            if [ "$MATCH" = "false" ]; then SKIPPED=$((SKIPPED + 1)); continue; fi
        fi
        if [ -n "${TRANSCRIPT_FILTER_EXCLUDE_PATHS:-}" ]; then
            EXC_HIT=false
            OLDIFS="$IFS"; IFS=','
            for p in $TRANSCRIPT_FILTER_EXCLUDE_PATHS; do
                p=$(echo "$p" | xargs)
                [ -n "$p" ] && case "$f" in *"$p"*) EXC_HIT=true ;; esac
            done
            IFS="$OLDIFS"
            if [ "$EXC_HIT" = "true" ]; then SKIPPED=$((SKIPPED + 1)); continue; fi
        fi
    fi
    DEST="$TARGET/${f#./}"
    mkdir -p "$(dirname "$DEST")"
    rsync -aq "$f" "$DEST"
    COUNT=$((COUNT + 1))
done < <(find . -name '*.jsonl' -mtime -1 -type f 2>/dev/null)

echo "[$(date)] mirrored $COUNT, skipped $SKIPPED → $TARGET" >> "$LOG"
