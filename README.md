# 돈워리

사회 초년생과 노인이 금융 상품에 가입하기 전에, 3분 안에 내 투자성향에 맞는 상품과 그 이유를 확인하는 Flutter 앱입니다.

GAI3008-01 응용모바일프로그래밍 기말 프로젝트 · 개인 과제

**발표 영상 (5분 29초, 30초 데모 포함):** [YouTube 부분공개](https://www.youtube.com/watch?v=aGGcc-ap-CE) · **발표 자료:** [docs/presentation.pdf](docs/presentation.pdf) · **포트폴리오:** [docs/portfolio.md](docs/portfolio.md) · **리뷰 기록:** [docs/reviews.md](docs/reviews.md)

> 정보 제공 목적이며 투자 권유가 아닙니다. 예금·적금은 금융감독원 공시, 파킹통장은 은행연합회 공시의 실제 금리이고, 투자 상품(ETF·주식·코인)은 예시입니다.

목차: [1. 앱 소개](#1-앱-소개) · [2. 문제와 목적](#2-문제와-목적) · [3. 사용 기술](#3-사용-기술) · [4. 설계와 구현](#4-설계와-구현) · [5. 검증과 고찰](#5-검증과-고찰) · [6. 실행 방법](#6-실행-방법) · [7. 참고 자료와 AI 사용 기록](#7-참고-자료와-ai-사용-기록)

---

## 1. 앱 소개

**돈워리**는 설문 7개로 투자 성향을 진단하고, 그 성향보다 위험한 상품은 빼고 맞는 예금·적금·파킹통장·투자 상품을 순서대로 보여 줍니다. 상품마다 "왜 이 상품인지", 세금을 뗀 실제 이자, 금리가 높은 이유(우대 조건·한도·첫 거래 등)를 함께 보여 줘서 높은 숫자만 보고 고르지 않게 돕습니다. 노인을 위해 '쉬운 말로 크게 보기'를 켜면 퍼센트 대신 금액으로 설명하고 글씨가 커집니다.

| 추천 목록 (데이터) | 상품 상세 | 진단 결과 |
|---|---|---|
| <img src="docs/screenshots/01_list_data.png" width="220"> | <img src="docs/screenshots/02_detail_why_high.png" width="220"> | <img src="docs/screenshots/05_result.png" width="220"> |

## 2. 문제와 목적

- **누구의 어떤 순간**: 첫 월급을 받고 예금·적금·주식·코인 중 무엇을 할지 고르는 사회 초년생, 은행 창구에서 권유받은 상품이 나에게 맞는지 판단하지 못하는 70대 어르신
- **근거**: 한국은행·금융감독원 '2024 전국민 금융이해력 조사'에서 20대와 70대의 금융이해력이 가장 낮았고, 20대의 재무 목표 점수는 2022년 48.0점에서 36.1점으로 떨어졌다 ([디지털타임스, 2024](https://www.dt.co.kr/article/11661613), [docs/evidence.md](docs/evidence.md))
- **목적**: 가입하기 전에 3분 안에 내 성향에 맞는 상품과 그 이유를 확인하게 한다 (금융소비자보호법의 적합성 원칙을 앱 규칙으로)
- **이뤘는지 판단하는 기준**
  - 규칙: 페르소나 3명(25세 안정형, 70세 안정형, 30세 공격투자형)에게 성향보다 위험한 상품이 추천되는 경우 0건 → `test/recommender_test.dart`
  - 사람: 2~3명에게 보여 주고 설문부터 추천까지 걸린 시간, "왜 이 상품인지" 자기 말로 설명할 수 있는지 관찰 → [docs/reviews.md](docs/reviews.md)

## 3. 사용 기술

| 기술 | 어디에 (파일) | 무엇을 |
|---|---|---|
| Future · async/await | `lib/data/json_server_repository.dart`, `lib/viewmodels/product_provider.dart` | json-server에서 상품을 기다려 받기 (6초 시간 제한) |
| Stateless · Stateful | `lib/screens/*.dart` 클래스 위 주석 | 예: 추천 목록은 Stateless(값은 Provider), 설문은 Stateful(질문 번호·답·나이) |
| Form · 입력 검증 | `lib/screens/survey_screen.dart`, `lib/widgets/amount_sheet.dart` | 나이 19~120 숫자만, 답 없이 못 넘어감, 금액 1만 원~한도 |
| FutureBuilder 4상태 | `lib/screens/recommend_screen.dart` | 로딩(회색 자리) · 오류(다시 불러오기 / 예시 데이터로 보기) · 빈 · 데이터 |
| Provider (ChangeNotifier) | `lib/viewmodels/` `ProfileProvider` · `ProductProvider` · `FavoriteProvider` | 성향을 결과·추천·상세·내 정보가 함께 씀, 관심 상품을 상세와 내 정보가 함께 씀 |
| json-server 0.17.4 읽기·쓰기 | `db.json`, `package.json`(`npm run server`), `lib/data/json_server_repository.dart`, `lib/data/user_data_repository.dart` | 읽기 `GET /meta`·`/products` / 쓰기 진단 `POST /profiles`·다시 진단 `PATCH /profiles/:id`, 관심 상품 `POST`·`DELETE /favorites/:id` |
| 애니메이션 + 동작 줄이기 | `lib/app/motion.dart`, `lib/widgets/product_card.dart`(Hero) | Android '애니메이션 삭제'(`disableAnimations`)나 iOS '동작 줄이기'(`reduceMotion`)가 켜지면 모든 움직임 0 |
| 공공 데이터 (앱 밖에서) | `tools/finlife/` | 금감원 finlife(예금·적금·금융회사), 한국은행 ECOS(시중 평균 금리) → `db.json` |

패키지: `provider`, `http`, `shared_preferences`(진단 답·관심 상품·보기 설정을 휴대폰에도 저장해 서버가 꺼져도 동작)

## 4. 설계와 구현

### 시스템 아키텍처 (3층)

```mermaid
flowchart LR
    subgraph Screens["화면 (lib/screens)"]
      S1[SurveyScreen] --> S2[ResultScreen]
      S2 --> S3[RecommendScreen]
      S3 --> S4[ProductDetailScreen]
      S5[MyInfoScreen]
    end
    subgraph VM["ViewModel (lib/viewmodels, Provider)"]
      P[ProfileProvider]
      PR[ProductProvider]
      F[FavoriteProvider]
    end
    subgraph Repo["Repository (lib/data)"]
      J[JsonServerProductRepository]
      M[MockProductRepository]
      U[JsonServerUserDataRepository]
      L[LocalStore]
    end
    S1 & S2 & S3 & S4 & S5 --> P
    S3 & S4 --> PR
    S4 & S5 --> F
    PR --> J & M
    P & F --> L
    P & F --> U
    J -->|GET /meta, /products| DB[(json-server<br/>db.json)]
    U -->|POST·PATCH /profiles<br/>POST·DELETE /favorites| DB
    L --> SP[(shared_preferences)]
```

- 화면은 서버 주소를 모른다 (Repository만 안다). 추천 규칙은 `lib/logic/recommender.dart`에 따로 두고 단위 테스트로 판정한다.
- 앱은 금감원·한국은행 API를 직접 부르지 않는다 (인증키를 앱에 넣지 않기 위해). PC의 `tools/finlife/`가 받아 `db.json`을 만든다.

### 데이터 흐름 (가져오기 → 정리 → 보여 주기 → 가공·쓰기 → 공유)

```mermaid
flowchart LR
    A["가져오기<br/>finlife 예금·적금 691개<br/>ECOS 평균 24개월<br/>은행연합회 파킹통장"] --> B["정리 (tools/finlife)<br/>12개월 단리 조건, 기본·최고 금리<br/>한도·나이·첫 거래·판매 한정<br/>금리 기록 쌓기, 로고"]
    B --> C["db.json<br/>→ json-server"]
    C --> D["보여 주기<br/>성향보다 위험한 상품 빼기<br/>추천 비율 큰 종류부터<br/>세후 금리 + 오름 보너스"]
    D --> E["가공<br/>세후 이자 계산기<br/>목표 금액 역산<br/>금리 차트"]
    E --> F["쓰기·공유<br/>진단 POST·PATCH /profiles<br/>관심 상품 POST·DELETE /favorites<br/>가족에게 보낼 글 복사"]
```

### 화면 흐름

| # | 화면 | 동작 | 쓰는 기술 |
|---|---|---|---|
| 1 | 시작 → 성향 진단 설문 (`survey_screen.dart`) | 동작 | Form 검증, Stateful, 답 고르면 자동 넘김(스크린리더면 끔) |
| 2 | 진단 결과 (`result_screen.dart`) | 동작 | ProfileProvider, 비율 막대 애니메이션 |
| 3 | 추천 목록 (`recommend_screen.dart`) | 동작 | FutureBuilder 4상태, 분류 버튼(예금·적금·입출금·고위험·전체보기, 처음 선택은 설문으로), 6개씩 나눠 보이기 → 끝에 닿으면 '불러오는 중' → 18개 뒤 '더 많은 상품 보기', Hero |
| 4 | 상품 상세 (`product_detail_screen.dart`) | 동작 | 세후 이자 계산기, 금리가 높은 이유, 금리 변화 차트, 관심 상품 |
| 5 | 내 정보 (`my_info_screen.dart`) | 동작 | 관심 상품(AnimatedList), 다시 진단, 쉬운 말, 다크패턴 예시 켜기·끄기 |
| + | 검색 (`search_screen.dart`): 은행 이름·상품 종류('적금', '파킹', '코인')·상품 이름, 최근 검색어 8개 | 동작 | `lib/logic/browse.dart`, SearchProvider |
| + | 상품 비교 (`compare_screen.dart`): 상세 화면 '비교'에서 같은 종류 상품을 골라 금리·세후 이자·한도·위험을 나란히 | 동작 | `lib/screens/compare_screen.dart` |
| + | 목록 순서(추천순·최대 금리순·기본 금리순)와 고른 분류 기억 | 동작 | `lib/logic/browse.dart`, BrowseProvider |
| + | 도구 탭: 목표 금액 · 사기 의심 체크 · 가족에게 보내기 · 숫자로 보는 예금·적금 · 어려운 말 풀이 | 동작 | |
| + | 돈워리 자체 통계 (`stats_screen.dart`): 금감원 12개월 예금·적금 전부(676개)로 권역별 기본·최대 금리 평균, 한국은행 시중 평균보다 높은 비율, 추천 목록과 전체 비교, 가입 조건, 쌓은 금리 기록으로 본 오른·내린 상품(관심 상품은 내 정보에 바뀐 금리 표시). 계산은 `tools/finlife/stats.mjs`(데이터 받을 때), 앱은 `/stats`를 읽기만 | 동작 | `lib/screens/stats_screen.dart` |

### 애니메이션과 "왜 움직이나"

- 목록 → 상세 상품 카드 **Hero**: 어느 상품을 눌렀는지 맥락을 잇는다 (`lib/widgets/product_card.dart`)
- 계산기 이자 숫자가 굴러가며 바뀜: 금액을 바꾼 결과를 알린다 (`product_detail_screen.dart`)
- 돈 모으는 순서 칸의 돼지 저금통: 원화 동전 하나가 뒤집히며 입구로 쏙 들어가고, 저금통이 지난 단계 크기에서 지금 단계 크기로 통통하게 부푼 뒤 안의 동전이 보인다(1단계 비어 있음 → 2단계 몇 개 → 3단계 쌓이고 둘레에도). "지금 단계까지 모았다"를 글보다 먼저 알린다. 화면을 위아래로 움직이면 안의 동전이 관성으로 살짝 출렁였다 돌아온다(용수철 하나, 동전마다 무게를 달리) → 진짜 동전이 든 것처럼 느끼게. 동전은 네 각도(앞면·비스듬·누움·옆면) SVG, 모두 직접 그림(`assets/illust`, `lib/widgets/piggy_bank.dart`). 동작 줄이기면 출렁임·부풂 없이 지금 단계 모습만
- 휴대폰의 '동작 줄이기'가 켜지면 `Motion.of()`가 모든 길이를 0으로 만든다 (`lib/app/motion.dart`). Android는 `disableAnimations`, iOS는 `reduceMotion`만 켜지므로 둘 다 본다 (12주 과제에서 엔진 소스로 확인, `test/motion_test.dart`)

## 5. 검증과 고찰

### FutureBuilder 4상태

| 로딩 | 데이터 | 오류 | 빈 |
|---|---|---|---|
| <img src="docs/screenshots/08_state_loading.png" width="170"> | <img src="docs/screenshots/01_list_data.png" width="170"> | <img src="docs/screenshots/06_state_error.png" width="170"> | <img src="docs/screenshots/07_state_empty.png" width="170"> |

### 입력 검증과 다크패턴 1개 (✕ vs ○)

| 입력 검증 | ✕ 다크패턴 예시 (미리 체크된 선택) | ○ 정직한 버전 |
|---|---|---|
| <img src="docs/screenshots/03_form_validation.png" width="200"> | <img src="docs/screenshots/04_form_darkpattern.png" width="200"> | <img src="docs/screenshots/04b_form_honest.png" width="200"> |

- ✕: 설문 마지막 '결과 보기' 바로 위에 "(선택) 맞춤 금융 상품 광고·혜택 알림 수신"을 작고 흐린 글씨로, **이미 체크된** 채로 둔다. 결과를 빨리 보고 싶은 사람은 그대로 누르게 된다.
- ○: 같은 자리에 무엇을 보내는지 설명한 카드, 본문과 같은 글씨, **기본값 꺼짐**, 내 정보에서 한 번에 끄기.
- 화면에 "다크패턴 예시"라고 표시하고, 버튼 하나로 두 버전을 바꿔 볼 수 있다. 실제로 연락처를 받거나 광고를 보내지 않는다.

### json-server 쓰기 (POST · PATCH)

| 관심 상품 담기 → `POST /favorites` | 다시 진단하기 → `PATCH /profiles/1` |
|---|---|
| <img src="docs/screenshots/05_server_post_favorites.png" width="320"> | <img src="docs/screenshots/05b_server_patch_profiles.png" width="320"> |

- json-server 기록: `POST /profiles 201` → `POST /favorites 201` → `PATCH /profiles/1 200` (나이 25 → 26, 같은 id)
- 휴대폰 저장이 먼저이고 서버 쓰기는 뒤따른다. 서버가 꺼져 있으면 앱은 그대로 쓰고 "서버에 저장하지 못했어요. 휴대폰에는 담았어요"라고 알린다.
- 보내는 것: 나이·설문 점수·성향, 관심 상품 id·이름. 이름·연락처는 보내지 않는다.
- `npm run data`로 db.json을 다시 만들어도 `/profiles`·`/favorites`는 지우지 않는다. 서버에서 지워진 프로필을 고치려 하면(404) 다시 POST한다.

### 테스트

- `flutter test` 111개: 동작 줄이기(Android·iOS 신호 3개), 통계 화면(4상태, 쉬운 말, 작은 화면 넘침, 금리 변화), 관심 상품 금리 변화 문구, 분류·검색 규칙, 순서 바꾸기와 고른 분류 기억, 상품 비교(전체보기가 아니면 성향보다 위험한 상품 없음), 6개씩 나눠 보이기와 더 보기 버튼, json-server 쓰기(POST→PATCH→DELETE, 404면 다시 POST, 서버가 꺼져도 휴대폰 저장, 빠르게 담았다 빼도 서버에 찌꺼기 없음), 페르소나 3명 오추천 0건, 성향별 순위, 금리 상승 보너스 한도, 파킹통장 조건, 작은 화면(360px)+큰 글씨 전체 화면 넘침, 설문 이전·X 버튼 등
- `npm run test:data` 26개: finlife 변환(나이·한도·첫 거래·판매 한정 읽기), 로고, ECOS 변환, 자체 통계(평균·가운데값, 아이 전용 빼기, 시중 평균 비교, 금리 기록으로 본 변화)

### 실기기 · 사용자 리뷰

- 실기기: 개발 PC가 Windows이고 휴대폰이 iPhone이라 iOS 빌드(Xcode 필요)를 할 수 없어, Android APK를 에뮬레이터(BlueStacks)에서 실행한다 (교수님 의견). 설치 사진: [BlueStacks에 설치됨](docs/screenshots/09_bluestacks_installed.jpg) · [BlueStacks에서 실행](docs/screenshots/10_bluestacks_running.jpg) (12/21, `app-debug.apk`). 30초 데모: 발표 영상의 '사회 초년생' 시연 장면
- 사용자 리뷰 2~3명: [docs/reviews.md](docs/reviews.md) (반영 · 보류 · 안 함)

### 알려진 한계

- 서버 쓰기가 실패한 것은 다시 보내지 않는다 (다음 진단·담기 때부터 다시 맞춰짐). 여러 기기 사이 동기화는 하지 않는다.
- 금감원은 상품별 지난 금리를 주지 않아서 금리 기록은 2026-12-10부터 쌓인다. 그 전 흐름은 한국은행 시중 평균으로만 보여 준다.
- 파킹통장 공시는 API가 아니라서 `tools/finlife/parking.json`을 손으로 갱신해야 한다. 저축은행 파킹통장은 아직 없다.
- 투자 상품(ETF·주식·코인)은 예시 데이터이고, '나쁜 해' 하락폭은 위험 등급별 어림값이다.
- 금리는 모두 12개월 단리로 계산한다. 비과세종합저축 요건은 가입 전에 은행에서 다시 확인해야 한다.
- 로고는 뱅크샐러드 CDN의 금융회사 심볼을 받아 쓴다 (권리는 각 금융회사).

## 6. 실행 방법

```powershell
flutter pub get
npm install                    # json-server 0.17.4
npm run server                 # 상품 서버 http://localhost:3000 (db.json)
flutter run -d chrome          # 웹 미리보기 (서버 없이: --dart-define=DATA=mock)
flutter build apk --debug      # 에뮬레이터용 APK
flutter test
npm run test:data              # 데이터 변환 테스트
```

| 실행 대상 | 서버 주소 | 바꾸는 법 |
|---|---|---|
| Chrome (웹) | `http://localhost:3000` | 기본값 |
| Android 에뮬레이터 | `http://10.0.2.2:3000` | 기본값 (자동) |
| 실기기 (같은 Wi-Fi) | `http://<PC IP>:3000` | `--dart-define=API_BASE=http://192.168.0.10:3000` |
| 서버 없이 (예시 데이터) | 없음 | `--dart-define=DATA=mock` |

### 실제 금리 받기 (금융감독원 finlife · 한국은행 ECOS)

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

## 7. 참고 자료와 AI 사용 기록

### 공식 문서 · 자료

- Flutter: https://docs.flutter.dev · provider: https://pub.dev/packages/provider · http: https://pub.dev/packages/http · shared_preferences: https://pub.dev/packages/shared_preferences
- json-server 0.17.4: https://github.com/typicode/json-server/tree/v0.17.4
- 금융감독원 금융상품한눈에 오픈 API: https://finlife.fss.or.kr/finlife/api/fdrmDpstApi/list.do?menuNo=700052
- 한국은행 경제통계시스템(ECOS) 오픈 API: https://ecos.bok.or.kr/api/
- 은행연합회 입출금자유예금 비교공시: https://portal.kfb.or.kr/compare/free_deposit.php
- 스타터 가이드: https://github.com/hongsw/gai3008-final-starter

### AI 사용 기록 (도구: Claude Code)

모든 커밋 마지막에 `AI: 도구 / 받아들임 / 고침 / 버림`을 남겼다 (`git log`). 요약:

| 구분 | 예 |
|---|---|
| 받아들임 | 화면·ViewModel·Repository 3층 구조, FutureBuilder 4상태 화면, finlife → db.json 변환 스크립트, 성향별 추천 비율로 순위 매기기 |
| 고침 | 실제 finlife 응답을 보니 한 달 한도가 글이 아니라 `max_limit` 칸에 있어 변환을 고침, '가장 유리해요'가 순위 1등에 붙던 것을 세후 금리 1등으로, 계산기가 한 달 한도를 넘겨 계산하던 것, 설문 자동 넘김이 스크린리더 사용자의 읽던 자리를 바꾸던 것 |
| 버림 | 실제 상품의 지난 금리를 지어내기(자료가 없음), 실제 은행 이름에 지어낸 파킹통장 금리 붙이기, 앱이 실행 중에 은행 사이트에서 로고 받기, 앱이 금감원 API를 직접 부르기(키 노출) |

AI 규칙: [AGENTS.md](AGENTS.md) · 계획: [docs/goal.md](docs/goal.md) · 확장: [docs/menu.md](docs/menu.md) · 진행 기록: [docs/progress.md](docs/progress.md) · 발표 근거: [docs/evidence.md](docs/evidence.md) · 스토어 페이지: [docs/store.md](docs/store.md) · [이미지](docs/store_page/store_page.png) · 등록정보·출시 계획: [docs/store-listing.md](docs/store-listing.md) · 포트폴리오: [docs/portfolio.md](docs/portfolio.md)
