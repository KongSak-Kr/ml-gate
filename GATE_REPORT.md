# 2026-12-13 · M5 인쇄 출력 검증

**상태** M5 작업 브랜치 40dbe0b · main fb3a930 · Playwright 403/403 · 빌드 OK · 인쇄 미리보기 판정 대기

## 이번 작업
- 40dbe0b에서 업로드할 때의 이미지 축소를 없애고 PDF 원본 판형과 쪽별 해상도를 보존했다. 무손실 RGB로 페이지를 묶고 원본과 300 dpi 인쇄 크기를 선택할 수 있다.
- 한글 서체 로딩과 캔버스에 상속된 UI 자간 문제를 수정했다. 두 한글 글꼴과 강조색의 화면·합성본 픽셀을 비교하고 PDF 안의 이미지 픽셀 수, 순서와 인쇄 크기를 검사했다.

## 기존 테스트 수정
- deep-stress.spec.ts의 A1-2가 기존 1000px 강제 축소를 직접 요구해 M5와 충돌했다. 원본 4000×20과 20×4000 유지 및 해당 영역 높이 제한으로 바꿨다. 변경 전 실패와 사유를 확인해 DECISIONS에 남겼다.

## 사용자 눈확인
1. 여러 쪽을 편집한 뒤 출력 설정에서 PDF와 전체 페이지를 고른다. 쪽수와 순서, 각 쪽의 가로·세로 방향이 맞아야 한다.
2. 300 dpi를 선택하고 인쇄 미리보기를 실제 크기로 연다. 안내한 mm와 일치하고 한글과 색 강조가 같은 위치에 선명하게 보이면 통과다.

## 다음 작업
M6 합성 원고 완주 테스트와 실물 리허설 체크리스트를 준비한다.

---

# 2026-12-13 · M4 자동저장과 파일 복구

**상태** M4 작업 브랜치 e388ec5 · main fb3a930 · Playwright 400/400 · 빌드 OK · 사용자 확인 대기

## 이번 작업
- e388ec5에서 자동저장, 처리 중 저장 차단, 미저장 경고와 이동 전 저장을 연결했다. 저장 공간 오류 시 편집 화면을 유지하고 파일로 백업할 수 있다.
- .mlproj 파일 하나에 원본들, 각 쪽의 작업 이미지와 원문·번역, 글꼴, 색 강조, 용어집을 포함했다. 새 브라우저에서 복원하고 원본 2개의 바이트까지 대조했다. 손상된 파일은 복원 전에 거부한다.

## 기존 테스트 수정
- a-cancel-and-rehydrate.spec.ts의 B는 버그 관찰용으로 두 번째 영역이 사라져야 성공했다. M4 요구에 맞춰 저장본과 재진입 화면 모두 두 영역이 남아야 성공하도록 바꿨다. A와 B의 최초 조회는 저장소가 설치될 때까지 기다린다. 수정 전 DECISIONS에 기록하고 변경된 테스트의 실패를 확인했다.

## 사용자 눈확인
1. 예제 문장과 글꼴을 바꾸고 즉시 작업 보관함으로 돌아간다. 다시 열 때 마지막 변경이 보이면 통과다.
2. 프로젝트를 백업하고 새 브라우저에서 백업 열기를 누른다. 원본 대조와 번역, 색 강조, 용어집이 같고 기존 프로젝트가 별도로 남으면 통과다.

## 다음 작업
M5 인쇄 크기, 해상도와 한글 출력 대조를 진행한다.

---

# 2026-12-13 · M3 페이지 번역과 프로젝트 용어집

**상태** M3 작업 브랜치 cd89d17 · main fb3a930 · Playwright 395/395 · 빌드 OK · 실제 번역 품질 확인 대기

## 이번 작업
- cd89d17에서 두 모델 제공자의 구조화 번역을 추가했다. 페이지와 카드 묶음에서 잘못된 응답만 한 차례 다시 요청하며 실패 시 기존 작업이 유지된다. 기존 Google 번역을 유지했다.
- 용어집 편집, CSV 왕복과 프로젝트 복사, 관련 영역만 재번역 제안, 불일치 검수와 이동, 제공자·모델별 캐시를 연결했다. 제공자 검증에 모의 응답을 사용했다. 기존 테스트 수정 없음.

