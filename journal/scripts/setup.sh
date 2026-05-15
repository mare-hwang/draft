#!/bin/bash
# Claude Journal System — interactive setup
# Runs on macOS (bash 3.2+ / zsh compatible)
# Asks 11 questions, then installs:
#   - journal directory structure (cloud-synced if multi-device)
#   - symlinks (~/.claude/journal, slash commands)
#   - config.env, .device-map
#   - cron entries
#   - templates + slash commands

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
REPO_ROOT="$( cd "$SCRIPT_DIR/.." && pwd )"

JOURNAL_DIR="$HOME/.claude/journal"
COMMANDS_DIR="$HOME/.claude/commands"

# ─── output helpers ───────────────────────────────────────────
b()      { printf "\033[1m%s\033[0m" "$1"; }
green()  { printf "\033[32m%s\033[0m" "$1"; }
yellow() { printf "\033[33m%s\033[0m" "$1"; }
red()    { printf "\033[31m%s\033[0m" "$1"; }
gray()   { printf "\033[90m%s\033[0m" "$1"; }

ask() {
    local q="$1" def="$2" answer
    if [ -n "$def" ]; then
        printf "  %s [%s]: " "$q" "$(gray "$def")"
    else
        printf "  %s: " "$q"
    fi
    read -r answer
    [ -z "$answer" ] && echo "$def" || echo "$answer"
}

ask_yn() {
    local q="$1" def="${2:-y}" answer
    while true; do
        if [ "$def" = "y" ]; then
            printf "  %s [%s/n]: " "$q" "$(green Y)"
        else
            printf "  %s [y/%s]: " "$q" "$(green N)"
        fi
        read -r answer
        answer="${answer:-$def}"
        case "$answer" in
            [yY]*) echo "true"; return ;;
            [nN]*) echo "false"; return ;;
        esac
    done
}

# ─── header ───────────────────────────────────────────────────
cat <<EOF

$(b "Claude Journal System — 설치")

자동화된 업무 일지를 설정합니다. 자동 감지 가능한 항목은 기본값으로 제안됩니다.

EOF

# ─── 1. Device mode ──────────────────────────────────────────
echo "$(b "[1/11]") 기기 모드"
echo "  여러 Mac에서 같은 일지를 공유하시나요?"
MULTI_DEVICE=$(ask_yn "멀티 디바이스 모드?" "n")
echo ""

# ─── 2-3. Shared drive + label (multi only) ──────────────────
SHARED_DRIVE_TYPE="none"
SHARED_DRIVE_PATH=""
THIS_DEVICE=""

