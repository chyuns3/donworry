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

- `lib/logic/recommender.dart`: 추천 규칙 (성향보다 위험한 상품 제외, 65세 이상 비과세, 세금 15.4%), 목표 금액 역산
- `lib/logic/`: 설문, 돈 모으는 순서, 사기 의심 신호, 가족에게 보낼 글, 어려운 말 풀이 (화면과 떼어 테스트)
- `lib/app/easy.dart`: 쉬운 말로 보기(EasyMode)와 낱말 단위 줄바꿈(keepWords)
- `lib/data/local_store.dart`: 진단 답·관심 상품·보기 설정을 휴대폰에만 저장
- `test/`: 페르소나 3명 오추천 0건 등 성공 기준, 각 기능 단위 테스트, 작은 화면(360px)+큰 글씨 전체 화면 넘침 테스트

## 화면

시작(쉬운 말로 크게 보기) → 설문 7문항(답을 고르면 자동으로 다음) → 결과 → 아래 탭
- 추천: 돈 모으는 순서, 안전하게 모으기 / 조금 더 불리기, 상품 배지(예금자보호·나이·비과세·한도), 상세(계산기, 나쁜 해 어림값, 어려운 말 풀이)
- 도구: 목표 금액 모으기, 사기인지 확인하기, 가족에게 보내기, 어려운 말 풀이
- 내 정보: 성향, 다시 진단, 가족에게 보내기, 쉬운 말·큰 글씨, 광고 알림 끄기, 다크패턴 예시 켜기, 관심 상품, 처음부터 다시 하기

## 실행

```powershell
flutter pub get
npm install                    # json-server
npm run server                 # 상품 서버 http://localhost:3000 (db.json)
flutter run -d chrome          # 웹 미리보기 (서버 없이: --dart-define=DATA=mock)
flutter build apk --debug      # 에뮬레이터용 APK (에뮬레이터는 10.0.2.2:3000으로 접속)
flutter test
npm run test:data              # finlife 변환 테스트
```

### 실제 금리 받기 (금융감독원 finlife)

1. [금융상품한눈에 오픈 API](https://finlife.fss.or.kr/finlife/api/finlifeApiKey/list.do?menuNo=700034)에서 인증키를 받는다 (무료, 본인 인증 필요, 개인은 바로 발급)
2. `.env.example`을 `.env`로 복사하고 `FINLIFE_API_KEY=`에 키를 넣는다 (`.env`는 커밋되지 않음)
3. `npm run data` → db.json이 실제 예금·적금(은행·저축은행마다 예금·적금 8개씩, 12개월, 금리 높은 순)으로 바뀌고,
   금융회사 원형 심볼 로고를 `assets/logos/<금융회사 코드>.png`로 받는다.
   찾는 순서: 직접 넣은 로고(`tools/finlife/logo_overrides/`) → 원형 심볼(뱅크샐러드 CDN의 금융회사 심볼) → 홈페이지 아이콘.
   못 찾으면 앱이 회사 대표 색(`tools/finlife/brand_colors.json`, 로고나 홈페이지 theme-color에서 뽑음) 바탕에 이름 첫 글자를 보여 준다.
   로고의 권리는 각 금융회사에 있고, 회사를 알아보기 쉽게 하려고만 쓴다. 로고만 다시: `npm run logos -- --refresh`
   금리 기록: 금감원은 상품별 지난 금리를 주지 않아서, 받을 때마다 `tools/finlife/rate_history.json`에 쌓는다 (2026-12-10부터).
4. 시중 평균 금리(차트의 회색 점선): [한국은행 ECOS 오픈 API](https://ecos.bok.or.kr/api/) 인증키(무료)를 `.env`의 `ECOS_API_KEY=`에 넣으면
   `npm run data`가 최근 24개월 평균(은행 정기예금 1~2년, 은행 정기적금, 저축은행 정기예금 1년)을 `tools/finlife/market.json`에 받아 붙인다.
   키가 없으면 저장해 둔 market.json을 쓴다. 평균만 다시: `npm run market`
   파킹통장(입출금통장)은 금감원 API가 없어서, [은행연합회 입출금자유예금 비교공시](https://portal.kfb.or.kr/compare/free_deposit.php)를
   옮겨 적은 `tools/finlife/parking.json`(기준일은 파일 안)을 쓴다. 갱신은 손으로 한다.
5. `npm run server`를 다시 켜면 앱에 "자료: 금융감독원 금융상품통합비교공시, ○○ 기준"이 나온다

키 없이 예시로 되돌리기: `npm run data:sample`

## 문서

- [docs/goal.md](docs/goal.md): 목표와 계획 (필수 5단계, 기말 강조, 일정, 발표)
- [docs/menu.md](docs/menu.md): 고른 확장 방향
- [docs/progress.md](docs/progress.md): 커밋마다 진행 기록
- [docs/evidence.md](docs/evidence.md): 발표 근거
- [AGENTS.md](AGENTS.md): AI 코딩 에이전트 작업 규칙