## 사용자 눈확인
1. 예제 용어집에서 手紙를 서신으로 지정한다. 다시 번역할 곳 3곳, 기존 편지 표기와 충돌한 2곳, 아직 번역하지 않은 1곳이 구별되면 통과다.
2. 실제 허가된 동일 원고에 대해 Google 번역과 선택한 모델의 결과를 비교한다. 지정어, 수치, 카드명, 기호, 자연스러운 한국어와 문장 길이를 점검한다. 모델 경로는 용어를 프롬프트에 전달하고 Google 경로는 번역 후 대조한다.
3. 색 강조가 있는 곳에서 재번역 경고를 취소한 뒤 기존 번역과 색이 유지되는지 확인한다.

## 다음 작업
M4 자동저장과 단일 백업 파일을 구현한다. 눈확인과 병합은 대기 중이다.

---

# 2026-12-12 · M2 데이터 보호와 원고 교정 화면

**상태** M2 작업 브랜치 5174733 · main fb3a930 · Playwright 386/386 · 빌드 OK · 통과 판정 대기

## 이번 작업
- 5174733에서 OCR·번역의 실패 원인을 분리하고 실패 대상을 다시 처리하도록 개선했다. 응답이 잘못되거나 처리 중 편집한 경우 원고를 보존한다. 실제 작업에는 모의 번역을 넣지 않는다.
- 서비스 준비 상태와 내보내기 오류 표시를 추가했다. 작업 보관함, 3쪽 예제, 원본 대조와 검수 이동, 조판·출력 도구를 연결했다. 기존 테스트 수정 없음.

## 사용자 눈확인
1. 작업 보관함에서 설정되지 않은 서비스에 설정 필요가 표시되는지 확인한다. 예제를 열어 세 쪽의 축소판과 선택한 본문, 우측 번역문이 일치하면 통과다.
2. 원본 대조를 켰다 끄고 미번역 검수 항목을 누른다. 원본과 편집 결과가 같은 위치에서 바뀌고 해당 쪽과 영역으로 이동하면 통과다.
3. 키가 없는 서비스로 원고 처리를 실행한다. 오류 이유가 보이고 기존 원문과 번역이 유지되는지 확인한다.

## 다음 작업
M3 페이지 번역, 용어집과 부분 재시도 구현. 승인받기 전까지 main 병합은 보류한다.

---

# 2026-12-12 · M1 카드 작업 복원과 ClipDrop 검증

**상태**　main fb3a930 유지 · feat/v1-m1-cards-byok 1c855ee · 360/360 통과 · 빌드 성공 · 사용자 확인 대기

**작업**
- 94af323에서 BYOK 066cb84를 작업 브랜치에 통합했다. 1c855ee에서 요청 출처 검증, 흑백 마스크 처리, 카드 일괄 작업 저장, 선택한 카드 열기를 수정했다.
- 새 테스트로 카드 저장본 누락과 3번 선택 시 1번이 열리는 오류를 먼저 확인했다. 수정 후 카드와 ClipDrop 관련 21개 테스트를 통과했다. 무효 키 오류와 헤더 검증은 모의 응답으로 확인했다. 실제 서비스에는 전송하지 않았다.

**사용자 눈확인**
1. A1–2 · 편집기에서 클라우드 지우개를 펼쳐 발급 링크와 브라우저 저장·서버 미저장 안내가 보이는지 확인한다.
2. A3 · 임의의 테스트 문자열을 저장한다. 입력란은 비고 배지가 표시되어야 한다. 삭제하면 배지가 사라져야 한다.
3. A4–5 · 민감하지 않은 합성 이미지만 이용한다. 실제 전송을 원하지 않으면 자동 검증 결과로 대체한다. 무효 키로 재생성하면 이유와 대체 엔진이 보여야 한다. 요청 키는 헤더에만 있어야 한다. 작업 후 임의 문자열은 삭제한다.
4. 카드 · 구분되는 카드 세 장을 올려 전체 OCR과 번역 후 세 번째를 연다. 세 번째가 열리고 수정·저장 후 나머지 카드의 번역도 남는지 확인한다.
5. B · 실제 ClipDrop 키와 크레딧을 사용하는 품질 확인은 선택 사항이다.

