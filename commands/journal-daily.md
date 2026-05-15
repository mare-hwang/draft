---
description: 일별 업무 일지를 자동 작성. 인자 없으면 오늘 (예 /journal-daily 2026-05-11)
---

# Journal — Daily

지정 날짜(없으면 오늘)에 한 일을 통합해 `~/.claude/journal/daily/<DATE>.md`로 저장합니다.

## 0. 설정 로드
```bash
source ~/.claude/journal/config.env
TZ=${TZ:-Asia/Seoul}
```

설정 의존 동작:
- `LANGUAGE` — 일지 본문 언어 (ko / en)
- `TAGS_PRODUCTS`, `TAGS_PROJECTS` — 태그 추론 후보
- `MULTI_DEVICE` — 다른 기기 트랜스크립트도 합칠지
- `SOURCE_*` — 외부 소스 활성 여부 (false면 그 소스 스킵)
- `TRANSCRIPT_FILTER_*` — 트랜스크립트 필터

## 1. 환경 결정
```bash
DATE=${ARGUMENTS:-$(TZ=$TZ date '+%Y-%m-%d')}
HOSTNAME=$(hostname -s)
DEVICE=$(grep "^$HOSTNAME=" ~/.claude/journal/.device-map 2>/dev/null | cut -d= -f2)
LOCK="$HOME/.claude/journal/.locks/$DATE.lock"
TARGET="$HOME/.claude/journal/daily/$DATE.md"
```

## 2. 락 / 모드 판정

**일지 파일 우선 검사**:
- 일지 이미 있고 mtime 5분 이내 → 종료
- 일지 이미 있고 mtime 5분 초과 → **보완 모드** (기존 파일 절대 손상 X. Read 후 빠진 활동만 적절 섹션에 append, 중복 방지. 사용자 수정 흔적 보존)

**일지 없는 경우 — 락 검사**:
- 락 없거나 mtime 5분 초과 → 락 잡고 **신규 작성 모드** (락 내용: `$HOSTNAME $(date)`)
- 락 있고 5분 이내 → 1분 대기 후 재확인. 여전하면 다른 기기 작성 중. 그 기기가 끝나면 보완 모드로 진입.

## 3. 데이터 수집 (병렬, 실패 무시, `SOURCE_*=true`인 것만)

**A. 트랜스크립트** (SOURCE_TRANSCRIPTS)
- 이 기기: `~/.claude/projects/*/*.jsonl` 중 `$DATE` 변경분
  - `find ~/.claude/projects -name '*.jsonl' -newermt "$DATE" ! -newermt "$(date -j -v+1d -f %Y-%m-%d $DATE +%Y-%m-%d)"`
- `TRANSCRIPT_FILTER_ENABLED=true`이면 INCLUDE_PATHS 매칭만, EXCLUDE_PATHS 제외
- `MULTI_DEVICE=true`이면 다른 기기 트랜스크립트도: `~/.claude/journal/transcripts/<OTHER>/<DATE>/*.jsonl`
- 각 jsonl에서 추출: 사용자 요청 요지, 결정/트레이드오프, 파일 변경, 실행 명령, 막힌 지점

**B. Jira** (SOURCE_JIRA) — Atlassian MCP
- `atlassianUserInfo` → accountId
- `searchJiraIssuesUsingJql`: `assignee = currentUser() AND updated >= "$DATE 00:00" AND updated <= "$DATE 23:59"`
- 본인 코멘트 단 이슈 포함

**C. Confluence** (SOURCE_CONFLUENCE) — Atlassian MCP
- `searchConfluenceUsingCql`: `lastmodifier = currentUser() AND lastModified >= "$DATE"`

**D. Calendar** (SOURCE_CALENDAR) — Google Calendar MCP
- 그날 primary 이벤트 (`list_events`). declined/cancelled 제외

**E. Notion** (SOURCE_NOTION)
- `notion-search`로 last_edited_time이 `$DATE`인 본인 페이지

**F. Slack** (SOURCE_SLACK)
- Slack MCP — 그날 본인 메시지·thread 참여 (연결되어 있을 때만)

**G. GitHub** (SOURCE_GITHUB)
- `gh` CLI 또는 GitHub MCP — 그날 본인 PR/이슈/리뷰

각 소스 실패 시 무시하고 진행. 실패 소스는 "미수집 소스" 섹션에 한 줄로.

## 4. 분석

- 활동을 **시간순** 정렬
- **프로덕트 태그**: `$TAGS_PRODUCTS` 콤마 분리 + "미분류". 단서: Jira 프로젝트 prefix, 파일 경로, 회의 제목·참석자, Confluence space
- **프로젝트 태그**: `$TAGS_PROJECTS` 콤마 분리. 단서: Jira epic/label, 폴더명, 회의·문서 제목
- 각 활동을 **사실 / 맥락 / 임팩트 / 기술 디테일** 4축으로
  - 임팩트가 당장 불명확하면 비워두고 월간 요약에서 후행 보강
  - 기술 디테일은 사용자가 이해 가능한 선까지만
- 본문 언어는 `$LANGUAGE` 따름

## 5. 작성

1. 템플릿 Read: `~/.claude/journal/templates/daily.md`
2. 분석 결과를 채워 `$TARGET`으로 Write
3. 보완 모드면 기존 파일 Read 후 missing 활동만 해당 섹션에 Edit으로 append

## 6. 휴무 처리

모든 활성 소스에서 0건이면:
```
# <DATE> — 휴무

작업 활동 없음.
```

## 7. 락 해제
`rm -f "$LOCK"`

## 8. 보고
- 저장 경로
- 모드 (신규 / 보완 / 휴무)
- 핵심 활동 3줄 (임팩트 큰 순)
- 미수집 소스 있으면 한 줄
