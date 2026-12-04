# 인수인계 · 키트 v3 (로컬 Windows 검증 반영)

작성: 2026-12-04 · 키트 v3 · 저장소 `KongSak-Kr/ml-gate` 브랜치 `ccr-e8eb0a40-hungku`, 경로 `y900-guide/`

로컬 세션(사용자 Windows PC의 Claude Code)이 이어서 완성할 일과, 실기기 검증을 벽돌 없이 하기 위한 절차를 적었다.
작업 규칙은 `AI_GUIDE.md`를 따른다. **태블릿에 쓰는 작업은 로컬 세션도 하지 않는다. 버튼은 사람이 누른다.**

---

## 1. 지금까지 된 것

| 파일 | 내용 |
|---|---|
| `START_HERE.html` | 따라하기 8단계 + 상세보기 + 비상 카드 (= `../Y900_TB522FU_Global_ROM_Manual_v3.html`) |
| `1_SETUP_PC.bat` → `scripts/setup_pc.ps1` | 7-Zip, VS Build Tools(C++), Rust, lapiSwitch 1줄 수정 빌드, adb, Google USB 드라이버(저장소 추가만), Qualcomm 드라이버 |
| `2_GET_ROM.bat` → `get_rom.ps1` | 구글 드라이브 047 RAR 다운로드(이어받기), 7-Zip 테스트·풀기, 롬 검사, 경로 클립보드 복사 |
| `3_CHECK_ROM.bat` → `check_rom.ps1` | 롬 폴더 검사 (필수 파일, zst, vbmeta_system 빌드 지문의 모델·리전) |
| `4_RUN_LAPISWITCH.bat` → `run_lapiswitch.ps1` | 사전 점검 게이트 → '시작' 입력 → lapiSwitch 실행 → 잠들기 방지 → 종료 후 백업 복사 |
| `scripts/preflight.ps1` | 읽기 전용 사전 점검 12항목 (adb: devices / getprop / dumpsys battery / kill-server만) |
| `5_DIAGNOSE.bat` → `diagnose.ps1` | 장치 관리자 읽기로 태블릿 모드(EDL 9008 / CrashDump 900E / Fastboot / ADB)와 드라이버 상태 표시 |
| `0_STATUS.bat` → `status.ps1` | 준비 상태 표 |
| `AI_GUIDE.md` (+ CLAUDE/AGENTS/GEMINI.md) | AI 허용·금지·멈춤 지점 |
| `files/lapiSwitch-aef3b81-source.zip` | 원본 소스 (GPL-3.0). SHA-256 `ECCC5FEC…0897` |

### 근거로 확인한 사실

- **lapiSwitch 소스 (코드 직접 확인)**
  - TB522FU 쓰기는 `deviceinfo_write = false` 한 줄로 막혀 있다.
  - TWRP의 device 값은 커밋 a28c499부터 모델명 `TB522FU`로 인식한다. codename 수정은 필요 없다.
  - 펌웨어 검사: vbmeta_system 서명키(Lenovo 키·testkey만), 모델, vendor_boot 리전 = 빌드 지문 리전, 로더, 필수 이미지.
  - 버전 상한: PRC `261026C`, ROW `261020W`.
  - 흐름은 10단계다. TWRP와 EDL 연결은 각각 최대 3분 기다린다.
  - **ADB는 adb.exe 없이 libusb(adb_client)로 직접 붙는다.** Windows가 TWRP의 ADB 인터페이스에 WinUSB를 연결하지 못하면 TWRP를 못 찾고 3분 뒤 멈춘다. 디시 실패 사례(덤프 중 TWRP 180초 초과 → CrashDump 루프)의 원인 후보다(미확정).