**다음**　M2에서 OCR 및 번역 실패 시 기존 데이터 보존과 재시도를 구현한다. M0·M1 모두 사용자 통과 전까지 main에 병합하지 않는다.

---

# 2026-12-12 · M0 설치 재현 및 기준선 확인

**상태**　main fb3a930 · 337/337 통과 · BYOK 066cb84 · 353/353 통과 · M0 96d994e · 339/339 통과 · 세 빌드 모두 성공

**작업**
- 원격 main에는 기준 2d09b85 이후 지시 문서만 추가됐다. 카드 보류 브랜치 원격 없음.
- 새 설치에서 ONNX 런타임 누락으로 빌드가 중단됐다. 원본 두 브랜치는 임시 의존성 설치와 모델 준비 후 기존 테스트 변경 없이 재검증했다. 첫 실행 모델 404 및 main 초기화 타이밍 실패 1건은 전체 재실행에서 해소됐다.
- feat/v1-m0-setup의 96d994e에 런타임과 잠금 파일, 모델 설치 명령 및 오류 검증 테스트 추가. Node 24 LTS에서 npm ci 후 모델 크기와 SHA-256을 확인했다. 재실행 시 기존 파일을 사용한다.
- 환경변수 이름은 문서 OCR GOOGLE_VISION_API_KEY, 카드 OCR OCR_SPACE_API_KEY, 현재 번역 GOOGLE_TRANSLATE_API_KEY다. M3에서 LLM을 선택할 수 있도록 확장한다.

**눈확인**
1. 선택 확인으로 고품질 지우개를 켜고 샘플 영역을 재생성한다. MI-GAN 표시가 나오고 원본 배경이 자연스럽게 이어지는지 본다.
2. 설치 검증은 자동화했다. main 병합은 통과 판정 후 진행한다.

**다음**　M1에서 ClipDrop을 모의 검증하고 카드 저장 및 대상 페이지 오류를 재현한다.

---

# GATE REPORT — 2026-07-19 (Opus 모드 O)

## ★★ 인페인팅 서비스화 3계층 — T0·T1·T2 코드 완료(T2 353그린+빌드, 실키 눈확인 선택·병합 대기) (2026-07-22)

서비스화 전제로 인페인팅을 **무료 기본 + BYOK 2단(+실패 폴백)** 재설계. 조사→설계→프로토타입 **게이트 조건부 통과** → 본구현 착수.

