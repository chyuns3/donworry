---
description: 세션 끝 — 목표 상태 갱신, 근거 기록, 커밋과 push
mode: agent
---
AGENTS.md의 [세션 끝] 절차를 실행한다.

1. docs/goal.md 의 단계별 상태를 갱신한다 (완료 / 진행 / 남음).
2. 발표에서 말할 근거 1개를 docs/evidence.md 에 적는다.
3. flutter analyze → flutter test → flutter build apk --debug 가 모두 통과하면 커밋하고 docs/progress.md 에 한 줄을 더한 뒤 push 한다.
