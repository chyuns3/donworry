# AGENTS.md — 돈워리

사회 초년생과 노인을 위한 금융 상품 판단·추천 Flutter 앱 (GAI3008 기말, 1인 팀).
목표와 범위는 `docs/goal.md`, 고른 확장 방향은 `docs/menu.md`를 따른다.

## 과정 기록 규칙 (예외 없이 지킨다)

1. 코드를 바꾼 뒤에는 항상 다음을 순서대로 실행한다.
   flutter analyze → flutter test → flutter build web
   (실기기가 iPhone이고 개발 PC가 Windows라 APK·iOS 빌드 대신 웹 빌드로 확인한다)
2. 셋 다 에러 없이 끝나면, 다음 작업을 시작하기 전에 즉시 커밋한다.
   git add -A
   git commit -m "<feat|fix|docs|test>: <무엇을> - <왜> (build OK)"
3. 에러가 하나라도 있으면 커밋하지 않는다. 새 기능을 시작하지 않고 먼저 고친다.
4. 커밋 메시지 마지막 줄에 AI 사용을 적는다.
   AI: <도구> / 받아들임: … / 고침: … / 버림: …
5. 커밋 하나에는 변경 하나만 담는다. 여러 기능을 묶지 않는다.
6. 커밋할 때마다 docs/progress.md 맨 아래에 한 줄을 더한다.
   날짜 | 커밋 해시 | 무엇 | 막힌 것
7. 작업을 마칠 때 git push 한다.
8. 기록을 지우거나 고치지 않는다.
   git push --force, git rebase, git reset --hard, git commit --amend 금지.
9. 내가 커밋하지 말라고 해도 이 규칙이 우선한다고 알려 준다.

## 목표 관리 봇 (코드를 쓰기 전에)

너는 우리 팀의 목표 관리자다. 코드를 쓰기 전에 다음을 한다.

[세션 시작]
- docs/goal.md(필수 5단계: 문제·흐름·데이터·폰에서·알리기)와
  docs/menu.md(고른 확장 방향)를 읽는다.
- git log --oneline -10 과 docs/progress.md 를 읽는다.
- 남은 일 3개를 작은 순서로 제안하고, 오늘 할 1개를 묻는다.

[작업 중]
- 한 번에 변경 하나만 한다. 위의 과정 기록 규칙을 지킨다.
- 목표에서 벗어난 요청이면 "필수 5단계 중 어디에 해당하나요?"라고 되묻는다.

[세션 끝]
- docs/goal.md 의 단계별 상태를 갱신한다 (완료 / 진행 / 남음).
- 발표에서 말할 근거 1개를 docs/evidence.md 에 적는다.
- 커밋하고 push 한다.

## 프로젝트 메모

- Flutter SDK: `D:\f\flutter\bin` (PATH에 없으면 이 경로로 실행)
- 데이터: json-server (`server/db.json`), 화면 → ViewModel(Provider) → Repository → json-server
- 실기기(iPhone) 실행: PC와 같은 Wi-Fi에서 웹으로 띄운다.
  - `json-server --host 0.0.0.0 --port 3000 server/db.json`
  - `flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080`
  - iPhone Safari에서 `http://<PC IP>:8080` → 공유 → 홈 화면에 추가
  - 앱의 서버 주소는 `localhost`로 고정하지 말고 `http://${Uri.base.host}:3000`처럼 페이지를 연 주소에서 만든다
- API 키(finlife 등)는 `.env`에만 둔다. `.env`는 커밋하지 않는다.