- **설계 스펙**: `docs/superpowers/specs/2026-07-19-inpainting-service-tiers-design.md` (프로토타입 실증 §5.7 반영).
- **3계층**: `BasicFillProvider`(색블록·기본·무료) < `MiganOnnxProvider`(MI-GAN, 토글·무료) < `CloudEraseProvider`(ClipDrop, BYOK). 각 단계 실패 시 아래로 **라벨 붙인 명시적 폴백**.
- **★프로토타입 실증(사용자 눈확인, 실물 격자 스캔)**: MI-GAN이 색블록 대비 **격자 생존 vs 회색 얼룩+격자 소실**로 확연 우위. **수치 합격** = 풀페이지 1973×1451 **WebGPU 추론 567ms**, 세션 ~1.0s, 모델 26.8MB. 스파이크 = `spike-inpaint/`(브랜치 `spike/inpaint-migan-prototype`).
- **본구현 반영 발견 2건**: (1) **MI-GAN 마스크 극성 반전 필수**(0=제거/255=보존, 앱 `buildMask`와 반대). (2) **마스크는 글자 경계 넉넉히 덮을 것**(테두리 잔존 시 GAN이 글자 재생성) — 프로덕션 `buildMask`는 bbox-full이라 자연 충족.
- **본구현 진행**(브랜치 `feat/inpaint-tiers`):
  - **T0 ✅** `MockInpaintProvider`→`BasicFillProvider` 개명(빌드 통과, `adefc86`).
  - **T1 ✅ 눈확인 통과·main 병합** — MI-GAN(마스크 반전·모델 캐시·진행률·토글·힌트·크레딧) + `TieredInpaintProvider` 폴백. **1차 불통과(조용한 폴백)=근본원인 asyncify wasm 누락** → prebuild 복사 자동화(`scripts/copy-ort-runtime.mjs`) + 폴백 사유·실제 엔진 라벨 UI 표면화 + 회귀 가드 `inpaint-fallback-surface`. **재눈확인 통과**(지운 자리 격자 질감 연속, MI-GAN 라벨=실행 증거, 폴백 문구 없음). **main `--no-ff` 병합**(`fc67aed`, **337 그린 + 빌드**, origin push).
  - **T2 ✅ 코드 완료·계약 검증(353 그린 + 빌드) → 실키 눈확인(선택)·main 병합 대기** (2026-07-22, 브랜치 `feat/inpaint-byok`, origin push). ClipDrop BYOK 무상태 프록시. Task 2.1~2.5 전부 TDD 완료(신규 테스트 16건):
    - **2.1 `ByokKeyStore`**(`src/lib/byok/keyStore.ts`) — localStorage `byok:<cap>`, 키 정규화(공백=없음), `hasByokKey` 게이팅. 가드 `byok-keystore`(2).
    - **2.2 `CloudEraseProvider`**(`src/lib/providers/inpaint/cloudErase.ts`) — 프록시 호출 + 상태→사용자 언어 에러(`ByokError`): 401/403=키무효, 402=크레딧소진, 그외=업스트림. **마스크 무반전**(ClipDrop 흰=제거 = 앱 관례 일치, MI-GAN 과 대조). 키 없으면 네트워크 없이 즉시 표면화. 가드 `byok-error-surface`(6).
    - **2.3 무상태 프록시** `src/app/api/inpaint-cloud/route.ts` — 키 **x-api-key 헤더 전용**→업스트림 헤더로만, **서버 미저장**, 키 헤더 없으면 400 단락(오픈릴레이·낭비 방지, 업스트림 미호출). **로그 위생**=`proxyLogLine`(key 파라미터 부재→구조적 누출 불가). 순수 계약(`buildUpstreamRequest`/`classifyStatus`) 공유. 가드 `inpaint-cloud-proxy`(5: 405·400 라우트 + 헤더전용·로그위생·상태분류 순수).
    - **2.4 `ByokSettings` UI**(`src/components/panels/ByokSettings.tsx`, InpaintControls 내) — 정직 문구("브라우저에만 저장·서버 미저장"), ClipDrop 발급 링크, password 입력·저장/삭제, 원문 재노출 안 함. 가드 `byok-settings-ui`(1).
    - **2.5 팩토리 통합** — `getInpaintProvider`: 키 있으면 clipdrop **최상위**(> migan 토글 > basic-fill). 가드 `byok-factory`(2).
    - **자율 결정**: DECISIONS 2026-07-22(마스크 무반전·에러 택소노미·mode='quality'·헤더전용·로그위생 구조화·테스트 분해). **배포 체크리스트(미구현)**: 프록시 origin 체크·마스크 grey 임계화(하드엣지 가정). **남은 것**: 실키 눈확인(선택) + main `--no-ff` 병합(사용자 게이트).
- 스펙 조건 10건 반영, Phase별 검증선(그린+빌드) + GATE 갱신(고정 URL).
- **T2=ClipDrop Cleanup**(erase형, 저환각). generative 배제. 무상태 프록시(키 헤더 전용·미저장·로그 위생), 에러 크게 표면화. Stability=2순위.

### T2 눈확인 체크리스트 (2026-07-22 — 실키 필요/불필요 구분)

> 목킹 테스트로 계약은 이미 검증됨(353 그린). 아래는 실물 UI 확인. **실키 없이 되는 것(A)만으로 부분 검증 가능** — 키 발급 원치 않으면 A만, 실키 확인(B)은 보류 가능.

