# Claude Journal System

자동화된 업무 일지를 Claude Code 위에 구축합니다.
**일별 → 주간/월간/연간**으로 누적 요약, 멀티 디바이스 통합, 외부 시스템 연동.

## 무엇을 해주나요

- **일별 일지**: 매일 자정에 어제 한 일을 자동 정리 — Claude Code 세션 트랜스크립트 + (선택) Jira·Confluence·Calendar·Notion·Slack·GitHub 통합
- **주간/월간/연간 누적**: 매일 자정에 함께 갱신되어 **어느 시점에 봐도 최신**. 30일 기다리지 않음.
- **회상·검색**: "지난주 화요일에 뭐했지?" 같이 자연어 질문 → 일지에서 직접 인용해 답변
- **연말 평가 자료**: 성과·기여·임팩트·학습 6축으로 자동 정리
- **멀티 디바이스**: 회사·개인 Mac 어디서 일해도 한 곳에 모임 (Google Drive·iCloud·Dropbox 위 symlink)
- **태그 자동 추론**: 본인이 정의한 프로덕트·프로젝트로 분류

## 설치

```bash
gh repo clone lef-cheon/claude-journal-system ~/projects/claude-journal-system
cd ~/projects/claude-journal-system
bash scripts/setup.sh
```

대화형 셋업이 11개 질문을 진행합니다 (모두 default 있음, 안 정해도 진행 가능):

1. 싱글 vs 멀티 디바이스
2. (멀티) 공유 드라이브 — 자동 감지된 Google Drive / iCloud / Dropbox / OneDrive 중 선택
3. (멀티) 이 기기 라벨 — 예: `회사mac`, `개인mac`
4. 활성 주기 — daily(필수) + weekly·monthly·yearly 선택
5. 데일리 작성 시간 (기본 자정)
6. 자동 실행 (cron) on/off
7. 외부 데이터 소스 — Jira·Confluence·Calendar·Notion·Slack·GitHub 각각
8. 태그 — 프로덕트·프로젝트 (콤마 구분)
9. 언어 — 한국어/영어
10. 트랜스크립트 필터 (옵션) — 개인용/회사용 폴더 분리
11. 확인

## 사용

설치 후 슬래시 커맨드:

| 커맨드 | 동작 |
|---|---|
| `/journal-daily [YYYY-MM-DD]` | 일별 일지 — 기본 오늘 |
| `/journal-weekly [YYYY-Www]` | 주간 — 활성 시 |
| `/journal-monthly [YYYY-MM]` | 월간 |
| `/journal-yearly [YYYY]` | 연간 (연말 평가용 구조) |
| `/journal-ask <질문>` | 자연어 검색 |

`AUTO_RUN=true`이면 cron이 매일 `DAILY_TIME`에 어제 daily + 활성 주기들을 모두 누적 업데이트합니다.

## 멀티 디바이스 추가

새 Mac에서:

```bash
gh repo clone lef-cheon/claude-journal-system ~/projects/claude-journal-system
cd ~/projects/claude-journal-system
bash scripts/setup.sh
```

같은 공유 드라이브 경로 + **다른 라벨** 입력 → 자동 통합. 양 기기 트랜스크립트가 매시간 미러되어 일지에 같이 들어갑니다.

## 설정 변경

`~/.claude/journal/config.env` 직접 편집:

```env
TAGS_PRODUCTS="Marq AI, MarqFolio"
TAGS_PROJECTS="TM-Assistant, Brand Intelligence"
SOURCE_JIRA=true
```

태그·소스만 바꾼 거면 즉시 반영 (다음 실행부터 적용).
cron 시간·on/off·디바이스 모드 변경 시 `bash scripts/setup.sh --update` 또는 수동 `crontab -e`.

## 제거

```bash
bash ~/.claude/journal/scripts/uninstall.sh           # cron·symlink·슬래시 커맨드만 제거 (데이터 보존)
bash ~/.claude/journal/scripts/uninstall.sh --purge   # 데이터까지 제거 (확인 프롬프트)
```

## 비용

- 자동 실행이 켜져 있으면 Claude API 호출이 **매일 활성 주기 수만큼** 발생 (daily 1 + weekly/monthly/yearly 각 1, 활성된 만큼)
- 자동 실행을 끄고 수동 호출만 쓰면 비용 0
- 외부 MCP(Jira 등) 자체는 추가 비용 없음 (Claude가 그 MCP를 호출할 때 발생하는 컨텍스트 토큰만)

## 보안 주의

- 일지에는 트랜스크립트·Jira·회의 내용 등 **회사 데이터가 섞입니다**
- 본 repo는 **반드시 private**으로 운영. clone한 Mac 외부로 일지 데이터가 노출되지 않게 주의
- 공유 드라이브는 본인 계정으로만 — 가족 공유 폴더 등에 두지 말 것

## 디렉토리 구조

```
~/.claude/journal/                  (싱글) 또는 클라우드 (멀티)
├── daily/YYYY-MM-DD.md
├── weekly/YYYY-Www.md              # PERIOD_WEEKLY=true 시
├── monthly/YYYY-MM.md
├── yearly/YYYY.md
├── transcripts/<device>/...        # 멀티 모드에서만
├── templates/                      # 일지 형식 (직접 편집해 본인 취향대로)
├── scripts/                        # 런타임 스크립트
├── config.env                      # 본인 설정
├── .device-map                     # 멀티 모드 hostname → label
├── .locks/
└── .logs/
```

## 라이선스

사내 도구 — 별도 라이선스 없음. fork·재배포 금지.
