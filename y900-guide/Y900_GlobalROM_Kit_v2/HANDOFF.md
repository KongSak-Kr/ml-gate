# 인수인계 · 클라우드 세션 → 로컬(Windows) 세션

작성: 2026-12-04 · 키트 v2 · 저장소 `KongSak-Kr/ml-gate` 브랜치 `ccr-e8eb0a40-hungku`, 경로 `y900-guide/`

로컬 세션(사용자 Windows PC의 Claude Code)이 이어서 완성할 일과, 실기기 검증을 벽돌 없이 하기 위한 절차를 적었다.
작업 규칙은 `AI_GUIDE.md`를 따른다. **태블릿에 쓰는 작업은 로컬 세션도 하지 않는다. 버튼은 사람이 누른다.**

---

## 1. 지금까지 된 것

| 파일 | 내용 |
|---|---|
| `START_HERE.html` | 따라하기 8단계 + 상세보기 + 비상 카드 (= `../Y900_TB522FU_Global_ROM_Manual_v2.html`) |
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
- **Lenovo HT102605:** Software Fix는 중국 본토 판매 태블릿을 지원하지 않는다.
- **넷플릭스 L3:** 중국롬에서도 DRM Info는 L1인데 넷플릭스 앱은 L3라는 Reddit 기기 보유자 증언이 있다. 넷플릭스 인증 목록에 없어서라는 추정이다.

---

## 2. 검증 안 된 것 (기기 오기 전에 로컬 세션이 할 일)

클라우드 환경에서는 Windows/PowerShell을 실행할 수 없었고, 문법 검사 도구 설치도 정책에 막혔다. 괄호 짝 검사만 통과했다.

| # | 할 일 | 통과 기준 |
|---|---|---|
| 1 | 모든 `.ps1` 문법 검사 (Windows PowerShell 5.1) | `[System.Management.Automation.Language.Parser]::ParseFile()` 오류 0개. 한글 출력 정상 (UTF-8 BOM 저장) |
| 2 | `0_STATUS.bat` | 표가 나오고 종료 코드 0/2 |
| 3 | `1_SETUP_PC.bat` 실제 실행 | 7단계 모두 OK. 다시 실행하면 전부 "이미 …". `BUILD COMPLETE`, `Test-LapiBuilt` = true |
| 4 | 빌드한 lapiSwitch 실행 | TB522FU가 "덤프만 지원"으로 안 나오는지 (가능하면 `lapiSwitch.exe --demo`) |
| 5 | `2_GET_ROM.bat` | 드라이브 직접 다운로드 동작 여부, 이어받기, 실패 시 브라우저 안내. 받은 RAR의 **SHA-256과 크기를 기록해 `common.ps1`과 매뉴얼에 추가** |
| 6 | 롬 검사 | 빌드 지문 정규식이 실제 vbmeta_system에서 ROW를 읽는지. super 조각 수 기록 |
| 7 | `preflight.ps1` (태블릿 없이) | 태블릿 항목이 [중단]으로 나오고 PC 항목은 정상 판정. 기록 파일 생성 |
| 8 | `diagnose.ps1` | 기기 없을 때 안내 문구 출력 |
| 9 | `5_DIAGNOSE`·잠들기 방지 | `powercfg /requests`에서 실행 중 SYSTEM/DISPLAY 요청이 보이는지 |

수정할 때마다 키트와 매뉴얼 버전을 올린다(v2 → v3). 이미 전달한 파일은 덮어쓰지 않는다.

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

결과를 반영해 매뉴얼 v3를 만든다. 실제 스크린샷을 넣되 시리얼·IMEI는 가린다. 시간 추정과 "미검증" 표시를 정리한다.

---

## 4. 열린 질문

- Y900 TWRP의 USB VID/PID와 Windows WinUSB 자동 연결 여부. 검증 때 `5_DIAGNOSE` 기록으로 확인한다.
- Y900 EDL 수동 진입 버튼 조합. 다른 레노버 기종은 "전원 끄고 볼륨 업 + 가로 USB-C"였다. 미확인이며, 리허설은 사용자가 판단한다.
- Y900 국가 코드 확인용 코드(`####6020#` Y700, `####5993#` 프로GT).
- 디시 무한 부팅 사례의 정확한 복구 절차(misc 정리, `set-bootable-part 2`). 공개 가이드는 없다.
- 디시 "y900 글롬 완료 근데 L3" 사례의 원인. 폰(S23U)도 L3였고, 폰만 넷플릭스 재설치로 해결됐다.