**A. 실키 불필요 (키 없이 확인)**
1. **UI 발견성**: 에디터 인페인팅 패널에 "클라우드 지우개 (ClipDrop, 내 키)" 접이식 섹션이 보이고 펼치면 정직 문구·발급 링크·키 입력칸이 나오는가.
2. **정직 문구**: "키는 이 브라우저에만 저장됩니다. 서버는 요청을 ClipDrop 으로 전달만 하고 키를 저장하지 않습니다" 노출.
3. **키 저장/삭제 왕복**: 아무 문자열이나 입력→저장 → "키 저장됨" 배지 + 입력칸 비워짐(원문 재노출 안 함) → 삭제 → 배지 사라짐.
4. **무효 키 에러 표면화(실호출)**: 가짜 키 저장 후 전체 재생성 → clipdrop 이 401/403 로 실패 → **폴백 발생 안내(빨간 문구)에 "ClipDrop 실패 — 사유: API 키가 유효하지 않습니다…"** 가 뜨고 기본 채움으로 폴백(라벨=basic-fill). (실제 ClipDrop 로 무효키 1콜 감 — 과금 없음.)
5. **프록시 미저장/헤더 전용**: (선택) devtools Network 에서 `/api/inpaint-cloud` 요청이 `x-api-key` 헤더로 나가고 URL/쿼리에 키가 없는지.

**B. 실키 필요 (ClipDrop 키 발급 시에만)**
6. **클라우드 실행**: 유효 ClipDrop 키 입력→저장 → 격자/무늬 배경 페이지 전체 재생성 → 지운 자리가 basic-fill(단색)·MI-GAN 보다 깨끗한가(배경 무늬 자연 복원). 라벨=ClipDrop(실행 증거, 폴백 문구 없음).
7. **크레딧 표시(선택)**: 소진 시 402 → "크레딧이 소진되었습니다" 안내로 폴백되는지(크레딧 다 쓸 때만).

> 키 발급 없이 A(1~5)만 통과해도 계약·UI·에러표면화는 확인됨. B 는 실제 지우개 품질 우위 확인용(보류 가능).

> **채널 무결성(2026-07-19 확정·해결)**: push 정상(로컬==원격). 게이트가 옛 보고에 멈춘 원인 = `/main/` raw URL 반복조회가 **첫 결과 캐시에 고정**. 해결 = 매 push마다 **커밋 고정 raw URL** 발급(캐시 우회). 완료 정의 = push + ls-remote 해시 + 고정 URL.

## ★★ R2 인라인 colorRuns — 눈확인 통과·main 병합 완료 (2026-07-19)

색 강조를 별도 span 조각(R1) → **문단 안 인라인 colorRuns** 로 전면 전환 완료.
**최종 눈확인 통과 → `feat/r2-inline-colorruns` → main `--no-ff` 병합**(merge `3a3db98`, **329 그린 + 빌드**),
origin push, 브랜치 삭제(로컬+원격). **서버 = main 프로덕션 빌드(:3000) 가동 중.**

- **눈확인 판정**(사용자 게이트): 인라인 즉시 색 변경 O / 한 문단 다색 공존 O / **커닝 이음새 자연**
  (확대 캡처 — 색 경계 겹침·벌어짐 없음 → **클립 렌더 하드닝 불필요, 현 스택드 프래그먼트 렌더 유지** 확정) /
  내보내기 색 반영 O(실제 PNG). 관찰(cosmetic, 미수정): 영역 드래그 중 색이 한 박자 늦게 따라옴(최종 위치 정상, USAGE_ROUND 기록).
- **후속 후보(조용한 소실 아님)**: notices UI 패널(편집/번역 경로엔 개수 명시 확인 다이얼로그 존재).

설계·Phase 계획 = `plans/2026-07-18-r2-implementation-design.md`(Claude+Sol 대조 → Sol 마스터 스펙 채택). 상세 결정 = DECISIONS 2026-07-19.

