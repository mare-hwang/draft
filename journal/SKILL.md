---
name: journal-system
description: Install or manage the Claude Code work journal system — automated daily/weekly/monthly/yearly journals with optional Jira/Confluence/Calendar/Notion/Slack/GitHub integration and multi-device sync via shared cloud drive. Use when user says "업무 일지 설치", "journal 설치", "일지 셋업", "다른 Mac에 일지 시스템 설정", "일지 시스템 제거", "일지 설정 변경".
---

# Claude Journal System — Skill

자동화된 업무 일지 시스템을 설치·관리합니다.

## 트리거

사용자가 다음과 같이 말할 때:
- "업무 일지 시스템 설치해줘" / "journal 설치"
- "다른 Mac에도 같은 일지 설정"
- "일지 시스템 제거"
- "일지 설정 변경" / "config 편집"

## 사용 흐름 (사용자 의도별)

### 1. 신규 설치
1. 사용자에게 어떤 디렉토리에 repo를 clone할지 확인 (기본 `~/projects/claude-journal-system`)
2. clone:
   ```bash
   gh repo clone lef-cheon/claude-journal-system <target>
   ```
   gh 인증 안 되어 있으면 HTTPS clone로 fallback. 인증 실패 시 사용자에게 안내.
3. 대화형 셋업 실행:
   ```bash
   cd <target> && bash scripts/setup.sh
   ```
   사용자가 11개 질문에 답하면 모두 자동 적용.
4. 시범 검증:
   ```bash
   claude -p "/journal-daily"
   ```
   결과를 사용자에게 한 줄 요약으로 보고.

### 2. 다른 Mac 추가 (멀티 디바이스)
- 그 Mac에서 같은 repo를 clone → `bash scripts/setup.sh` 실행
- 같은 공유 드라이브 경로 + **다른 라벨**로 입력 → 자동 통합
- 핵심: device-map에 hostname → label 자동 등록, transcripts 폴더 자동 생성

### 3. 설정 변경
- `~/.claude/journal/config.env` 직접 편집 (또는 사용자와 함께 결정한 값을 클로드가 sed로 변경)
- cron 영향 항목 (`DAILY_TIME`, `AUTO_RUN`, `MULTI_DEVICE`) 변경 시 `bash scripts/setup.sh --update` 또는 수동 `crontab -e`
- 태그(`TAGS_PRODUCTS`, `TAGS_PROJECTS`)는 즉시 반영 (cron 재등록 불필요)

### 4. 제거
- 데이터 보존: `bash ~/.claude/journal/scripts/uninstall.sh`
- 데이터까지 삭제: `bash ~/.claude/journal/scripts/uninstall.sh --purge`

## 설치 후 슬래시 커맨드 (사용자 안내)

- `/journal-daily [YYYY-MM-DD]` — 일별, 기본 오늘
- `/journal-weekly [YYYY-Www]` — 주간 (활성 시)
- `/journal-monthly [YYYY-MM]` — 월간
- `/journal-yearly [YYYY]` — 연간 (연말 평가 구조)
- `/journal-ask <질문>` — 자연어 검색 ("지난주 화요일에 뭐했지?")

자동: `DAILY_TIME` 시점에 cron이 어제 daily + 활성 주기 누적 업데이트.

## 핵심 디자인

- **단일 컨텍스트**: 11개 입력을 한 번에 받아 모든 셋업이 끝남 (핸드오프 없음)
- **누적 업데이트**: weekly/monthly/yearly가 매일 자정 갱신 → 어느 시점에 봐도 최신
- **보완 모드**: 기존 일지가 있으면 절대 손상하지 않음 (사용자 수동 메모 보존)
- **그레이스풀 실패**: 외부 소스(Jira 등) 연결 실패해도 다른 소스로 진행, "미수집 소스"로 기록
- **config 단일 진실의 원천**: `config.env` 한 파일이 모든 동작을 결정. 직접 편집 가능.

## 보고 형식 (작업 끝마다)

- 어디에 / 무엇을 / 왜 한 줄씩
- 비용 한 줄 (자동 실행 켜면 매일 활성 주기 수만큼 API 호출)
- 다음 액션 한 줄 (다른 Mac 셋업·시범 실행 등)
