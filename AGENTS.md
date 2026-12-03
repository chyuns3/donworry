# AGENTS.md — 돈워리

사회 초년생과 노인을 위한 금융 상품 판단·추천 Flutter 앱 (GAI3008 기말, 1인 팀).
목표와 범위는 `docs/goal.md`, 고른 확장 방향은 `docs/menu.md`를 따른다.

## 과정 기록 규칙 (예외 없이 지킨다)

1. 코드를 바꾼 뒤에는 항상 다음을 순서대로 실행한다.
   flutter analyze → flutter test → flutter build apk --debug
   (실기기가 iPhone이라 Android 에뮬레이터에서 APK로 실행한다 — 교수님 확인)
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

너는 내 기말 앱의 목표 관리자다. 코드를 쓰기 전에 다음을 한다.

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

- 개인 과제다. 모든 커밋은 내 이름으로, 12/3~12/23에 나눠서 남긴다. 12/23 23:59 전에 마지막으로 빌드가 성공한 커밋에 태그 v2.0을 붙인다.
- 기말 강조를 지킨다: 실제로 도는 앱(json-server 읽기·쓰기, 4상태), 애니메이션 1개 이상("왜 움직이나" 한 문장, Reduce Motion 존중), AI 협업 기록, 다크패턴 1개 설계.
- 다크패턴은 학습용 예시로 딱 1개(설문 마지막의 미리 체크된 광고 수신 동의)만 둔다. 화면에 "다크패턴 예시"를 표시하고, 정직한 버전으로 바꿀 수 있게 하며, 실제 연락처 수집·광고 발송으로 이어지게 만들지 않는다. 다른 화면에는 다크패턴을 새로 넣지 않는다.
- json-server 또는 자체 서버만 쓴다. Firebase는 쓰지 않는다.
- 키가 필요한 외부 API(finlife)는 앱이 직접 부르지 않는다. 받아 둔 응답을 db.json에 넣어 json-server로 읽고, 출처(금융감독원)를 앱에 표시한다.
- 답이 Flutter 공식 문서(docs.flutter.dev, api.flutter.dev)와 다르면 문서를 따른다.

- Flutter SDK: `D:\f\flutter\bin` (PATH에 없으면 이 경로로 실행)
- 데이터: json-server (`server/db.json`), 화면 → ViewModel(Provider) → Repository → json-server
- 실행: Android 에뮬레이터에서 APK로 돌린다.
  - Android SDK와 AVD는 D 드라이브(`D:\Android\Sdk`, `D:\Android\avd`)에 둔다. C 드라이브 용량이 부족하다.
  - `npx json-server --port 3000 server/db.json`
  - `flutter emulators --launch <AVD 이름>` → `flutter run`
  - 에뮬레이터에서 PC의 json-server는 `http://10.0.2.2:3000`이다. `localhost`로 쓰지 않는다. 주소는 한 곳(설정 상수)에서만 정한다.
- API 키(finlife 등)는 `.env`에만 둔다. `.env`는 커밋하지 않는다.
