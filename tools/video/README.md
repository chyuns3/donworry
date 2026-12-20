# 발표 영상 만들기 (tools/video)

6분 이내 발표 영상을 **대본 → 내 목소리 녹음(웹) → 목소리에 맞춰 앱이 움직이는 영상**으로 만든다.

| 파일 | 하는 일 |
|---|---|
| `script.json` | 장면 12개의 대본. `[[신호]]` 자리에서 화면이 바뀐다. 앱 장면은 신호마다 누를 버튼(`cues`)이 있다 |
| `studio.html` + `studio-server.mjs` | 녹음 스튜디오 (http://localhost:4100). 대본을 보며 녹음하고 신호 자리에서 스페이스 |
| `tts.mjs` | 예시 목소리 (Windows 한국어 음성)로 `takes/sample` 을 만든다. 길이·흐름 미리 보기용 |
| `render.mjs` | 녹음에 맞춰 슬라이드를 넘기고, 앱(웹 빌드)을 실제로 눌러 가며 화면을 녹화해 `out/donworry.mp4` 와 `out/slides.pdf` 를 만든다 |
| `slides.html` | 슬라이드와 앱 장면 배경(휴대폰 틀) |
| `app-driver.mjs` | 앱을 접근성 이름으로 찾아 누르는 도우미 (누르는 곳에 동그라미) |

## 순서

```powershell
cd tools/video
npm install            # 처음 한 번 (playwright-core만, 브라우저는 설치된 Chrome을 씀)
npm run sample         # 예시 목소리 만들기
node render.mjs --sample   # 예시 영상 → out/donworry-sample.mp4
npm run studio         # 녹음 스튜디오 → http://localhost:4100
```

스튜디오에서
1. 왼쪽에서 장면을 고르고 `R`(또는 ● 녹음 시작) → 3, 2, 1 뒤에 말하기 시작
2. 보라색 `⏎ 신호`에 닿는 말을 할 때 `스페이스` (오른쪽에 그때 바뀔 화면·누를 버튼이 보임)
3. `Enter`로 끝내고 저장 → 들어 보고 마음에 안 들면 다시 녹음 (`Esc` 취소)
4. 다 녹음하면 **내 목소리로 영상 만들기** → `out/donworry.mp4` (녹음 안 한 장면은 예시 목소리로 채움)

- 위쪽 막대가 예상 길이다. 6:00을 넘으면 빨갛게 바뀐다.
- 영상 만들기 전에 3000번 json-server는 끈다. 영상용으로 `db.json` 사본을 따로 띄워서 원본 데이터가 바뀌지 않는다.
- 앱 화면은 `build/web`(릴리스 웹 빌드)을 쓴다. 앱을 고쳤으면 `node render.mjs --build`.
- 한 장면만 다시: `node render.mjs --only s06`
- 녹음(`takes/`)과 영상(`out/`)은 git에 올리지 않는다.