if [ "$MULTI_DEVICE" = "true" ]; then
    echo "$(b "[2/11]") 공유 드라이브"

    TYPES=()
    PATHS=()

    if [ -d "$HOME/Library/CloudStorage" ]; then
        GD=$(ls -d "$HOME/Library/CloudStorage"/GoogleDrive-* 2>/dev/null | head -1)
        if [ -n "$GD" ]; then
            GD_SUB=""
            for c in "My Drive" "내 드라이브" "Meu Drive" "Mi unidad" "Mein Drive"; do
                [ -d "$GD/$c" ] && GD_SUB="$c" && break
            done
            TYPES+=("google_drive")
            [ -n "$GD_SUB" ] && PATHS+=("$GD/$GD_SUB") || PATHS+=("$GD")
        fi
        OD=$(ls -d "$HOME/Library/CloudStorage"/OneDrive* 2>/dev/null | head -1)
        if [ -n "$OD" ]; then TYPES+=("onedrive"); PATHS+=("$OD"); fi
    fi

    IC="$HOME/Library/Mobile Documents/com~apple~CloudDocs"
    [ -d "$IC" ] && { TYPES+=("icloud"); PATHS+=("$IC"); }

    DB="$HOME/Dropbox"
    [ -d "$DB" ] && { TYPES+=("dropbox"); PATHS+=("$DB"); }

    echo "  감지된 클라우드:"
    if [ ${#TYPES[@]} -eq 0 ]; then
        echo "    $(yellow "감지된 클라우드 없음. 수동 경로 입력이 필요합니다.")"
    else
        for i in "${!TYPES[@]}"; do
            printf "    %d) %s — %s\n" $((i + 1)) "${TYPES[$i]}" "${PATHS[$i]}"
        done
    fi

    while true; do
        CHOICE=$(ask "사용할 클라우드 번호 또는 절대 경로" "1")
        if [[ "$CHOICE" =~ ^[0-9]+$ ]] && [ "$CHOICE" -ge 1 ] && [ "$CHOICE" -le ${#TYPES[@]} ]; then
            IDX=$((CHOICE - 1))
            SHARED_DRIVE_TYPE="${TYPES[$IDX]}"
            BASE="${PATHS[$IDX]}"
            SHARED_DRIVE_PATH="$BASE/claude/journal"
            break
        elif [ -d "$CHOICE" ]; then
            SHARED_DRIVE_TYPE="custom"
            SHARED_DRIVE_PATH="$CHOICE/claude/journal"
            break
        else
            echo "  $(red "유효하지 않습니다. 1-${#TYPES[@]} 또는 존재하는 경로를 입력하세요.")"
        fi
    done

    echo "  → $SHARED_DRIVE_PATH"
    mkdir -p "$SHARED_DRIVE_PATH"
    echo ""

    echo "$(b "[3/11]") 이 기기 라벨"
    echo "  hostname: $(hostname -s)"
    if [ -f "$SHARED_DRIVE_PATH/.device-map" ]; then
        echo "  기존 등록 기기:"
        grep -v '^#' "$SHARED_DRIVE_PATH/.device-map" 2>/dev/null | sed 's/^/    /'
    fi
    while [ -z "$THIS_DEVICE" ]; do
        THIS_DEVICE=$(ask "이 기기 라벨 (예: 회사mac, 개인mac)" "")
        [ -z "$THIS_DEVICE" ] && echo "  $(red "라벨은 비울 수 없습니다.")"
    done
    echo ""
else
    echo "$(b "[2-3/11]") (싱글 모드 — 공유 드라이브·라벨 스킵)"
    echo ""
fi

# ─── 4. Periods ──────────────────────────────────────────────
echo "$(b "[4/11]") 활성화할 일지 주기"
PERIOD_DAILY=true
echo "  $(gray "일간 — 항상 활성")"
PERIOD_WEEKLY=$(ask_yn "주간 일지?" "n")
PERIOD_MONTHLY=$(ask_yn "월간 일지?" "y")
PERIOD_YEARLY=$(ask_yn "연간 일지?" "y")
echo ""

# ─── 5. Schedule ─────────────────────────────────────────────
echo "$(b "[5/11]") 데일리 작성 시간"
echo "  $(gray "자정(00:00) 권장: 매일 자정에 어제 daily + 활성 주기들 누적 업데이트")"
DAILY_TIME=$(ask "시간 (HH:MM)" "00:00")
[[ ! "$DAILY_TIME" =~ ^[0-9]{2}:[0-9]{2}$ ]] && DAILY_TIME="00:00"
echo ""

# ─── 6. Auto run ─────────────────────────────────────────────
echo "$(b "[6/11]") 자동 실행 (cron)"
echo "  $(gray "off로 두면 슬래시 커맨드 수동 호출만 가능")"
AUTO_RUN=$(ask_yn "자동 실행 활성화?" "y")
echo ""

# ─── 7. Data sources ─────────────────────────────────────────
echo "$(b "[7/11]") 데이터 소스"
echo "  $(gray "독립적으로 켤 수 있음. 연결 안 된 소스는 자동 스킵.")"
SOURCE_TRANSCRIPTS=true
echo "  $(gray "세션 트랜스크립트 — 항상 활성")"
SOURCE_JIRA=$(ask_yn "Jira 연동?" "n")
SOURCE_CONFLUENCE=$(ask_yn "Confluence 연동?" "n")
SOURCE_CALENDAR=$(ask_yn "Google Calendar 연동?" "n")
SOURCE_NOTION=$(ask_yn "Notion 연동?" "n")
SOURCE_SLACK=$(ask_yn "Slack 연동?" "n")
SOURCE_GITHUB=$(ask_yn "GitHub 연동?" "n")
echo ""

# ─── 8. Tags ─────────────────────────────────────────────────
echo "$(b "[8/11]") 태그"
echo "  $(gray "콤마(,)로 구분. 비워두면 추후 config.env에서 편집 가능.")"
TAGS_PRODUCTS=$(ask "프로덕트 (예: Marq AI, MarqFolio)" "")
TAGS_PROJECTS=$(ask "프로젝트 (예: TM-Assistant, Brand Intelligence)" "")
echo ""

# ─── 9. Language ─────────────────────────────────────────────
echo "$(b "[9/11]") 언어"
LANGUAGE=$(ask "일지 본문 언어 (ko/en)" "ko")
[ "$LANGUAGE" != "ko" ] && [ "$LANGUAGE" != "en" ] && LANGUAGE="ko"
echo ""

# ─── 10. Transcript filter ───────────────────────────────────
echo "$(b "[10/11]") 트랜스크립트 필터 (옵션)"
echo "  $(gray "기본: 모든 Claude Code 세션 분석. 개인용/회사용 폴더 분리하려면 활성화.")"
TRANSCRIPT_FILTER_ENABLED=$(ask_yn "필터 활성화?" "n")
TRANSCRIPT_FILTER_INCLUDE_PATHS=""
TRANSCRIPT_FILTER_EXCLUDE_PATHS=""
if [ "$TRANSCRIPT_FILTER_ENABLED" = "true" ]; then
    TRANSCRIPT_FILTER_INCLUDE_PATHS=$(ask "포함할 경로 substring (콤마 구분)" "")
    TRANSCRIPT_FILTER_EXCLUDE_PATHS=$(ask "제외할 경로 substring (콤마 구분)" "")
fi
echo ""

# ─── 11. Confirm ─────────────────────────────────────────────
cat <<EOF
$(b "[11/11] 설정 요약")

  멀티 디바이스    : $MULTI_DEVICE
  공유 드라이브    : $SHARED_DRIVE_TYPE${SHARED_DRIVE_PATH:+ ($SHARED_DRIVE_PATH)}
  이 기기 라벨     : ${THIS_DEVICE:-(싱글 모드)}
  활성 주기        : daily=$PERIOD_DAILY weekly=$PERIOD_WEEKLY monthly=$PERIOD_MONTHLY yearly=$PERIOD_YEARLY
  데일리 시간      : $DAILY_TIME
  자동 실행        : $AUTO_RUN
  외부 소스        : jira=$SOURCE_JIRA confluence=$SOURCE_CONFLUENCE calendar=$SOURCE_CALENDAR notion=$SOURCE_NOTION slack=$SOURCE_SLACK github=$SOURCE_GITHUB
  프로덕트         : $TAGS_PRODUCTS
  프로젝트         : $TAGS_PROJECTS
  언어             : $LANGUAGE
  트랜스크립트 필터: $TRANSCRIPT_FILTER_ENABLED

EOF

CONFIRM=$(ask_yn "위 설정으로 진행할까요?" "y")
[ "$CONFIRM" != "true" ] && { echo "$(yellow "취소되었습니다.")"; exit 0; }

# ─── Apply ───────────────────────────────────────────────────
echo ""
echo "$(b "설치 진행...")"

# Determine journal root
if [ "$MULTI_DEVICE" = "true" ]; then
    JOURNAL_ROOT="$SHARED_DRIVE_PATH"
else
    JOURNAL_ROOT="$JOURNAL_DIR"
fi

mkdir -p "$JOURNAL_ROOT"/{daily,weekly,monthly,yearly,transcripts,templates,scripts,.locks,.logs}

# Symlink ~/.claude/journal -> JOURNAL_ROOT (multi mode only)
if [ "$MULTI_DEVICE" = "true" ]; then
    [ -e "$JOURNAL_DIR" ] && [ ! -L "$JOURNAL_DIR" ] && mv "$JOURNAL_DIR" "$JOURNAL_DIR.bak"
    ln -snf "$JOURNAL_ROOT" "$JOURNAL_DIR"
    echo "$(green ✓) symlink ~/.claude/journal → $JOURNAL_ROOT"
fi

# Slash commands
mkdir -p "$COMMANDS_DIR"
for cmd in journal-daily journal-monthly journal-yearly journal-ask; do
    cp "$REPO_ROOT/commands/$cmd.md" "$COMMANDS_DIR/$cmd.md"
done
[ "$PERIOD_WEEKLY" = "true" ] && cp "$REPO_ROOT/commands/journal-weekly.md" "$COMMANDS_DIR/journal-weekly.md"
echo "$(green ✓) 슬래시 커맨드 → $COMMANDS_DIR"

# Templates
cp "$REPO_ROOT/templates/daily.md" "$JOURNAL_ROOT/templates/daily.md"
[ "$PERIOD_WEEKLY" = "true" ]  && cp "$REPO_ROOT/templates/weekly.md"  "$JOURNAL_ROOT/templates/weekly.md"
[ "$PERIOD_MONTHLY" = "true" ] && cp "$REPO_ROOT/templates/monthly.md" "$JOURNAL_ROOT/templates/monthly.md"
[ "$PERIOD_YEARLY" = "true" ]  && cp "$REPO_ROOT/templates/yearly.md"  "$JOURNAL_ROOT/templates/yearly.md"
echo "$(green ✓) 템플릿 → $JOURNAL_ROOT/templates"

# Scripts
for s in mirror-transcripts.sh run-journal-update.sh uninstall.sh; do
    cp "$REPO_ROOT/scripts/$s" "$JOURNAL_ROOT/scripts/$s"
    chmod +x "$JOURNAL_ROOT/scripts/$s"
done
echo "$(green ✓) 런타임 스크립트 → $JOURNAL_ROOT/scripts"

# config.env
CONFIG="$JOURNAL_ROOT/config.env"
cat > "$CONFIG" <<EOF
# Claude Journal System — generated by setup.sh on $(date)
MULTI_DEVICE=$MULTI_DEVICE
THIS_DEVICE="$THIS_DEVICE"
SHARED_DRIVE_TYPE=$SHARED_DRIVE_TYPE
SHARED_DRIVE_PATH="$SHARED_DRIVE_PATH"

PERIOD_DAILY=$PERIOD_DAILY
PERIOD_WEEKLY=$PERIOD_WEEKLY
PERIOD_MONTHLY=$PERIOD_MONTHLY
PERIOD_YEARLY=$PERIOD_YEARLY

DAILY_TIME=$DAILY_TIME
AUTO_RUN=$AUTO_RUN

SOURCE_TRANSCRIPTS=$SOURCE_TRANSCRIPTS
SOURCE_JIRA=$SOURCE_JIRA
SOURCE_CONFLUENCE=$SOURCE_CONFLUENCE
SOURCE_CALENDAR=$SOURCE_CALENDAR
SOURCE_NOTION=$SOURCE_NOTION
SOURCE_SLACK=$SOURCE_SLACK
SOURCE_GITHUB=$SOURCE_GITHUB

TAGS_PRODUCTS="$TAGS_PRODUCTS"
TAGS_PROJECTS="$TAGS_PROJECTS"

LANGUAGE=$LANGUAGE

TRANSCRIPT_FILTER_ENABLED=$TRANSCRIPT_FILTER_ENABLED
TRANSCRIPT_FILTER_INCLUDE_PATHS="$TRANSCRIPT_FILTER_INCLUDE_PATHS"
TRANSCRIPT_FILTER_EXCLUDE_PATHS="$TRANSCRIPT_FILTER_EXCLUDE_PATHS"
EOF
echo "$(green ✓) config → $CONFIG"

# .device-map (multi only)
if [ "$MULTI_DEVICE" = "true" ]; then
    HOSTNAME=$(hostname -s)
    DEVICE_MAP="$JOURNAL_ROOT/.device-map"
    [ ! -f "$DEVICE_MAP" ] && echo "# hostname=label" > "$DEVICE_MAP"
    if grep -q "^$HOSTNAME=" "$DEVICE_MAP" 2>/dev/null; then
        sed -i.bak "s/^$HOSTNAME=.*/$HOSTNAME=$THIS_DEVICE/" "$DEVICE_MAP"
        rm -f "$DEVICE_MAP.bak"
    else
        echo "$HOSTNAME=$THIS_DEVICE" >> "$DEVICE_MAP"
    fi
    mkdir -p "$JOURNAL_ROOT/transcripts/$THIS_DEVICE"
    echo "$(green ✓) device-map: $HOSTNAME=$THIS_DEVICE"
fi

# Cron
if [ "$AUTO_RUN" = "true" ]; then
    CLAUDE_BIN=$(which claude 2>/dev/null)
    [ -z "$CLAUDE_BIN" ] && CLAUDE_BIN="$HOME/.local/bin/claude"
    if [ ! -x "$CLAUDE_BIN" ]; then
        echo "$(yellow "⚠️  claude 바이너리 못 찾음. cron 스킵. PATH 확인 후 설정 변경 시 setup.sh --update 재실행.")"
    else
        HOUR=${DAILY_TIME%:*}
        MIN=${DAILY_TIME#*:}
        SCRIPTS="$JOURNAL_ROOT/scripts"
        CRON_TMP=$(mktemp)
        crontab -l 2>/dev/null | grep -vE "claude/journal|Claude Code journal" > "$CRON_TMP" || true
        echo "# Claude Code journal system" >> "$CRON_TMP"
        if [ "$MULTI_DEVICE" = "true" ]; then
            echo "0 * * * * \"$SCRIPTS/mirror-transcripts.sh\"" >> "$CRON_TMP"
        fi
        echo "$MIN $HOUR * * * \"$SCRIPTS/run-journal-update.sh\"" >> "$CRON_TMP"
        crontab "$CRON_TMP"
        rm "$CRON_TMP"
        echo "$(green ✓) cron 등록 (실행 시간 $DAILY_TIME)"
    fi
fi

# ─── Done ────────────────────────────────────────────────────
cat <<EOF

$(green "✅ 설치 완료")

  일지 위치        : $JOURNAL_ROOT
  슬래시 커맨드    : $COMMANDS_DIR
  설정 파일        : $CONFIG

다음 액션:
  • 즉시 시범 실행 : $(b "claude -p '/journal-daily'")
  • 회상 검색      : $(b "claude -p '/journal-ask 지난주에 뭐했지?'")
  • 설정 변경      : $(b "vi $CONFIG") 후 $(b "bash $SCRIPT_DIR/setup.sh --update")
  • 제거           : $(b "bash $JOURNAL_ROOT/scripts/uninstall.sh")
EOF

if [ "$MULTI_DEVICE" = "true" ]; then
    cat <<EOF
  • 다른 Mac 셋업  : 그 Mac에서 이 repo를 clone한 뒤 $(b "bash scripts/setup.sh").
                     같은 공유 드라이브 경로 + 다른 라벨로 입력하면 자동 통합.
EOF
fi
echo ""