- **Phase 0 ✅** 설계+대조+합의(`1a69d4c`).
- **Phase 1 ✅** 스키마(ColorRun/colorRuns) + `colorRuns.ts`(normalize/runFragments) + wordBox 다줄 + 기본 렌더(에디터+내보내기) + cloneRegions. 가드 `colorruns.spec` 11. **309 그린 + 빌드**(`d160602`). R1 잠정 유지.
- **Phase 2 🔵(코어 완료)** setColorRun 계약 + setRegionText 재매핑(오착색<색벗김) + 번역 clear + colorRunNotices. 가드 `colorruns-edit`(7)+`colorruns-store`(6). **322 그린 + 빌드**(`70b5eba`).
  - **번역 clear 도달성 확인**(사용자 요청): "자동 번역"·카드 번역이 기번역 영역을 재번역(전면교체)해 색 강조를 지우는 경로 = **사용자 도달 가능** 확인 → 재번역 전 지워질 색 강조 **개수 명시 확인 다이얼로그** 추가(양 경로), 취소=보존. 가드 `translate-colorrun-warning`(2). **324 그린 + 빌드**(`25b332c`).
  - **남은 하위**: 클립 렌더 하드닝 + 에디터↔내보내기 픽셀 패리티 + notices UI 패널 + ingress 정규화 검증.
- **Phase 3 ✅(331 그린 + 빌드, `d7bb603`)** 로드 경계 span→colorRun 마이그레이션(`migrateColorSpans`, 텍스트 유일-일치 추론) + persistent `conversionHolds`(WorkSession 왕복) + 앰버 보류 배너(`ColorSpanHoldBanner`, 에디터·카드) 수동 삭제. 애매/무매치는 조용히 버리지 않고 보류(사전 원칙). 가드 `colorruns-migration`(7). scale-stress 를 colorRuns 로 전환. **R1 span 생성 UI 는 잠정 공존**(로드 시에만 변환).
- **Phase 4 ✅(329 그린 + 빌드)** UX 컷오버 + R1 전면 제거 완료. 3 컷오버(각 전체 회귀 그린 후 진행):
  - **컷오버 1**(`60aea2a` 다음, 329): TextStylePanel `setColorRun`(조각 없이 문단 안 즉시 색 변경 + "색 제거" 버튼=base색 적용) + RegionListPanel "다색 N" 뱃지(span 행/토글 삭제). 구 UI 스펙 재작성(partial-color-span→colorruns-ux, colorspan-list-collapse→colorruns-list-badge).
  - **컷오버 2**(328): store `addColorSpan`·`Region.isColorSpan`·`textNodeRegistry.ts` 삭제, mask `isInpaintBackground` 제거(전 region 배경, locked 만 제외), useOcr 경고 colorRuns 총수. 구 span 스펙 5종 colorRuns 로 승계/구조적 소멸 근거 DECISIONS 기록.
  - **컷오버 3**(329): 로드 경계 colorRuns 정규화(malformed→canonical) + DECISIONS.
  - **미착수(후속 후보, 조용한 소실 아님)**: 렌더 클립 하드닝(아래 커닝 드리프트 눈확인 후 판단), notices UI 패널(편집/번역 경로엔 개수 명시 다이얼로그 존재).

## R2 눈확인 체크리스트 (통과 기록, 2026-07-19)

> ✅ 전 항목 통과 → main 병합 완료. 아래는 판정 근거 기록.

