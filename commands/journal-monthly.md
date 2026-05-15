---
description: 월별 업무 일지 작성. 인자 없으면 이번 달 (예 /journal-monthly 2026-04)
---

# Journal — Monthly

지정 월(없으면 이번 달)의 daily/weekly 일지를 모아 월간 요약. 매일 자정 누적 호출됨.
저장: `~/.claude/journal/monthly/<YYYY-MM>.md`

## 0. 설정 로드
```bash
source ~/.claude/journal/config.env
```
`PERIOD_MONTHLY` ≠ true이면 종료.

## 1. 환경
```bash
MONTH=${ARGUMENTS:-$(date '+%Y-%m')}
TARGET="$HOME/.claude/journal/monthly/$MONTH.md"
mkdir -p "$HOME/.claude/journal/monthly"
```

## 2. 소스 수집
- `~/.claude/journal/daily/${MONTH}-*.md` 모두 Read
- (PERIOD_WEEKLY=true이면) 같은 월에 속한 weekly도 보강 Read
- (옵션) 그 달의 SOURCE_* 외부 데이터 추가 수집 — 월말 결정 등 daily에서 빠진 큰 그림 (예: Jira에서 그 달 resolved 이슈)

## 3. 분석

다음 축으로 정리:
- **활동 빈도** — 프로덕트별·프로젝트별 일수·비중
- **주요 결정·트레이드오프** — 월 단위로 모이면 의미 있는 패턴
- **임팩트 보강** — daily에서 비워둔 임팩트가 후행으로 드러난 게 있으면 채움
- **기술 학습·도구·도메인**
- **막힌 지점·회고** — 반복되는 어려움 (다음 달 개선 후보)
- **다음 달로 이어질 작업**

## 4. 작성
1. 템플릿 Read: `~/.claude/journal/templates/monthly.md`
2. 분석을 채워 `$TARGET` Write (매일 누적 호출 — 매번 처음부터 새로 작성 OK)

## 5. 보고
- 저장 경로
- 핵심 3줄 (그 달의 가장 굵직한 흐름)
- 다음 달 이어질 작업 3개