- **개발자 답변 (이슈 #1):** TB522FU 쓰기는 실기기 테스트에 성공했다. 공식 비활성화는 개인 판단이다.
- **성공 보고 (이슈 #2, 1명):** 전환 성공, OTA 2회 정상, 키보드 백라이트 색 변경 불가.
- **한국 성공 기록 (1대):** 2.5.10.028(260924) → ROW 18.5.11.047, KR, 롤백 초기화, 언락 없음.
- **롬:** XDA 7번 댓글의 구글 드라이브. `…18.5.11.047_ST_260828.rar`, 9.4G (사용자 캡처로 확인).
  - 실측 (2026-12-04, 이 PC에서 받은 파일): 크기 10,080,773,677바이트, SHA-256 `E4626DBF50DA1FC8CFB65688055801B91FCB3489925DC3FAAA81822773E63F5F`, 7-Zip 테스트 통과. 풀면 16.9GB · 파일 129개 · super 조각 8개. vbmeta_system 빌드 지문 `qti/TB522FU/TB522FU:17/CQ2A.260712.001-CP2A.260605.016/11.047.260828W:user/release-keys` (같은 이미지 안에 끝이 `/47:user/release-keys`인 지문도 있음). 롤백 인덱스 boot 1749081600, vbmeta_system 1785888000 (관문 3과 같음). `common.ps1`의 `$RomSize`·`$RomSha256`에 넣음.
- **Lenovo HT102605:** Software Fix는 중국 본토 판매 태블릿을 지원하지 않는다.
- **넷플릭스 L3:** 중국롬에서도 DRM Info는 L1인데 넷플릭스 앱은 L3라는 Reddit 기기 보유자 증언이 있다. 넷플릭스 인증 목록에 없어서라는 추정이다.

---

## 2. 로컬(Windows) 검증 결과 (v2 키트 기준 · 2026-12-04)

검증 PC: Windows 11 빌드 26300, Windows PowerShell 5.1. 태블릿 없이 PC 쪽만 확인했다. 고친 내용은 아래 "v3 수정 기록"의 F 번호.

| # | 항목 | 통과 기준 | 결과 |
|---|---|---|---|
| 1 | 모든 `.ps1` 문법 검사 | `ParseFile()` 오류 0개, UTF-8 BOM | **통과.** 오류 0개, 모두 BOM |
| 2 | `0_STATUS.bat` | 표가 나오고 종료 코드 0/2 | **고쳐서 통과.** 표·한글 정상. status.ps1은 2로 끝나는데 .bat 종료 코드가 0으로 사라짐 → F1 |
| 3 | `1_SETUP_PC.bat` 실제 실행 | 7단계 모두 OK, 다시 실행하면 "이미 …", `Test-LapiBuilt` = true | **고쳐서 통과.** v2 실행: 7-Zip이 23.01로 설치됨 → F2. Build Tools·Rust는 이미 있음. lapiSwitch 빌드 성공(3분 23초), `Test-LapiBuilt` = true, adb·Google USB 드라이버 OK. Qualcomm 드라이버 설치 실패(pnputil `/force`) → F3. 롬을 풀기 전에 7-Zip을 공식 GitHub 주소에서 26.06으로 직접 올려서, 출처가 제3자인 RAR을 23.01로 연 적은 없음. v3 재실행 결과는 아래 |
| 4 | 빌드한 lapiSwitch | TB522FU가 "덤프만 지원"이 아님 | **통과.** 생성된 `devices.rs`에 TB522FU `deviceinfo_write: true`. `cargo test`는 예상한 단언 1개(lib.rs:246)만 실패. `--demo` 화면에 "지원 기기 · TB522FU", 펌웨어 플래싱 활성 |
| 5 | `2_GET_ROM.bat` | 직접 다운로드, 이어받기, 실패 시 브라우저 안내, 크기·SHA-256 기록 | **통과 + 값 기록.** 직접 다운로드 동작. 549MB에서 curl을 끊고 다시 실행 → 남은 8.87GB부터 이어받음. 끊긴 경우 .part 유지 + 브라우저 페이지 열림. N 답하면 브라우저 안내. 값은 1절에 기록 → F4 |
| 6 | 롬 검사 | 실제 vbmeta_system에서 ROW, super 조각 수 | **통과.** ROW, super 8개, 롤백 인덱스 일치. 지문 순서에 덜 민감하게 보강 → F9 |
| 7 | `preflight.ps1` (태블릿 없이) | 태블릿 [중단], PC 항목 정상, 기록 파일 | **통과.** 태블릿 [중단], PC 항목 정상, 기록 파일 UTF-8 BOM, 종료 코드 2 |
| 8 | `diagnose.ps1` | 기기 없을 때 안내 문구 | **통과.** 안내 문구 정상, 종료 코드 0. 기록 파일이 비어 있던 문제 → F7 |
| 9 | 잠들기 방지 | `powercfg /requests`에 SYSTEM/DISPLAY | **통과.** 유지 중 powershell.exe의 DISPLAY·SYSTEM 요청이 보이고, 해제 후 사라짐. run_lapiswitch는 태블릿 없이 사전 점검을 못 넘으므로 같은 코드(43~53줄)를 따로 떼어 시험함. `powercfg /requests`는 관리자 권한 필요 |

- v3 재실행 결과 (항목 3): 1회차 - Qualcomm 설치 프로그램 `--install` 종료 코드 1(같은 pnputil 문제) → 예비 방법 `pnputil /add-driver qcwdfser.inf /install` 종료 코드 0 → "[OK] Qualcomm USB 드라이버 설치 완료 (qcwdfser.inf)". 2회차 - 7단계 모두 "이미 …", 종료 코드 0.
- v3 재실행 결과 (그 밖):
  - `0_STATUS.bat`: 모든 항목 OK, 종료 코드 0.
  - `4_RUN_LAPISWITCH.bat` (태블릿 없이): 사전 점검의 [중단]은 "태블릿 연결" 하나뿐, .bat 종료 코드 2 (F1 확인), lapiSwitch는 열리지 않음.
  - `3_CHECK_ROM.bat`·`5_DIAGNOSE.bat`: 종료 코드 0.
  - `2_GET_ROM.bat` 전체 경로 재실행 (풀어 둔 폴더를 다른 곳으로 옮긴 뒤): SHA-256 일치 → 7-Zip 테스트 → 압축 풀기 → ROW, super 8개, 종료 코드 0.

수정할 때마다 키트와 매뉴얼 버전을 올린다(v3 → v4). 이미 전달한 파일은 덮어쓰지 않는다.

---

## v3 수정 기록

한 줄에 하나씩: 무엇을 고쳤나 — 왜.

- **F1** `.bat` 6개: powershell 종료 코드를 `RC`에 저장하고 1일 때만 pause, `exit /b %RC%`로 돌려줌 — 마지막 `if errorlevel …` 줄이 코드를 0으로 덮어써서 status.ps1의 2가 .bat에서 0으로 사라졌음.
- **F2** `setup_pc` 1단계: 7-Zip 주소를 GitHub(`github.com/ip7z/7zip`) 절대 주소에서 먼저 찾고 예전 상대 주소는 예비로, 설치된 7z.exe가 24.09 미만이면 업데이트, 서명 없음은 놀라지 않게 "참고"로 — 다운로드 페이지가 바뀌어 옛 정규식이 23.01(CVE-2024-11477·CVE-2025-0411)을 골랐음.
- **F3** `setup_pc` 7단계·`Test-QcomDriver`·안내 문구: 설치 프로그램을 관리자 권한 `--install`로 실행해 종료 코드와 기록 폴더(`%ProgramData%\Qualcomm\QUD`)를 보여 주고, 실패하면 풀린 `qcwdfser.inf`의 카탈로그 서명(Valid) 확인 후 `pnputil /add-driver … /install`(/force 없음)로 예비 설치, 확인 기준을 lapiSwitch와 같게(`qcwdfser.inf`만, `qcserlib.inf` 제외), "lapiSwitch 기기 화면에서 설치" 안내를 "1_SETUP_PC 다시 실행 → 재부팅"으로 — 이 Windows 빌드의 pnputil이 Qualcomm `qdinstall.exe`가 쓰는 `/force`를 거부해 설치가 실패하고, 앱의 설치 버튼도 같은 exe라 막다른 안내였음.
- **F4** `get_rom` 완료 판정: `.part`가 정확히 10,080,773,677바이트이고 머리가 `Rar!`일 때만 완료, 더 크거나 머리가 다르면 손상으로 보고 삭제를 권함(자동 삭제 안 함), 추천 RAR은 SHA-256 확인 후 다르면 멈춤, 실패 메시지에 curl 종료 코드 — `8GB 이상`이면 완료로 보던 기준은 8.59~10.08GB의 덜 받은 파일을 .rar로 바꿔 이어받기를 잃게 했음.
- **F5** 로그: curl·7-Zip·cargo·rustup-init 실패 메시지에 종료 코드를 넣음(cargo는 `2>&1` 없이) — 일부 실행 환경에서 Start-Transcript가 외부 프로그램 출력을 담지 못해 로그에 실패 원인이 남지 않았음.
- **F6** `status` 여유 공간: 롬 image 폴더가 검사를 통과하면 10GB, 아니면 35GB 이상을 요구하고 기준을 표에 표시 — 롬 준비 후(약 31GB 사용) 60GB PC는 영원히 "필요"로 나왔음.
- **F7** `diagnose` 기록 파일: 시각이 든 머리줄과 "태블릿 관련 USB 장치 없음"(또는 장치 목록)을 씀 — 장치가 없으면 5바이트짜리 빈 파일이 남았음.
- **F8** `Copy-Path` 도우미: 클립보드 복사가 실패해도 경고와 경로만 보여 주고 계속 (get_rom·check_rom·run_lapiswitch) — `Set-Clipboard` 예외가 끝난 압축 풀기를 실패로 만들거나 '시작' 입력 뒤 실행을 멈출 수 있었음.
- **F9** `Test-RomImage` 지문: 모든 지문을 보고 incremental이 `숫자.숫자.6자리+글자`인 것을 우선(없으면 첫 번째), PRC·다른 모델 거부 기준은 그대로 — 같은 이미지에 `/47:user/release-keys` 지문도 있어서 순서가 다른 롬이면 리전이 "알 수 없음"이 되어 사전 점검에서 막혔을 것.
- **F10** `run_lapiswitch`·`check_rom`: 찾은 폴더를 차례로 검사해 처음 통과한 폴더를 씀 — 사전 점검은 "처음 통과한 폴더", 실행·검사는 "첫 번째 폴더"를 써서 서로 다른 폴더를 가리킬 수 있었음.
- **F11** `preflight`: `adb start-server` 호출 제거 (`adb devices`가 서버를 스스로 켬) — 문서에 적힌 adb 명령 목록(devices·getprop·dumpsys battery·kill-server)과 실제가 달랐음.
- **F12** `preflight` 배터리 "읽지 못함" 문구를 70%로 — 게이트는 70% 미만을 주의로 보고 매뉴얼도 70%인데 문구만 60%였음.
- **F13** `START_HERE.html`: Qualcomm 드라이버 안내, 7-Zip 받는 곳, 3_CHECK_ROM 설명을 실제 동작에 맞추고 롬 실측 값과 v3 변경 이력을 추가 — 문서가 스크립트 동작과 달랐음.
- **F14** `HANDOFF.md`: 검증 결과표, 이 수정 기록, Qualcomm/pnputil 열린 질문 추가 — 다음 세션이 결과와 이유를 바로 알 수 있게.
- **F15** `AI_GUIDE.md`·`README.txt`·스크립트 머리말·.bat: 버전 표기 v3 — 새 버전을 구분하려고. (AI_GUIDE의 adb 명령 목록은 F11 뒤에 사실과 맞아서 그대로 둠)
- **F16** `AI_GUIDE.md` 52줄(사람에게 넘기기 5번): "앱의 설치 버튼" 대신 "lapiSwitch를 닫고 `1_SETUP_PC.bat` 다시 실행(Qualcomm 드라이버 예비 설치 포함) → PC 재부팅 → 4번부터 다시" — F3과 같은 막다른 안내였음(앱 버튼도 같은 exe라 실패).
- **P1** `Test-RomImage`: 지문 중 하나라도 incremental이 `C`로 끝나거나 `_PRC`/`_CN`을 담으면 순서와 관계없이 PRC로 보고 멈춤 — F9의 "알맞은 지문 우선" 때문에 PRC 지문이 먼저 있고 `…260828W`가 뒤에 있는 이미지가 ROW로 통과할 수 있었음(v2는 멈췄음). `47` 다음 `W` → ROW 장점은 유지.
- **S1** `get_rom`: 이미 있는 `.part`가 손상(bad/oversize)이면 curl을 돌리지 않고 바로 손상 안내 — 나머지를 몇 GB 더 받은 뒤에야 손상을 알렸음.
- **S2** `setup_pc` 1단계: "원래 서명이 없습니다" 안내는 `NotSigned`일 때만, 그 밖의 Valid가 아닌 상태(HashMismatch 등)는 설치하지 않고 멈춤 — 변조·손상된 설치 파일을 관리자 권한으로 실행할 수 있었음.
- **S3** `status`: Qualcomm 드라이버를 필수 항목에 넣고(Google USB 드라이버만 선택), 안내 문구를 "1_SETUP_PC.bat 다시 실행 → 재부팅"으로 — 드라이버 없이도 "PC 쪽 준비 완료"로 나왔는데 사전 점검에서는 [중단]이었음.
- **S4** `diagnose`: 9008 장치 드라이버 문제일 때 "그래도 같으면 장치 관리자 → 드라이버 업데이트 → 자동 검색 → PC 재부팅" 안내 추가 — 1_SETUP_PC 다시 실행 뒤에도 안 붙을 때 다음 행동이 없었음.

---

## 3. 실기기 최종 검증 프로토콜 (벽돌 방지)

원칙:
- **되돌릴 수 없는 단계 앞에는 관문이 있다.** 관문을 하나라도 통과하지 못하면 멈추고 원인을 해결한다. 우회하지 않는다.
- 태블릿에 쓰는 버튼은 사람만 누른다. AI는 화면을 읽고 판단을 돕는다.
- lapiSwitch의 1~2단계(파일 검사, 기기·슬롯 확인)는 읽기만 한다. 3단계(원본 백업)부터 EDL에 들어간다.

### 관문 0 · 도착 직후 (태블릿에 아무것도 안 함)

- [ ] 시스템 업데이트를 받지 않았다. 자동 업데이트를 껐다.
- [ ] 설정의 모델 `TB522FU`, 빌드 번호(`_ST_` 날짜 ≤ 261026)를 사진으로 남겼다.
- [ ] 며칠 정상 사용으로 하드웨어 이상(화면, 충전, USB 포트)이 없음을 확인했다. 초기 불량 기기로 작업하지 않는다.
- [ ] DRM Info의 Widevine 레벨과 System ID를 사진으로 남겼다(작업 전 기준값).

### 관문 1 · PC 준비 (2절 1~9 통과)

- [ ] `0_STATUS.bat`에서 필수 항목이 모두 OK다.
- [ ] Qualcomm 드라이버와 Google USB 드라이버(비상용)가 준비됐다.
- [ ] PC를 재부팅했다. Windows 업데이트를 7일 일시 중지했다.
- [ ] 노트북이면 충전기를 연결했다. 데스크톱이면 정전 위험이 없는 시간대를 골랐다.

### 관문 2 · 연결 확인 (아직 쓰기 없음)

- [ ] USB 디버깅을 켜고 PC 본체 포트에 직접 연결했다(허브 금지). 데이터 케이블이다.
- [ ] `scripts\preflight.ps1`에 [중단]이 0개다. 기록 파일을 보관했다.
- [ ] 장치 관리자에서 ADB 장치에 느낌표가 없다(`5_DIAGNOSE.bat`).
- [ ] lapiSwitch 기기 화면에 TB522FU / ADB / 드라이버 정상이 나온다.

### 관문 3 · 펌웨어 검사 화면 (아직 쓰기 없음)

- [ ] 펌웨어 플래싱 → 폴더 선택 후 검사 결과가 TB522FU / ROW / Lenovo다.
- [ ] 롤백 값이 `boot 1749081600`, `vbmeta_system 1785888000`이다(047 기준). 다르면 멈추고 롬을 확인한다.
- [ ] KR / 롤백 초기화 / 사용자 데이터 초기화 / 백업 위치 여유 공간을 확인했다.
- [ ] 비상 카드(START_HERE.html)를 다른 기기(폰)에 열어 뒀다.

→ 여기까지 모두 체크한 뒤에만 사람이 **플래싱 시작**을 누른다.

### 진행 중 감시 (사람 + AI)

| 단계 | 정상 | 즉시 행동 기준 |
|---|---|---|
| 3 원본 백업 (EDL) | 태블릿 화면 꺼짐, 앱 진행 | EDL 대기 45초 넘음 → `5_DIAGNOSE`로 9008 드라이버 확인. **이 시점은 아직 파티션 쓰기 전** |
| 5 TWRP 연결 | TWRP 화면, 수십 초 안에 연결 | 60초 넘음 → `5_DIAGNOSE` → ADB 장치 느낌표면 비상 카드의 "ADB 드라이버 수동 연결". 3분 안에 끝낸다 |
| 7 EDL 연결 | 화면 꺼짐 | 3단계와 같다 |
| 9 펌웨어 설치 | 진행률 상승 | 아무것도 하지 않는다 |
| 오류·3분 초과 | — | 케이블을 그대로 두고 화면을 촬영한다. 앱의 **이어하기** → 안 되면 **원본 복구**. 다른 도구(QFIL, edl-ng, fastboot)는 쓰지 않는다 |

각 단계의 시작 시각과 걸린 시간을 기록한다(매뉴얼의 시간 추정 보정용).

### 완료 후

- [ ] 첫 부팅 후 설정에 Yoga Tab Plus Gen 2 / TB522FU, ROW 빌드가 나온다.
- [ ] Wi-Fi(5GHz 포함), 블루투스, 소리, 카메라, Play 스토어가 정상이다.
- [ ] DRM Info의 Widevine 레벨과 System ID를 작업 전과 비교했다. 넷플릭스 재생 사양을 기록했다.
- [ ] `C:\Y900\records\lapiSwitch_data_*` 복사본이 생겼다. USB나 클라우드에 한 부 더 보관했다.
- [ ] OTA 업데이트가 표시되는지 확인했다. 설치는 결과를 기록한 뒤 별도로 판단한다.

결과를 반영해 매뉴얼 v4를 만든다. 실제 스크린샷을 넣되 시리얼·IMEI는 가린다. 시간 추정과 "미검증" 표시를 정리한다.

---

## 4. 열린 질문

- Y900 TWRP의 USB VID/PID와 Windows WinUSB 자동 연결 여부. 검증 때 `5_DIAGNOSE` 기록으로 확인한다.
- Y900 EDL 수동 진입 버튼 조합. 다른 레노버 기종은 "전원 끄고 볼륨 업 + 가로 USB-C"였다. 미확인이며, 리허설은 사용자가 판단한다.
- Y900 국가 코드 확인용 코드(`####6020#` Y700, `####5993#` 프로GT).
- 디시 무한 부팅 사례의 정확한 복구 절차(misc 정리, `set-bootable-part 2`). 공개 가이드는 없다.
- 디시 "y900 글롬 완료 근데 L3" 사례의 원인. 폰(S23U)도 L3였고, 폰만 넷플릭스 재설치로 해결됐다.
- **Qualcomm 드라이버 설치 (pnputil `/force`).** Qualcomm 설치 프로그램(release-win-v1.00.95.6, `qcom_usb_kernel_drivers_x64.exe`)은 `C:\Program Files\Qualcomm\Qualcomm USB Drivers`에 파일을 푼 뒤 `qdinstall.exe -i`가 `pnputil /add-driver "…\*.inf" /subdirs /install /force`를 부른다. 이 PC(Windows 11 빌드 26300)의 pnputil은 `/force`를 모르는 옵션으로 보고 사용법만 출력하고 종료 코드 1로 끝난다(`C:\ProgramData\Qualcomm\QUD\kernel_drivers_install_log_20261204_100541.txt`). lapiSwitch의 드라이버 설치 버튼도 같은 exe를 인자 없이 관리자 권한으로 실행하므로 같은 빌드에서는 같은 이유로 실패할 것으로 본다. 예비 방법(카탈로그 서명 확인 → `pnputil /add-driver qcwdfser.inf /install`)은 `1_SETUP_PC`에 넣었고, 이 PC(빌드 26300)에서 성공했다(종료 코드 0, `Test-QcomDriver` = true). 실제 9008 장치에 이 드라이버가 붙는지는 아직 실기기에서 확인해야 한다. Qualcomm 쪽 수정 릴리스가 나오면 다시 본다.
