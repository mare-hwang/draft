#!/bin/bash
# Claude Journal System — uninstall
# - Removes cron entries
# - Removes ~/.claude/journal symlink (real data on cloud is preserved)
# - Removes installed slash commands from ~/.claude/commands/
# - Does NOT delete journal data unless --purge given

set -e

PURGE=false
[ "$1" = "--purge" ] && PURGE=true

JOURNAL_DIR="$HOME/.claude/journal"
COMMANDS_DIR="$HOME/.claude/commands"

# Resolve where journal data lives
if [ -L "$JOURNAL_DIR" ]; then
    JOURNAL_ROOT="$(readlink "$JOURNAL_DIR")"
elif [ -d "$JOURNAL_DIR" ]; then
    JOURNAL_ROOT="$JOURNAL_DIR"
else
    echo "❌ $JOURNAL_DIR 가 없습니다. 설치되어 있지 않은 듯합니다."
    exit 1
fi

echo "제거 진행..."
echo "  데이터 위치: $JOURNAL_ROOT"

# Cron
CRON_TMP=$(mktemp)
crontab -l 2>/dev/null | grep -vE "claude/journal|Claude Code journal" > "$CRON_TMP" || true
crontab "$CRON_TMP"
rm "$CRON_TMP"
echo "✓ cron 정리"

# Slash commands
for cmd in journal-daily journal-weekly journal-monthly journal-yearly journal-ask; do
    rm -f "$COMMANDS_DIR/$cmd.md"
done
echo "✓ 슬래시 커맨드 제거"

# Symlink — only remove if it IS a symlink (preserves data)
if [ -L "$JOURNAL_DIR" ]; then
    rm "$JOURNAL_DIR"
    echo "✓ symlink 제거 (실제 데이터는 $JOURNAL_ROOT 에 보존)"
fi

# Purge?
if [ "$PURGE" = "true" ]; then
    echo ""
    echo "⚠️  --purge 모드: 모든 일지 데이터 ($JOURNAL_ROOT) 가 삭제됩니다."
    read -p "정말로 삭제하려면 'yes' 입력: " CONFIRM
    if [ "$CONFIRM" = "yes" ]; then
        rm -rf "$JOURNAL_ROOT"
        echo "✓ 모든 데이터 삭제됨"
    else
        echo "취소됨. 데이터 보존."
    fi
fi

echo ""
echo "✅ 제거 완료. 다시 설치하려면 setup.sh."