1. **인라인 색 적용(조각 없음)**: 영역 선택 → 편집칸 번역문에서 단어 드래그 → 색 선택(스와치/픽커) → "선택 단어 색 강조". 새 조각/드래그 없이 그 단어만 색이 바뀌고 문단 흐름(줄바꿈·정렬) 그대로인가.
2. **색 변경**: 이미 색 있는 단어를 다시 다른 색으로 강조 → 즉시 새 색으로 교체되는가(중복/잔색 없이).
3. **색 제거**: 색 있는 단어 선택 → "색 제거" → 기본색으로 돌아가고 나머지 색 구간은 보존되는가.
4. **★커닝 드리프트(클립 렌더 하드닝 판정용)**: 색 글자와 주변 검정 글자의 **간격·정렬이 자연스러운지** — 색 경계에서 글자가 겹치거나(overlap) 벌어지는(gap) 현상이 없는지. 확대해서 색 단어 앞뒤 이음새를 본다. 드리프트가 보이면 = 클립 기반 풀텍스트 클론 렌더로 하드닝 필요(합의안 §1). 자연스러우면 = 현 스택드 프래그먼트 유지.
5. **목록 뱃지**: RegionList 부모 행에 "다색 N"(색 구간 수) 뱃지가 뜨고, 별도 span 행/접기 토글이 없는가.
6. **내보내기 일치**: 내보낸 PNG/PDF 의 색 강조가 화면과 동일 위치·색인가(에디터↔내보내기 동형).
7. **편집 재매핑**: 색 단어 뒤/앞 텍스트를 편집 → 색이 엉뚱한 글자로 옮겨가지 않는가(어긋나면 그 색만 벗겨지고 알림). 번역문 앞부분 삽입 시 색 구간이 따라 밀리는가.
8. **재번역/재-OCR 경고**: 색 있는 영역 재번역("자동 번역")·재OCR 시 "색 강조 N곳 사라짐" 개수 명시 확인 다이얼로그가 뜨고 취소=보존인가.
9. **마이그레이션 보류 배너**: 구 R1 span 세션 로드 시 자동 변환 + 애매/무매치는 앰버 배너("색 강조 변환 검토 N개")로 표면화되는가.
10. **인페인트**: 색 강조 있는 영역 전체 재생성 → 색 단어 아래 원문 픽셀도 함께 지워져 원문 비침이 없는가.

> 아래는 R2 병합 이전(main `da1bbb6`) 밤샘 배치 기록 — 현재 main 은 R2 병합본 `3a3db98`.

---

# GATE REPORT — 2026-07-18 밤샘 auto 배치 (Opus 모드 O)

**상태**: main = `91c2c4f`(③·(a) 병합 포함, 눈확인 브랜치 전부 소진), origin 동기, 병합 후 회귀 그린(298 통과)+빌드. **서버 = main 프로덕션 빌드(:3000) 가동 중 = "ㄱ 준비됨"**.

## 아침 판정 완료 (2026-07-18 아침)
1. ✅ 자율 병합 임시 브랜치 4개 삭제(-d, main 완전 병합 확인): session-type-routing-gate·vision-surface-processing-errors·legacy-roletier-normalize·scale-stress-harness.
2. ✅ ③ `feat/colorspan-list-collapse`(B+C) 눈확인 통과 → `--no-ff` 병합(RegionListPanel roleTier `!= null` 자동 해소·검증) → 회귀 294 그린 → push → 브랜치 삭제.
3. ✅ (a) `fix/new-project-reset-confirm` 눈확인 통과 → e2e 로 관찰 두 갈림 판정(Test A: 취소는 store 무해 / Test B: 재진입 re-hydrate 는 main 에도 있던 기존 동작) → `--no-ff` 병합 → 회귀 298 그린 → push → 브랜치 삭제. 가드 `tests/a-cancel-and-rehydrate.spec.ts`.
4. 카드 브랜치 2개(`fix/card-batch-autosave`·`fix/card-open-correct-page`) 계속 보류(카드 실파일 확보 후 눈확인).
- 관찰 기록(수정 안 함, `USAGE_ROUND_2026-07-14.md`): (i) "번역된 영역 11/10" cosmetic(span 이 분자만, parentId 파생배제 때 일괄) (ii) **re-hydrate 미저장 소실 = 완주 지뢰 후보**(dirty 세션 재진입 시 IndexedDB 저장본이 in-memory 덮음, 기존 동작, 완주 빈도 관찰 후 판단).

