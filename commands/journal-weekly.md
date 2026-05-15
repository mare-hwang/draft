---
description: 주간 업무 일지 작성. 인자 없으면 이번 주 (예 /journal-weekly 2026-W19)
---

# Journal — Weekly

지정 주(없으면 이번 주)의 daily들을 모아 주간 요약을 작성합니다. ISO 8601 주차 (월요일 시작).
저장: `~/.claude/journal/weekly/<YYYY-Www>.md`

## 0. 설정 로드
```bash
source ~/.claude/journal/config.env
```
`PERIOD_WEEKLY` ≠ true이면 종료.

## 1. 환경
```bash
WEEK=${ARGUMENTS:-$(date '+%Y-W%V')}
# 이번 주 월요일·일요일 날짜
WEEK_START=$(date -j -v -$(($(date +%u) - 1))d +%Y-%m-%d)
WEEK_END=$(date -j -v +$((7 - $(date +%u)))d +%Y-%m-%d)
TARGET="$HOME/.claude/journal/weekly/$WEEK.md"
mkdir -p "$HOME/.claude/journal/weekly"
```

`$ARGUMENTS`가 명시되면 그 주의 시작·종료 날짜 계산.

## 2. 소스 수집
- 그 주 daily 파일들 Read: `~/.claude/journal/daily/<DATE>.md` (월~일 7개, 없는 날은 스킵)

## 3. 분석
- 한 주 하이라이트 3개 안팎 (임팩트 큰 활동)
- 활동 분포: 프로덕트별·프로젝트별 일수
- 주 단위 패턴이 보이는 결정·트레이드오프
- 반복되는 어려움 / 막힌 지점
- 다음 주로 이어질 open 작업

## 4. 작성
1. 템플릿 Read: `~/.claude/journal/templates/weekly.md`
2. `$TARGET` Write (매일 누적 호출이므로 매번 처음부터 새로 작성)

## 5. 보고
- 저장 경로
- 한 주 한 줄 요약
- 다음 주로 이어질 작업 3개
