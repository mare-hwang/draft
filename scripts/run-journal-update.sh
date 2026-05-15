#!/bin/bash
# Nightly journal update — triggered by cron at $DAILY_TIME.
# Writes yesterday's daily, then accumulates weekly/monthly/yearly rollups
# so any view is always up to date.

set -e

JOURNAL_ROOT="$HOME/.claude/journal"
[ -L "$JOURNAL_ROOT" ] && JOURNAL_ROOT="$(readlink "$JOURNAL_ROOT")"
CONFIG="$JOURNAL_ROOT/config.env"

[ ! -f "$CONFIG" ] && exit 0
# shellcheck disable=SC1090
source "$CONFIG"

LOG="$JOURNAL_ROOT/.logs/journal.log"
mkdir -p "$(dirname "$LOG")"

# At 00:00 the clock just rolled to a new day — yesterday is the day we record.
# (When daily_time is something else, still pick yesterday relative to NOW, since
#  the user typically wants the day that just ended.)
YESTERDAY=$(date -v -1d +%Y-%m-%d)
WEEK=$(date -v -1d +%G-W%V)
MONTH=$(date -v -1d +%Y-%m)
YEAR=$(date -v -1d +%Y)

CLAUDE_BIN=$(which claude 2>/dev/null)
[ -z "$CLAUDE_BIN" ] && CLAUDE_BIN="$HOME/.local/bin/claude"

if [ ! -x "$CLAUDE_BIN" ]; then
    echo "[$(date)] ERROR: claude binary not found at $CLAUDE_BIN" >> "$LOG"
    exit 1
fi

cd "$HOME"

{
    echo ""
    echo "==================== $(date) ===================="
    echo "Target: daily=$YESTERDAY week=$WEEK monthly=$MONTH yearly=$YEAR"
    echo "Periods enabled: daily=$PERIOD_DAILY weekly=$PERIOD_WEEKLY monthly=$PERIOD_MONTHLY yearly=$PERIOD_YEARLY"
} >> "$LOG"

# daily — always (gate on PERIOD_DAILY just for completeness)
if [ "${PERIOD_DAILY:-true}" = "true" ]; then
    if ! "$CLAUDE_BIN" -p "/journal-daily $YESTERDAY" >> "$LOG" 2>&1; then
        echo "[$(date)] daily failed — skipping rollups" >> "$LOG"
        exit 0
    fi
fi

# weekly
if [ "${PERIOD_WEEKLY:-false}" = "true" ]; then
    "$CLAUDE_BIN" -p "/journal-weekly $WEEK" >> "$LOG" 2>&1 || echo "[$(date)] weekly failed" >> "$LOG"
fi

# monthly
if [ "${PERIOD_MONTHLY:-false}" = "true" ]; then
    "$CLAUDE_BIN" -p "/journal-monthly $MONTH" >> "$LOG" 2>&1 || echo "[$(date)] monthly failed" >> "$LOG"
fi

# yearly
if [ "${PERIOD_YEARLY:-false}" = "true" ]; then
    "$CLAUDE_BIN" -p "/journal-yearly $YEAR" >> "$LOG" 2>&1 || echo "[$(date)] yearly failed" >> "$LOG"
fi

echo "[$(date)] === update done ===" >> "$LOG"
