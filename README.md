# 돈워리

사회 초년생과 노인이 금융 상품에 가입하기 전에, 3분 안에 내 투자성향에 맞는 상품과 그 이유를 확인하는 Flutter 앱입니다.

GAI3008-01 응용모바일프로그래밍 기말 프로젝트 · 개인 과제 · 조현성 (2024106012)

> 정보 제공 목적이며 투자 권유가 아닙니다. 지금은 예시 데이터(지어낸 은행·금리)로 동작합니다.

## 화면 흐름

시작 → 성향 진단 설문(한 화면에 질문 하나) → 진단 결과(5등급, 추천 비율) → 추천 상품 목록 → 상품 상세 · 세후 이자 계산기 / 내 정보(관심 상품, 글씨 크게 보기)

## 다크패턴 예시 (학습용)

설문 마지막 화면의 광고 수신 동의를 **미리 체크된 선택**으로 일부러 설계했습니다. 화면에 "다크패턴 예시"가 표시되고, 정직한 버전(기본값 꺼짐)으로 바로 바꿔 볼 수 있습니다. 실제로 연락처를 받거나 광고를 보내지 않습니다. 자세한 내용은 [docs/goal.md](docs/goal.md) 9장.

## 구조

```
화면(lib/screens) → ViewModel(lib/viewmodels, Provider) → Repository(lib/data) → 예시 데이터 / json-server
```

- `lib/logic/recommender.dart`: 추천 규칙 (성향보다 위험한 상품 제외, 65세 이상 비과세, 세금 15.4%)
- `test/recommender_test.dart`: 페르소나 3명 오추천 0건 등 성공 기준 테스트

## 실행

```powershell
flutter pub get
flutter run -d chrome          # 웹 미리보기
flutter build apk --debug      # 에뮬레이터용 APK
flutter test
```

## 문서

- [docs/goal.md](docs/goal.md): 목표와 계획 (필수 5단계, 기말 강조, 일정, 발표)
- [docs/menu.md](docs/menu.md): 고른 확장 방향
- [docs/progress.md](docs/progress.md): 커밋마다 진행 기록
- [docs/evidence.md](docs/evidence.md): 발표 근거
- [AGENTS.md](AGENTS.md): AI 코딩 에이전트 작업 규칙