## 템플릿 리뷰 MAJOR 3건 — R2 병합 후 재판정 (2026-07-19)
- **#2 span→템플릿 payload 오염** → **무효·닫음**: 오염원 = 별도 span region(isColorSpan, 부모 tier 상속)이 `buildTemplatePayload`/`deriveSizeSet` 에서 phantom 멤버로 카운트되던 것. R2 로 span region 이 소멸(색 강조 = 부모 인라인 colorRuns)하여 파생 대상은 실 콘텐츠 region 뿐 → counts/bodyIndex 오염원 자체가 없음. `!isColorSpan` 필터 불필요(구조적 해소).
- **#3 span tier stranding** → **무효·닫음**: 고립될 별도 조각(span)이 없음. 색 강조는 부모 region 의 colorRuns 이고 렌더 프래그먼트가 부모 `fontSettings`(size/family/weight)를 읽어 티어 변경을 자동 추종(fill 만 강조색). 가드 = `colorruns-ux` "티어 크기/글씨체 변경 → colorRuns 보존, 부모 타이포 자동 추종".
- **#4 busy 중 저장** → **해결·닫음**(2026-07-19, 자율 병합 `e14309a`): SaveControls `disabled` 조건에 `isBusy` 추가 — 배치 OCR/번역/재생성 진행 중 중간저장 차단(중간 스냅샷이 정상 저장본 덮는 무결성 사고 방지) + busy 중 안내 문구 + 해제 후 정상 저장. busy-lock 패턴(장시간 버튼·undo 잠금 전례) 확장이라 눈확인 면제. 가드 `tests/save-busy-lock.spec.ts` 2건. **331 그린 + 빌드.**

## 완료 (자율 병합 + push — 검증선 통과, 브랜치는 삭제됨)
1. **#3 (b)+(c) 세션 경계** → main: openSession 이 type 으로 라우팅(카드=/cards) + 저장 직전 크로스모드 type 게이트(CrossModeSaveError 표면화). `tests/session-boundary.spec.ts` 4건.
2. **Vision wipe (#5 부류·문서 모드)** → main: Vision 200+`responses[].error` 를 던져 페이지 wipe 방지. `OcrProcessingError` 공통화. `tests/vision-adapter.spec.ts` +2.
3. **레거시 roleTier 손상(Sol 리뷰 #5)** → main: 로드 시 roleTier=null 정규화 + 필터 `!= null` 방어(setTierFont(undefined) 전 페이지 폰트 덮어씀 차단). `tests/legacy-roletier.spec.ts`.
4. **스케일 스트레스 하네스** → main: 40p×25+span60 전 파이프라인 불변식+수치. `tests/scale-stress.spec.ts`.

## 보류 (눈확인 게이트 — 병합 금지, 판정 후 --no-ff)
- **`fix/new-project-reset-confirm`** (신규, 이번 배치): #3 (a) — "새 프로젝트" 클릭 시 잔존 세션 확인 후 리셋(window.confirm). 285 그린. `tests/new-project-reset.spec.ts` 2건. ★첫 mount-effect 방식이 테스트 레이스 유발 → DashboardScreen 클릭 지점으로 이동해 해소(DECISIONS 상세).
- **기존 보류 3건**(2026-07-16~17, 이제 main 보다 9+ 커밋 뒤): `feat/colorspan-list-collapse`(B+C), `fix/card-batch-autosave`(#1), `fix/card-open-correct-page`(#2). 각 판정 통과 시 병합(3-way, 파일 분리라 충돌 예상 안 됨).

## 판단 요청 (아키텍처/설계 — 밤샘 단독 재설계 금지로 기록만)
- **parentId vs R2 결정**: `plans/2026-07-18-parentId-vs-R2-design.md` — 추천 **Option A(parentId)**, 뒤집는 데이터 = **OP2(한 부모 2+색 흔함)**. 완주 관찰 3포인트 매핑 완료 → 데이터 오면 즉시 결정.
- **템플릿 리뷰 잔여 MAJOR 3건**: 위 "템플릿 리뷰 MAJOR 3건" 섹션 참조(#2 payload 오염 / #3 stranding / #4 busy 저장). #2·#3 은 parentId 패키지, #4 는 writer-lock. 판정은 완주 후.
- **에러 정책(기록)**: generic provider 에러→Mock 폴백이 실데이터 덮음 / 빈 정상 OCR→기존작업 카드 wipe / export 에러 UI 미표면화.

## 다음 (아침 ㄱ 이후)
1. 보류 4브랜치 눈확인 → 병합 판정.
2. 실사용 완주(설정집 5p~끝) 재개 → OP1/OP2/OP3 관찰 로그(`USAGE_ROUND_*.md`) → parentId/R2 확정.
3. 위생 후속: ReflowControls React key 경고 원인 규명(현재 cosmetic, 모든 .map key 보유해 불명).
