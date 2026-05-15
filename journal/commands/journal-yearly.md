---
description: 연간 업무 일지 작성. 인자 없으면 올해 (예 /journal-yearly 2025)
---

# Journal — Yearly

> 연말 평가에 바로 활용 가능한 구조. 매일 누적 호출되어 어느 시점에 봐도 최신.

저장: `~/.claude/journal/yearly/<YYYY>.md`

## 0. 설정 로드
```bash
source ~/.claude/journal/config.env
```
`PERIOD_YEARLY` ≠ true이면 종료.

## 1. 환경
```bash
YEAR=${ARGUMENTS:-$(date '+%Y')}
TARGET="$HOME/.claude/journal/yearly/$YEAR.md"
mkdir -p "$HOME/.claude/journal/yearly"
```

## 2. 소스 수집
- `~/.claude/journal/monthly/${YEAR}-*.md` 12개 (가능한 만큼) Read
- monthly가 부족하면 그 달의 daily들도 보강 read

## 3. 분석 — 연말 평가용 6축

1. **성과 (Outcomes)** — 무엇을 이뤘는가
   - 출시·런칭·완료된 프로젝트
   - 정량 가능한 결과 (지표·매출·사용자 수 등)
2. **기여 (Contributions)** — 어떻게 기여했는가
   - 본인 행동·결정·이니셔티브 중심
   - "팀이 X를 했다"가 아니라 "내가 X를 제안·주도·실행했다"
3. **임팩트 (Impact)** — 누구에게·무엇에 영향
   - 사용자·동료·비즈니스·제품 단위
   - 정량 가능하면 숫자
4. **학습·성장** — 새로 익힌 기술·도메인·일하는 방식
5. **굵직한 결정과 트레이드오프 회고** — 1년 지나서 보니 어땠나
6. **다음 해 방향** — 이어질 작업·관심사·개선하고 싶은 것

## 4. 작성
1. 템플릿 Read: `~/.claude/journal/templates/yearly.md`
2. 분석을 채워 `$TARGET` Write

## 5. 보고
- 저장 경로
- 연간 핵심 5줄 (성과·기여·임팩트 중심)
- 연말 평가 작성 시 이 파일을 그대로 자료로 쓸 수 있음을 안내
