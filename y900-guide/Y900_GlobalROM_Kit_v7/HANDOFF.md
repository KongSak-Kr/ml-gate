# 인수인계 · 키트 v7 (lapiSwitch d836a89 · 기본 경로 = 잠긴 부트로더)

작성: 2026-12-04 (v4) · 갱신: 2026-12-16 (v5) · 2026-12-17 (v6) · 2026-12-17 (v7 · 실제 전환 결과) · 저장소 `KongSak-Kr/ml-gate` 브랜치 `ccr-e8eb0a40-hungku`, 경로 `y900-guide/`

로컬 세션(사용자 Windows PC의 Claude Code)이 이어서 완성할 일과, 실기기 검증을 벽돌 없이 하기 위한 절차를 적었다.
작업 규칙은 `AI_GUIDE.md`를 따른다. **태블릿에 쓰는 작업은 로컬 세션도 하지 않는다. 버튼은 사람이 누른다.**

---

## 1. 지금까지 된 것

| 파일 | 내용 |
|---|---|
| `START_HERE.html` | 따라하기 9단계(v6: 6단계 "무결성 기준값 확인" 추가) + 상세보기 + 비상 카드 (= `../Y900_TB522FU_Global_ROM_Manual_v7.html`) |
| `1_SETUP_PC.bat` → `scripts/setup_pc.ps1` | 7-Zip, VS Build Tools(C++), Rust, lapiSwitch 1줄 수정 빌드, adb, Google USB 드라이버(저장소 추가만), Qualcomm 드라이버 |
| `2_GET_ROM.bat` → `get_rom.ps1` | 구글 드라이브 047 RAR 다운로드(이어받기), 7-Zip 테스트·풀기, 롬 검사, 경로 클립보드 복사 |
| `3_CHECK_ROM.bat` → `check_rom.ps1` | 롬 폴더 검사 (필수 파일, zst, vbmeta_system 빌드 지문의 모델·리전) |
| `4_RUN_LAPISWITCH.bat` → `run_lapiswitch.ps1` | 사전 점검 게이트 → (v6) 무결성 결과 입력·기록(`integrity_history.txt`, 사람이 답함 · `-Auto`에서는 묻지 않음) → '시작' 입력 → lapiSwitch 실행 → 잠들기 방지 → 종료 후 백업 복사 |
| `scripts/preflight.ps1` | 읽기 전용 사전 점검 15항목 (adb: devices / getprop / dumpsys battery / kill-server만). v4: 활성 슬롯 `_a`가 아니면 [중단]. v6: 설치 대기 업데이트 표시면 [중단], 보안 패치 날짜는 [참고](집계 제외) |
| `5_DIAGNOSE.bat` → `diagnose.ps1` | 장치 관리자 읽기로 태블릿 모드(EDL 9008 / CrashDump 900E / Fastboot / ADB)와 드라이버 상태 표시 |
| `6_CHECK_BACKUP.bat` → `check_backup.ps1` (v4) | 읽기 전용 백업 검사: 최근 lapiSwitch 백업의 `oemowninfo.img` 국가 코드 칸(→ KR 선택 가능 / '유지' 권장), `DeviceInfo.bin` 리전·표시값, 활성 슬롯, manifest, 국가 칸 위치(백업 기록 vs 롬 `gpt_main0.bin`). 종료 코드 0/2 |
| `0_STATUS.bat` → `status.ps1` | 준비 상태 표 |
| `START.bat` → `scripts/oneclick.ps1` (v7) | 원클릭 안내 창. 아래 스크립트들을 이어서 실행 |
| `files/lapiSwitch-prefill.json` · `.patch` (v7) | 자동 입력 패치(적용용 · 읽기용) |
| `AI_GUIDE.md` (+ CLAUDE/AGENTS/GEMINI.md) | AI 허용·금지·멈춤 지점 |
| `files/lapiSwitch-d836a89-source.zip` | 원본 소스 (GPL-3.0, 커밋 d836a89). SHA-256 `E32E5330…FBAEB087` |

### 근거로 확인한 사실

- **lapiSwitch 소스 (코드 직접 확인)**
  - TB522FU 쓰기는 `deviceinfo_write = false` 한 줄로 막혀 있다.
  - TWRP의 device 값은 커밋 a28c499부터 모델명 `TB522FU`로 인식한다. codename 수정은 필요 없다.
  - 펌웨어 검사: vbmeta_system 서명키(Lenovo 키·testkey만), 모델, vendor_boot 리전 = 빌드 지문 리전, 로더, 필수 이미지.
  - 버전 상한: PRC `261125C`, ROW `261020W` (d836a89 기준. aef3b81은 PRC `261026C`였고 커밋 853df75·c1549e7에서 올라감).
  - 흐름은 10단계다. TWRP와 EDL 연결은 각각 최대 3분 기다린다.
  - **ADB는 adb.exe 없이 libusb(adb_client)로 직접 붙는다.** Windows가 TWRP의 ADB 인터페이스에 WinUSB를 연결하지 못하면 TWRP를 못 찾고 3분 뒤 멈춘다. 디시 실패 사례(#25160, 아래)의 원인 후보 중 하나다(미확정).
  - (사실, v4 조사) **덤프도 쓴다.** "DeviceInfo 덤프"도 TWRP 전에 LUN4 primary GPT(vbmeta_a/vbmeta/활성 pvmfw 항목 제거), `recovery_<slot>`에 TWRP, misc에 "boot-recovery"를 쓰고(recovery_flow.rs 약 417-491줄) 끝나면 원래대로 되돌린다. TWRP 시간 초과 때는 아무것도 되돌리지 않고 misc가 boot-recovery로 남는다. 펌웨어 플래싱도 같은 단계에서 똑같이 준비하므로, 덤프 리허설이 새로운 종류의 위험을 만들지는 않고, 실패해도 DeviceInfo가 아직 PRC인 가장 되돌리기 쉬운 상태에서 멈춘다.
  - (사실) gpt.rs 295-313줄은 활성 슬롯과 관계없이 `vbmeta_a`를 지우고 `vbmeta_b`는 남긴다. 다른 슬롯 관련 쓰기는 모두 활성 슬롯을 따른다. 전체 플래싱 뒤에는 UFS boot LUN 1(슬롯 a)로 설정하지만 GPT의 슬롯 비트는 바꾸지 않는다(edl.rs 1579-1588줄). (추론, 검토자 "부분 지지", 확신 중간) 활성 슬롯이 `_b`인 기기에서는 TWRP 부팅 우회가 적용되지 않아 TWRP 부팅에 실패할 수 있다(어느 쪽도 검증 안 됨). → v4 사전 점검 슬롯 게이트.
  - (사실) 국가를 고르면 oemowninfo 칸 형식 검사는 **펌웨어를 다 쓴 뒤에** 한다(recovery_flow.rs 1368-1377줄 → workflow/oemowninfo.rs 88줄 → country/oemowninfo.rs 21-44줄 `detect`). 형식이 다르면 set-bootable·재부팅 전에 오류로 멈추고, "이어하기"는 다시 플래싱한 뒤 또 실패한다(반복). "유지"는 이 단계를 통째로 건너뛴다(국가는 CN으로 남음 · Wi-Fi/지역 불편 가능, 벽돌 아님). 3단계 백업(덤프 실행 때도)에 `Partition\oemowninfo.img`가 들어가고, 덤프는 `DeviceInfo.bin`과 `info.json`("slot" 포함)을 저장한다. → v4 `6_CHECK_BACKUP`.
  - (사실) 국가 칸 형식 검사 전에, 펌웨어를 쓴 뒤 기기 GPT에서 읽은 oemowninfo 위치(이름·LUN·시작 섹터·섹터 수, `storage::Partition` 전체 비교)가 백업 기록(`manifest.json`의 `files[].partition`)과 같은지 보고 다르면 멈춘다(workflow/oemowninfo.rs 58-76줄). 추천 047 롬의 `gpt_main0.bin`(LUN0에 쓰임)에서 oemowninfo는 시작 LBA 902, 256섹터(섹터 4096바이트, gpt.rs 11줄)다 — 이 PC에서 롬 파일을 읽어 확인. → `6_CHECK_BACKUP`이 이 위치도 비교한다.
  - (사실, 이 롬 + aef3b81 한정. d836a89도 core·vendor 코드가 같아 그대로 적용) 펌웨어 설치는 oemowninfo를 쓰지 않는다. 자세한 근거는 4절 R9 줄.
  - (사실) FirmwareWriting이 시작되면 "원본 복구"는 영구히 거절된다. 중국판 시스템 이미지는 백업하지 않는다. 그 뒤로는 앞으로(ROW 다시 쓰기)만 가능하다. 900E/CrashDump에서는 앱이 할 수 있는 일이 없다(9008만 연다). TB522FU의 수동 9008 진입은 문서가 없다. 형제 기종(TB321FU/TB322FU) 사용자 보고: 완전히 끈 상태에서 볼륨 업을 누른 채 긴 쪽 USB-C 포트에 PC 케이블 연결 — TB522FU에서는 미검증.
- **lapiSwitch 업스트림 변경 (v5, 2026-12-16 git clone·diff로 직접 확인):** `aef3b81`(v0.1.0-pre.2) 이후 main 커밋 5개, 새 태그·릴리스 없음. 키트 v5는 `d836a89`(2026-12-14)를 쓴다.
  - `853df75`·`c1549e7`: TB522FU PRC 설치 상한 → `261103C` → `261125C`. ROW 상한은 `261020W` 그대로.
  - `4584707`: lapiSwitch가 작업 중에도 3초마다 USB 장치 목록을 읽던 동작을 멈춘다(작업 중에는 장치 카드 갱신 안 함). 커밋 설명: 일부 PC에서 이 동작 때문에 EDL 전송이 "Error sending data"로 끊겼다. 재현 조건은 공개되지 않았다(단일 출처: 개발자 커밋 메시지).
  - `7b85471`: EDL 로더 직접 고르기 창의 확장자(`.melf/.elf/.mbn` → `.melf/.xml/.x`). 펌웨어 플래싱은 롬 폴더의 로더를 자동으로 쓰지만, **"DeviceInfo 덤프"(리허설)와 "원본 복구"는 사람이 로더를 고른다.** 추천 롬 image 폴더에서는 이제 `xbl_s.melf`, `xbl_s_devprg_ns.melf`와 `.x` 15개가 보이며, 고른 파일은 검사 없이 Sahara로 보내진다(app.rs 1329-1332줄). 정답은 device.toml의 `loader`와 같은 `xbl_s_devprg_ns.melf`다(검토자 지적, 코드 확인).
  - `d836a89`: 9단계(펌웨어) 진행률이 펌웨어 바이트만 센다. 이전에는 9단계 시작 직후 전체 진행률이 99%로 보이고 멈춘 듯 보일 수 있었다.
  - 바뀌지 않은 것: `crates/lapiswitch-core/src`(device_version.rs의 테스트 값만 바뀜), `vendor/`, `devices/TB522FU/deviceinfo.toml`, TWRP 설정. 그래서 이 절의 줄 번호·사실과 `check_backup` 규칙은 d836a89에서도 그대로다. `deviceinfo_write = false`와 README "실기기 미검증"도 그대로다(개발자가 TB522FU를 실기기에서 다시 시험했다는 표시 없음). GUI 변경분은 키트가 실기기에서 검증하지 않았다.
- **LTBox (사실):** 다른 도구 LTBox는 TB522FU를 지원하지 않는다(LTBox 이슈 #120, 2026-11-07 wontfix).
- **lapiSwitch 표시 (사실):** README.ko.md 53줄은 TB522FU를 "실기기 미검증"으로, `devices/TB522FU/device.toml` 주석은 "Dump only until its writes are validated"로 적는다.
- **개발자 답변 (이슈 #1, 사실):** TB522FU 쓰기는 실기기 테스트에 성공했다. 공식 비활성화는 개인 판단이다. 사용자는 부트루프·소프트 브릭을 스스로 복구할 수 있어야 한다고 경고했다.
- **성공 보고 (이슈 #2, null-dev, 2026-11-02, 사실):** 공개된 절차가 있는 유일한 성공 사례이고, **먼저 부트로더를 언락**했다(XDA 가이드의 `fastboot oem unlock-go`까지). 그다음 "Dump DeviceInfo" 시험 → 롤백 인덱스 "Reset"으로 플래싱 → **다시 잠금**. OTA 2회 정상, 키보드 백라이트 색 변경 불가, 국가 코드가 틀리면 Wi-Fi 문제가 생길 수 있다고 언급. (v3까지의 요약은 언락을 빠뜨렸다.)
- **잠긴 부트로더 성공 주장 (사실: 주장이 있다는 것까지만):**
  - 한국 성공 주장(원문 미확인) (1대): 2.5.10.028(260924) → ROW 18.5.11.047, KR, 롤백 초기화, 언락 없음. **원문은 이번 세션에서 다시 확인하지 못했다.**
  - fmkorea.com/best/10509493775: 글쓴이가 "부트로더 언락 없이 설치"라고 적었지만 도구·방법은 밝히지 않았다.
  - (v7 정정) 잠긴 TB522FU + lapiSwitch 사례는 있다: 디시 #25949, 그리고 이 키트의 전환 1대(2절 "v7 커뮤니티 원문 확인"·"v7 실제 전환 결과"). v6까지는 찾지 못했다고 적었다. XDA 스레드 4799717 #24(nguyenlucky)의 "잠긴 부트로더로 ROW 완전 전환 + OTA가 가능해 보인다"는 도구에 대한 말이지 본인 보고가 아니다.
- **실패 사례 (디시 andtabcus #25160, 2026-11-22, 사실):** **공식 빌드**(쓰기 꺼짐)로 **"DeviceInfo 덤프"만** 했고 펌웨어는 2.0.12.015. TWRP 대기 180초 초과 → 레노버 로고 ↔ CrashDump 반복. AI 도움으로 **데이터 손실 없이 복구**(전문가 수준의 명령이 필요했음): 백업의 misc(boot-recovery) 복원 → 그래도 실패 → Fastboot로 돌아가 로그에서 "UFS boot LUN 1 vs active slot B mismatch" 확인 → `set-bootable-part 2`(lapiSwitch 명령 아님)로 해결. 태블릿을 PC에 연결 가능한 모드로 어떻게 만들었는지는 적혀 있지 않다. 원인은 미확정, 부트로더 상태도 적혀 있지 않다.
- **롬:** XDA 7번 댓글의 구글 드라이브. `…18.5.11.047_ST_260828.rar`, 9.4G (사용자 캡처로 확인).
  - 실측 (2026-12-04, 이 PC에서 받은 파일): 크기 10,080,773,677바이트, SHA-256 `E4626DBF50DA1FC8CFB65688055801B91FCB3489925DC3FAAA81822773E63F5F`, 7-Zip 테스트 통과. 풀면 16.9GB · 파일 129개 · super 조각 8개. vbmeta_system 빌드 지문 `qti/TB522FU/TB522FU:17/CQ2A.260712.001-CP2A.260605.016/11.047.260828W:user/release-keys` (같은 이미지 안에 끝이 `/47:user/release-keys`인 지문도 있음). 롤백 인덱스 boot 1749081600, vbmeta_system 1785888000 (관문 3과 같음). `common.ps1`의 `$RomSize`·`$RomSha256`에 넣음.
- **Lenovo HT102605:** Software Fix는 중국 본토 판매 태블릿을 지원하지 않는다. 사용자 보고로는 Software Fix/RSA가 "Tablets sold in Chinese mainland is not supported"를 띄운다. 중국 내수판은 보통 해외 보증이 없다.
- **기종 이름 정정 (사실):** TB520FU는 Yoga Tab Plus(코드명 lapis)다(`devices/TB520FU/device.toml` codename = "lapis"). Y700이 아니다. 키트 v3 문서에서는 이 오기를 찾지 못했다.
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

- v4 실행 결과 (태블릿 없이, 2026-12-04, 1차 검토 전 v4 기준):
  - `1_SETUP_PC.bat`: 7단계 모두 "이미 …", 종료 코드 0.
  - `0_STATUS.bat`: 모든 필수 항목 OK, "lapiSwitch 백업 (참고) 아직 없음", 종료 코드 0.
  - `6_CHECK_BACKUP.bat` (백업 없음): [문제] 백업 없음, 국가 '유지' 권장, 종료 코드 2.
  - `3_CHECK_ROM.bat`·`5_DIAGNOSE.bat`: 종료 코드 0.
  - `4_RUN_LAPISWITCH.bat`: 사전 점검의 [중단]은 "태블릿 연결" 하나뿐, 종료 코드 2.
  - 슬롯 게이트는 태블릿 없이는 닿지 않는다. 검토자가 가짜 adb로 시험: `_a`(뒤에 CR/LF/공백이 붙어도)일 때만 통과, `_b`·빈 값·`_A`·`a`·읽기 실패·stderr와 `_a`가 섞인 출력은 모두 [중단].

- v5 실행 결과 (태블릿 없이, 2026-12-16, `C:\Y900Kit` = v5):
  - `.ps1` 9개 `ParseFile` 오류 0, UTF-8 BOM·CRLF 유지.
  - `1_SETUP_PC`: 동봉 ZIP SHA-256 일치 → toml 1줄 수정(해시 일치) → v4 빌드를 `C:\Y900\lapi_old_20261216_155513`로 보관 → `cargo build --release --locked` 3분 45초 성공, 종료 코드 0. 다시 실행하면 7단계 모두 "이미 …", 종료 코드 0.
  - 빌드 산출 `devices.rs`: TB522FU `deviceinfo_write: true`, PRC `max: Some((20261125, "2026-11-25 (10.107.261125C)"))`, ROW `20261020`, TWRP·국가(oemowninfo 0xE4, 32바이트) 값은 v4와 같음.
  - `cargo test --workspace --no-fail-fast`: 실패 3개 — `recovery_fake.rs:2397` `a_dump_only_device_refuses_writes_after_reading`, `lapiswitch-devices/src/lib.rs:246` `both_tablets_run_the_workflow_with_their_own_methods`, `app.rs:3003` `a_dump_only_device_opens_only_the_dump_and_the_dump_needs_its_choices`. 셋 다 "TB522FU는 덤프만"을 단언하는 테스트라 1줄 수정의 예상 결과. 같은 명령을 v4 빌드(aef3b81 + 1줄 수정)에서도 돌려 **같은 3개**가 실패함을 확인(GUI 테스트는 v4 98개 → v5 100개 통과). **정정:** 2절 4번의 "단언 1개(lib.rs:246)만 실패"는 cargo가 첫 실패에서 멈춘 상태의 기록이었다.
  - `lapiSwitch.exe --demo`: 실행·화면 정상("미리보기 · 기기에 연결하거나 파일을 변경하지 않습니다", 메뉴 5개). 데모 기기는 TB520FU라 TB522FU 화면은 못 봄.
  - `0_STATUS`: 필수 항목 모두 OK, 종료 코드 0. `3_CHECK_ROM`·`5_DIAGNOSE`: 0. `6_CHECK_BACKUP`(백업 없음): 2, 국가 '유지' 권장.
  - `4_RUN_LAPISWITCH`: 이 PC에 안드로이드 에뮬레이터(`sdk_gphone64_x86_64`)가 켜져 있어 adb 1대로 잡혔고, 모델·활성 슬롯(읽지 못함)·현재 롬 3개 [중단], 종료 코드 2, lapiSwitch 열리지 않음 — TB522FU가 아닌 실제 기기로 관문이 막히는 것을 확인. 충돌 프로그램 목록에 에뮬레이터가 없던 점은 W9로 보강.
  - Fable 5.2(High) 교차검증: 해시·커밋·ZIP(= `git archive d836a89`, 318항목)·줄 번호 참조 모두 일치, 심각 0 · 중간 3 · 사소 7 → W8~W14로 반영.

### v6 조사 결과 (로컬 세션 · 2026-12-17 · 1절의 클라우드 확인 사실이 아님)

이 PC의 로컬 세션에서 확인하거나 전해 들은 내용이다. 줄마다 근거 수준을 적었다. 1절의 사실과 모순되는 것은 찾지 못했다(추가만 있음).

- **(사실 · 이 PC의 롬 파일)** 추천 047 롬 image 폴더의 AVB 속성: `com.android.build.boot.security_patch` = 2025-06-05 (`boot.img` footer), `com.android.build.vendor.security_patch` = 2025-06-05 (`vbmeta.img`), system·system_ext·product·init_boot = 2026-08-05. 주 세션이 확인했다. 확인 방법: Git Bash에서 `grep -aoE "com\.android\.build\.[a-z_]+\.(security_patch|os_version|fingerprint)..."`로 `vbmeta.img`·`vbmeta_system.img`·`boot.img`·`vendor_boot.img`·`init_boot.img`의 AVB 속성 문자열을 읽음(파일은 읽기만 함). `boot.img` 헤더(v4)의 os_version 칸은 0이라 쓰지 않았다. 교차 확인(계산): 관문 3의 롤백 값 `boot 1749081600` = 2025-06-05 00:00 UTC, `vbmeta_system 1785888000` = 2026-08-05 00:00 UTC로 위 날짜와 같다.
- **(외부 문서 · 주 세션 요약)** 구글은 Android 13 이상에서 `MEETS_STRONG_INTEGRITY`에 vendor를 포함한 모든 파티션의 보안 업데이트가 최근 1년 이내일 것을 요구한다(Android 개발자 블로그 2024-12, 2025-05 전체 적용, Play Integrity 안내). 문서 작업 세션은 원문을 다시 열어 보지 않았다. → 047에서는 전환과 상관없이 Strong ✗가 예상된다(손상 아님).
- **(주장 · 미검증)** 디시 andtabcus #24388(2026-11-11): 글로벌 18.5.11.104와 내수 `TB522_ZUXOS_2.5.10.067`도 같은 이유로 Strong이 안 된다. 내수롬 값은 확인하지 않았다. 사전 점검의 [참고] "보안 패치 날짜"가 이 태블릿의 `ro.build.version.security_patch`·`ro.vendor.build.security_patch`를 기록하므로 도착 후 확인된다. 읽은 값(2026-12-17 사전 점검): system 2026-08-05 / vendor 2025-06-05 (빌드 15.026.260825C).
- **(주장 · 미검증)** 디시 andtabcus #26568(2026-12-16, "Y900 13 (TB522FU) Keybox 관련 주의사항"): 글로벌 전환 뒤 Play 무결성 Basic/Device가 깨진 2건. ① lapiSwitch만 썼다고 함(이 키트와 같은 도구 · 부트로더 상태·빌드 등 세부 미확인) → 전환 뒤 무결성이 깨져 있었음. ② TWRP → EDL에서 벽돌 → QFIL `rawprogram_unsparse0.xml`로 복구, 이때 persist가 지워졌고 persist 백업을 되돌려도 무결성이 돌아오지 않음(쓴 도구는 전해 받은 요약에 없음). 원인 미확인. 글쓴이는 공장 출고 때부터 TEE가 잘못된 기기를 의심한다(Y700 TB323FU/TB324ZC에서 보고). 권고: 받자마자, 플래싱 전에 내수롬에서 앱 센터로 Play 스토어 설치 → Google 서비스 켜기 → "Play Integrity API Checker"로 Basic·Device 통과 확인. 댓글(미검증): Y900은 RKP만 쓴다, 프로비저닝 명령이 -10005로 실패한다. 사례 ②는 4절 R9와 같은 방향이다(lapiSwitch는 persist·oemowninfo 등을 쓰지 않는 `rawprogram_save_persist_unsparse0`을 고르고, `rawprogram_unsparse0`은 0으로 찬 oemowninfo를 쓴다).
- **(코드 확인 · d836a89, `C:\Y900\lapi`)** 전환 프리셋 `conversion_edits`는 DeviceInfo의 `region` 칸과, 기본값 `RollbackMode::Reset`일 때 롤백 인덱스 32개(0으로)만 바꾼다. 그 밖의 칸은 읽은 그대로 둔다(`crates/lapiswitch-core/src/deviceinfo.rs` 41-72줄). DeviceInfo는 TWRP에서 활성 슬롯의 keymaster TA를 통해 읽고 쓴다(`recovery_flow/native.rs` 288-330줄 부근).
- **(코드 확인)** DeviceInfo에는 KeyMint 키 보호와 관련된 `fdr_frs_uds_flag`·`frs_uds_cache_length`·`frs_uds_cache` 칸이 있고 모두 `class = "protected"`, `editable = false`다(`devices/TB522FU/deviceinfo.toml` 165-195줄, 설명은 `devices/text/ko.toml` 270-306줄). 전환 프리셋은 이 칸을 편집하지 않는다.
- **(코드 확인 · 실기기 미검증)** lapiSwitch는 EDL에서 GPT의 슬롯 플래그를 읽어, ADB가 알려 준 슬롯과 다르면 `core_gpt_slot_adb_mismatch` 오류로 멈춘다(`gpt.rs` 236-262줄, `prepare/native.rs` 172-197줄).
- **(AOSP 소스 확인 · ZUXOS 미검증)** 안드로이드 기본 update_engine은 A/B 업데이트 설치가 끝나면 `SetActiveBootSlot(대상 슬롯)` 뒤에 `ota.warm_reset`을 `1`로, `ota.other.vbmeta_digest`를 다른 슬롯의 값으로 쓴다(`payload_consumer/postinstall_runner_action.cc` 467-476줄, `aosp/hardware_android.cc` 78-82·273-279줄, main 2026-12-17). 이 상태에서는 `ro.boot.slot_suffix`가 여전히 `_a`이고 빌드도 옛것이라 v5 사전 점검은 통과하지만, 다음 부팅은 다른 슬롯이다. → v6 사전 점검의 새 [중단]. Lenovo 업데이트 프로그램이 같은 표시를 남기는지, adb shell에서 이 속성이 읽히는지는 모른다. "표시 없음"은 보장이 아니다.
- **(일반 지식 · 미확인)** boot 보안 패치는 표준 getprop 속성이 없다고 보고 읽지 않는다(키 증명서 안에만 있음).
- **(추론 · 미검증)** 구글 계정이 남은 채로 EDL 플래싱으로 지워지면 글로벌롬 첫 설정에서 초기화 보호(FRP)가 이전 계정을 요구할 수 있다. → 임시 계정을 쓰고 전환 전에 설정에서 삭제.
- **(모름)** DeviceInfo의 리전 변경·롤백 초기화가 키 증명·Play 무결성에 영향을 주는지. 사례 ①의 원인. 정상 Y900 13 내수롬이 Device를 통과하는지(디시 글의 전제).

### v6 실행 결과 (2026-12-17)

- 문서(START_HERE·AI_GUIDE·HANDOFF·README): CRLF 유지, BOM 상태 유지(README만 BOM), HTML 체크박스 9개·`data-step` 1~9·id `s1`~`s9`·localStorage 키 `y900kit_v6_steps` 확인.
- `.ps1` 9개 `ParseFile` 오류 0.
- 태블릿 없이 `-Auto`: status 0, check_rom 0, diagnose 0, preflight 2(태블릿 연결만 [중단]), run_lapiswitch 2, check_backup 2(백업 없음). 시험 기록은 지움.
- 가짜 adb(임시 폴더의 키트 사본에서 `$Adb`만 가짜 `adb.cmd`로 바꿈, 실제 키트·adb는 그대로) 9가지: 정상 0 / `ota.warm_reset=1` 2 / digest 64자리 2 / 짧은 digest 0 / `ota.warm_reset=0` 0 / 슬롯 `_b` 2(새 줄과 상관없이 슬롯 [중단] 유지) / 날짜가 엉터리(`xx`, `2025-13-45`) 0이고 "읽지 못함" / vendor 2026-11-05면 Strong 문구 없음 / 빌드 `261201C` 2(상한 [중단] 유지). 기록 파일에 SecurityPatch·VendorSecurityPatch·AndroidVersion·VbmetaDeviceState가 남음.
- 무결성 질문(가짜 adb로 사전 점검 통과 뒤, 입력을 파이프로 줌): `pass`·`통과` → 기록 후 '시작' 확인으로 넘어감(시험에서는 취소 → 2) / `fail`·`실패` → 2 / 빈 입력·`x` 다음 다른 입력 → "못함 - 취소" 2 / `못함` 다음 `기준값 없이 진행` → "못함 - 기준값 없이 진행" 기록 후 계속 / 띄어쓰기가 다른 문장 → 취소 2. 모든 경우 lapiSwitch 프로세스 0개.
- 검토 반영 뒤 재시험(같은 방법): 사전 점검 10가지 — 정상 0 / `ota.warm_reset=1` 2 / digest 64자리 2 / 짧은 digest 2("제대로 읽지 못함", X16) / `ota.warm_reset=0` 0 / `error: device offline` 2(X16) / 슬롯 `_b` 2 / 날짜 엉터리 0 / vendor 2026-11-05 0(boot 문구) / 빌드 `261201C` 2. 무결성 질문: 파이프 입력이면 질문 전에 2(기록 없음, X15). 리디렉션 검사만 뺀 시험용 사본으로 12가지 — `통과`·`pass` 기록 후 '시작' 확인으로 / `실패`·`fail` 2 / `실패!`·`x`·빈 입력 다음 예외 문장 → "알 수 없는 입력" 2 / `못함`·`skip` 다음 정확한 문장 → 기록 후 계속 / 앞 공백·뒤 공백·띄어쓰기 두 칸 → 취소 2. 모든 경우 lapiSwitch 프로세스 0개, 시험 기록은 지움.
- 2차 검증 반영(X22·X23) 뒤 재시험: 사전 점검 12가지 — 위 10가지 결과 그대로 + adb가 출력 없이 종료 코드 1 → 2("표시를 읽지 못했습니다") + 보이지 않는 문자(U+200B)만 있는 digest → 2. 무결성 질문: 파이프 입력이면 질문 전에 2, 종료 대기 없이 바로 끝남(기록 없음). 시험용 사본 15가지 — `통과`·`pass`만 통과 / `PASS`·` pass`·`통과 `는 "알 수 없는 입력" 2 / `실패`·`fail` 2 / `FAIL`·`실패!`·빈 입력 다음 예외 문장 → "알 수 없는 입력" 2 / `못함`·`skip` 다음 정확한 문장 → 계속 / `SKIP` 2 / 문장 앞 공백·두 칸 → 취소 2. 모든 경우 lapiSwitch 프로세스 0개, 시험 기록은 지움.
- 실기기: v6 작성 시점에는 없음 → 같은 날 1대 전환 성공(아래 "v7 실제 전환 결과").

### v7 실제 전환 결과 (2026-12-17 · 키트 v6으로 실행 · 1대)

**조건:** 내수 `15.026.260825C`(2.0.15.026, Android 16), 활성 슬롯 `_a`, 부트로더 잠김(verifiedbootstate green), 배터리 88%. PC는 AMD 미니PC(Windows 11 빌드 26300), C to C 케이블, 태블릿은 키보드 케이스를 붙인 채. DeviceInfo 덤프 리허설 없음. 국가 KR, 롤백 초기화. 임시 구글 계정은 기기 주인 결정으로 지우지 않음.

- **(사실 · lapiSwitch 기록)** 3단계 백업 21:08:10 → `S4_DONE` → `S5` 21:09:11 → `S6` 21:09:46 → `DONE` 21:10:56. `warnings` 빈 목록, 오류 줄 없음. 100% 표시된 쓰기 합계 약 15.9GB.
- **(사실)** TWRP ADB 연결은 자동으로 됨. 수동 드라이버 연결은 필요 없었다(전환 전에 `setup_pc`로 Google USB 드라이버를 저장소에 추가했고, Windows가 태블릿을 "Android ADB Interface"로 잡음).
- **(사실)** EDL(9008)은 COM 포트로 잡혔고 Qualcomm 커널 드라이버로 Sahara·Firehose가 동작함.
- **(사실)** `oemowninfo` 국가 칸은 `CNXX`, 형식·위치 정상(`check_backup` "KR 선택 가능", 3단계 백업 직후 실행). 펌웨어 설치 뒤 CN → KR 쓰기와 1,048,576바이트 재읽기 검증 완료.
- **(사실)** 정상 완료한 기록에도 `EDL 재부팅 응답: USB Error: No such device`와 `vbmeta_system_b: AVB 파싱 불가`가 나온다.
- **(사용자 확인)** 완료 뒤 1분 안에 첫 설정 화면. Play 무결성은 전환 전(Basic ✓ · Device ✓ · Strong ✗)과 같다고 함. 나머지 확인 항목도 대부분 했다고 함. DRM Info 값은 따로 전달받지 못했다.
- **(사실 · 화면)** lapiSwitch는 사전 점검용 adb와 다른 인증 키를 써서 USB 디버깅 허용을 한 번 더 받아야 한다. 그 전까지 "연결 확인 중…"에 머문다.
- **(사실)** `setup_pc` 전체 약 48분(대부분 Windows SDK 다운로드), 롬 다운로드·검사·풀기 약 6분. Qualcomm 설치 프로그램은 이번에 종료 코드 0으로 끝나 예비 설치가 필요 없었다.
- **(코드 확인 · d836a89)** 초기화할 때 지우는 것은 `userdata`·`metadata`이고 `frp`는 일부러 지우지 않는다(`vendor/ltbox-device/src/edl/rawprogram.rs` 307-308줄).
- **(기록 없음)** 첫 설정에서 이전 구글 계정을 요구했는지, 전환 뒤 시스템 업데이트, 며칠 뒤 무결성.

### v7 커뮤니티 원문 확인 (2026-12-17 · 브라우저로 직접 읽음)

v6까지 "lapiSwitch + 잠긴 TB522FU를 방법과 함께 보여 준 공개 글은 없다"고 적었으나 **틀렸다.** 디시 andtabcus 원문:

- **#25949** (2026-12-06): 부트로더 "Unlocked: no", lapiSwitch, 047 롬. 9단계에서 `multiimgqti_a` 쓰기 시간 초과("Error sending Firehose packet") → 경고 화면 뒤 꺼짐, 부팅 불가 → EDL 재연결 뒤 이어하기로 설치·부팅 성공(글쓴이 댓글).
- **#24099** (2026-11-07): lapiSwitch 플래싱 성공(글쓴이 댓글). 다른 댓글 3명도 성공, 한 명은 "언락 굳이 안해도 될듯".
- **#24363**(2.5.10.067), **#24454**(업데이트까지 정상), **#25944**: lapiSwitch 성공. 부트로더 상태·국가 코드는 안 적힘. 앞의 두 건은 날짜 제한을 고쳐서 진행.
- **#25160**: 글쓴이가 그 뒤 플래싱까지 성공(댓글).
- **#26058** (2026-12-08): 작업 중 실패, PC에서 인식 안 됨. 결과 미확인.
- 국가 코드 단계에서 멈췄다는 Y900 글은 찾지 못함. 네이버 카페 원문은 열지 못함.

수정할 때마다 키트와 매뉴얼 버전을 올린다(v7 → v8). 이미 전달한 파일은 덮어쓰지 않는다.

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

## v4 수정 기록

한 줄에 하나씩: 무엇을 고쳤나 — 왜. (기기 주인 결정: 기본 경로는 잠긴 부트로더, 언락은 사람이 따로 조사한 뒤에만)

- **V1** `preflight`: 활성 슬롯(`ro.boot.slot_suffix`, 이미 읽던 getprop)이 정확히 `_a`가 아니면 [중단] (빈 값·읽지 못함도 중단), 새 adb 명령 없음 — gpt.rs가 슬롯과 상관없이 `vbmeta_a`만 지워서 `_b`에서는 TWRP 부팅 우회가 안 될 수 있음(R5, 미검증). 기존 [중단]은 하나도 바꾸지 않음.
- **V2** 새 `scripts/check_backup.ps1` + `6_CHECK_BACKUP.bat` (읽기 전용): 최근 lapiSwitch 백업의 `oemowninfo.img` 국가 칸을 lapiSwitch `detect`와 같은 규칙으로 검사해 "KR 선택 가능 / '유지' 권장"을 알려 주고, `DeviceInfo.bin` 리전·표시값, 슬롯, manifest를 확인 — KR을 골랐는데 칸 형식이 다르면 펌웨어를 다 쓴 뒤 멈추고 이어하기도 반복 실패함(R6).
- **V3** `common.ps1`: 위 검사 함수(`Test-OemOwnInfo`, `Test-DeviceInfoBin`, `Find-LapiBackups`, `Find-LapiDumps`, `Read-FileBytes`)와 출처 줄 번호 주석 — 같은 규칙을 시험·재사용하려고.
- **V4** `status`: lapiSwitch 백업 유무를 "참고" 줄로 표시(필수 아님, 필수 판정은 `필요` 상태만 셈) — 리허설 뒤 다음 할 일(6_CHECK_BACKUP)을 보이게.
- **V5** `run_lapiswitch` 마지막 확인 문구: 국가는 "6_CHECK_BACKUP이 KR 가능이라 할 때만 KR, 아니면 유지" — 예전 문구는 무조건 KR이었음.
- **V6** `diagnose` CrashDump 안내: 케이블 그대로·사진·backup 폴더 복사(삭제·이동 금지)·앱도 할 수 있는 일 없음·#25160은 AI 도움으로 복구(전문가 수준의 명령이 필요했음) — 실제 복구 사례와 R7 사실을 반영.
- **V7** `HANDOFF` 1절: 이슈 #2가 **언락 후** 성공이었다는 점, README "실기기 미검증", 잠긴 부트로더 성공 주장의 근거 수준, 디시 #25160의 정확한 경위와 복구, 덤프도 쓴다는 점(R4)·국가 단계 순서(R6)·원본 복구 한계(R7)·TB520FU 정정(R8) — v3 요약이 언락을 빠뜨리고 실패 사례를 부정확하게 적었음.
- **V8** `HANDOFF` 3절: 관문 0에 활성 슬롯 확인, 관문 2에 슬롯 a, 선택 관문 2-1 "리허설(DeviceInfo 덤프)", 관문 3 국가 기본 "유지", 진행 중 감시에 TWRP 시간 초과 = 정지·국가 단계 반복 금지, "부트로더 언락 원칙" — 기본 경로를 잠긴 부트로더로 고정하고 위험한 재시도를 막으려고.
- **V9** `HANDOFF` 4절: R5(슬롯 _b), R9(암호화된 rawprogram · 뒤에 R9 줄에서 확인 결과로 갱신), TB522FU 수동 9008 진입, 한국 잠금 성공 주장의 출처를 열린 질문으로 — 확인되지 않은 것을 사실처럼 쓰지 않으려고.
- **V10** `START_HERE`: 맨 위 위험 요약, "위험과 보고 사례"(잠긴 채 주장 2·언락 후 1·실패 1과 복구), 슬롯 점검 설명, 국가 "유지" 기본과 KR 리허설 안내, 덤프도 쓴다는 설명, 비상 카드(TWRP 초과 = 정지, 900E 행동), "부트로더 언락 원칙", 형제 기종 EDL 설명 정정, 출처·용어·파일 목록, v4 변경 이력 — 초보자가 실제 위험 수준을 알고 결정하게.
- **V11** `AI_GUIDE`: 슬롯 게이트 설명, `check_backup.ps1`(읽기 전용) 허용, 국가 안내 규칙, "언락은 기본 경로 아님 — 제안하지 말고 조건이면 멈추고 설명", 리허설은 사람의 선택, TWRP 초과 시 정지 — 금지 목록은 그대로 두고 v4 흐름에 맞춤.
- **V12** `README.txt`·스크립트 머리말·.bat·HTML 제목/footer/localStorage 키(`y900kit_v4_steps`)·기록 문구: 버전 표기 v4 — 새 버전 구분.

검토 반영 (v4 안에서 고침):

- **B1** `check_backup -Path`: 기본 위치(`%LOCALAPPDATA%\lapiSwitch`, `C:\Y900\records`)를 대신하지 않고 더해서 찾음, AI_GUIDE 문구도 맞춤 — 덤프 폴더만 주면 백업을 못 찾아 늘 '유지'·종료 코드 2였음.
- **B2** `check_backup` 결과 줄: "KR 선택 가능"은 국가 칸 형식·위치가 통과하고 [문제]가 0개일 때만, 아니면 '유지' 안내 — 슬롯 b·깨진 덤프·다른 모델 덤프로 종료 코드 2인데도 "KR 선택 가능"이 찍혔음.
- **B3** `check_backup`: manifest 버전이 8이 아니면 [문제]로 보고 국가 칸 판단을 하지 않음 — 형식을 모르는 백업인데 KR 가능·종료 코드 0이 나왔음.
- **B4** `Find-LapiBackups`: TB522FU 백업만 고르고 manifest의 `recorded_at` 순으로 정렬(없을 때만 파일 시각), 덤프도 info.json `unix_time` 순 — 파일 수정 시각만 보고 다른 모델 백업까지 섞어 골랐음.
- **B5** `check_backup` 국가 칸 위치 검사: 백업 기록의 oemowninfo 위치(LUN·시작·섹터 수)를 실행 시 찾은 롬 `gpt_main0.bin`(`Get-GptEntry`, 섹터 4096)과 비교해 다르면 [주의] + '유지', 롬이 없거나 읽지 못하면 [주의] + KR 권하지 않음, `-RomImage`로 롬 폴더 지정 가능 — lapiSwitch가 국가 변경 전에 같은 비교를 하고 다르면 펌웨어를 다 쓴 뒤 멈추기 때문(workflow/oemowninfo.rs 58-76줄).
- **C1** 한국 잠긴 부트로더 성공을 모든 문서에서 "성공 주장(원문 미확인)"으로 통일 — 일부는 사실("2026-11-08 성공")처럼, 일부는 미확인으로 적어 서로 달랐음.
- **C2** 디시 #25160 복구를 "AI 도움으로 복구(전문가 수준의 명령이 필요했음)"로 통일 (START_HERE·diagnose·HANDOFF) — "전문가 도움"과 "AI 도움"이 섞여 있었음.
- **C4** START_HERE 보고 사례 표를 중립 색으로(언락 후 성공만 초록이던 것 제거, "이 키트의 경로가 아님" 표시), 리허설 문단에 "위험 구간을 한 번 더 지나감" 문장 추가 — 언락 경로가 검증된 길처럼 보였음.
- **M1** `check_backup` 슬롯: 백업을 고르면 manifest의 `slot`이 정확히 소문자 문자열 `"a"`여야 하고(없음·null·""·0·"A"·"_a"·"b"는 [문제]), 덤프 `info.json`의 slot도 있으면 대소문자 구분으로 `"a"`만 통과 — 슬롯을 모르는데도 [주의]만 나오고 KR 가능·종료 코드 0이 나왔음(lapiSwitch는 slot.rs 4-9줄대로 "a"/"b"만 씀).
- **M2** `Find-LapiBackups`: manifest가 없거나(끊긴 작업) 잘렸거나 model이 없거나 Partition 폴더가 없는 백업 폴더도 후보로 넣고, 고른 정상 백업보다 새것(같은 시각 포함)이면 [문제] — 가장 최근 백업이 불완전해도 조용히 건너뛰고 더 오래된 정상 백업으로 KR 가능을 냈음.
- **L3** 국가 칸 위치 기록: `partition`이 JSON 객체이고 항목이 정확히 name·lun·start_sector·num_sectors(storage.rs 8-15줄, deny_unknown_fields)이며 숫자는 정수(문자열·실수·참거짓·null·배열 거부), 이름은 대소문자 구분 `oemowninfo` — 모양이 다른 기록도 값만 비슷하면 통과했음.
- **L4** manifest `version`은 정수 8만 인정("8"·8.0·true·[8] 거부) — 느슨한 비교로 형식이 다른 기록을 통과시켰음.
- **L5** `model -ceq 'TB522FU'`, `operation -ceq 'recovery_deviceinfo_v6'`(backup.rs 25줄, 356-357줄: 덤프·플래싱 등 모든 작업이 같은 값, 430-431줄: 다르면 lapiSwitch도 거부), `files`는 목록, `oemowninfo.img`(stage1.rs 211줄 "<이름>.img") 항목은 대소문자 구분으로 정확히 1개 — 대소문자·중복·형식이 다른 manifest도 통과했음.
- **L6** `Get-GptEntry`: 종류 GUID가 모두 0이거나 첫·끝 LBA가 모두 0인 미사용 항목은 건너뜀(lapiSwitch gpt.rs 171-173줄 entry_used, 220-236줄 entries/find와 같음) — 미사용 항목에 같은 이름이 있으면 잘못된 위치를 읽을 수 있었음.
- **L7** 위치 크기 규칙: 백업 기록과 롬 GPT 둘 다 `num_sectors × 4096 = 0x100000`이고 LUN 0이어야 함(country/oemowninfo.rs 8-19줄 validate_partition, storage.rs 18-26줄 size_bytes) — lapiSwitch가 거부할 크기도 위치만 같으면 KR 가능이 나왔음.
- **N1** 롬 고르기: 위치 확인 OK 줄에 비교한 `gpt_main0.bin` 전체 경로를 표시, 롬 검사를 통과한 image 폴더가 2개 이상이면 [주의]·KR 가능 없음(`-RomImage`로 지정해야 함), `-RomImage`도 롬 검사(`Test-RomImage`)와 `gpt_main0.bin` 존재를 확인, 롬을 다른 곳에 풀었을 때 쓰는 `-RomRoot` 추가 — 어느 롬과 비교했는지 알 수 없었고 지정한 폴더는 검사하지 않았음.
- **R9** 4절·1절·`check_backup` 안내: 추천 047 롬 + aef3b81에 한해 펌웨어 설치가 oemowninfo·persist·proinfo·misc·devinfo·modemst1/2·fsg·fsc를 쓰지 않음을 확인(메모리에서만 복호화, patch 파일은 미확인)으로 갱신 — "아직 확인되지 않았다"는 문구가 검토자·이 세션의 확인 결과와 달라졌음.

## v5 수정 기록 (2026-12-16)

한 줄에 하나씩: 무엇을 고쳤나 — 왜. (기기 주인 결정: 2026-12-16 재조사 보고서 `research/2026-12-16_TB522FU_recheck.md`의 "안 B" — lapiSwitch 커밋 이동)

- **W1** `common.ps1`: `$Commit` → `d836a89c1c4262d71b6788f61df6299ce24832fc`, `$BundledZip` → `files\lapiSwitch-d836a89-source.zip`, `$BundledHash` → `E32E5330…FBAEB087`, `$TomlOrigHash` → `1985E7E8…212BCC0`, `$TomlNewHash` → `89941F93…5EEEA484`, `$MaxPrcDate` → `261125` — 업스트림이 작업 중 USB 폴링으로 EDL 전송이 끊기던 문제(4584707)와 9단계 99% 표시(d836a89)를 고쳤고 PRC 상한을 올림. 소스 ZIP은 codeload에서 받아 git 저장소(`git archive d836a89`)와 내용이 같음을 확인, toml 두 해시는 재조사 보고서 값과 일치.
- **W2** `files/`: `lapiSwitch-aef3b81-source.zip` → `lapiSwitch-d836a89-source.zip` (GPL 원본 동봉 유지) — 빌드하는 소스와 같은 버전을 동봉하려고.
- **W3** `preflight`·`check_backup`·`common` 주석·문구: 커밋 이름과 상한 `261125C` — 규칙 출처 파일(core·vendor·TB522FU device.toml의 [country])은 줄 번호까지 바뀌지 않음을 diff로 확인해서 코드 변경 없음.
- **W4** `AI_GUIDE`: 상한 `261125`, 고정 값 표(커밋·ZIP·toml 해시·허용 롬), 진행 중 "다른 USB 장치도 꽂거나 빼지 않기" — 4584707의 USB 끊김 설명을 일반 주의로 반영(추정에 근거한 보수적 문구).
- **W5** `HANDOFF` 1절: 업스트림 변경 5커밋과 바뀌지 않은 범위, LTBox 미지원(#120); 3절 관문 0·언락 원칙의 상한; 4절 R9 적용 범위 — 새 커밋에서도 사실이 유지되는지 명시하려고.
- **W6** `START_HERE`: 허용 빌드 표(`261125` 상한, 2.5.10.076·2.5.10.107 추가), 슬롯·언락 설명의 상한, 소스 링크·커밋, 진행 중 USB 주의, 제목·footer·localStorage 키(`y900kit_v5_steps`), 변경 이력 v5.
- **W7** 버전 표기 v5 (.bat 머리말, 스크립트 제목, README.txt, AI_GUIDE 제목) — 새 버전 구분. `preflight.ps1`의 "v4: 슬롯 게이트" 주석은 도입 시점 기록이라 그대로 둠.

검토 반영 (v5 안에서 고침, Fable 5.2 High 교차검증):

- **W8** 로더 직접 고르기: HANDOFF 1절(7b85471 설명 정정)·관문 2-1·진행 중 감시, START_HERE 리허설 문단·비상 카드, AI_GUIDE 6번에 "로더는 image 폴더의 `xbl_s_devprg_ns.melf`만" — 덤프·원본 복구는 사람이 로더를 고르고, 새 선택 창은 `.x` 15개와 `xbl_s.melf`도 보여 주며 고른 파일을 검사 없이 보냄(app.rs 1329-1332줄). "키트 경로와 무관"이라는 v5 초안 문구가 틀렸음.
- **W9** `preflight` 충돌 프로그램에 `emulator`, `qemu-system-x86_64`, `qemu-system-aarch64` 추가(검사 강화, 기존 기준은 그대로) + START_HERE 표·AI_GUIDE 5번·HANDOFF 진행 중 감시 — 이 PC 시험에서 에뮬레이터가 adb에 붙어 있었는데 "충돌 프로그램 없음"으로 통과했음. 실작업 중 에뮬레이터가 adb 서버를 다시 띄우면 TWRP ADB 연결을 방해할 수 있음(추정).
- **W10** START_HERE 허용 빌드 표: 261026·261103·261125는 "lapiSwitch가 허용할 뿐 전환 공개 보고 없음"(노란 표시), HANDOFF 관문 0에 "260924보다 새 빌드면 기기 주인이 결정" — 상한을 올린 근거가 개발자 커밋뿐이고 시험 언급이 없음.
- **W11** 9단계 진행률 표시(막대가 잠시 20%에 머묾, 작은 글씨 100% 가능)를 HANDOFF 감시 표·START_HERE 10단계 표·AI_GUIDE 7번에 — 사람이 멈춤으로 오해하지 않게.
- **W12** "다른 USB 장치 꽂거나 빼지 않기"를 HANDOFF 진행 중 감시와 `run_lapiswitch` 시작 전 확인 2번에도 — 실제 절차 문서와 마지막 확인 화면에 빠져 있었음.
- **W13** 작업 중 기기 칸 "작업 중…"(모드는 `5_DIAGNOSE`로)을 비상 카드·HANDOFF·AI_GUIDE에 — d836a89부터 바뀐 화면.
- **W14** 사소: START_HERE에 "정식 릴리스가 아닌 main 커밋" 명시, 사전 점검 표 "활성 슬롯 (v4부터)", `common.ps1` GPT 항목 오프셋 주석의 출처 줄(gpt.rs 18·227-228줄, v4부터 있던 오기) — 사실과 맞추려고.

## v6 수정 기록 (2026-12-17)

한 줄에 하나씩: 무엇을 고쳤나 — 왜. 근거는 2절 "v6 조사 결과". lapiSwitch 커밋·소스 ZIP·`device.toml` 1줄 수정·롬은 v5와 같다(재빌드 없음). 기존 [중단] 기준은 하나도 바꾸지 않았다.

기기 주인 결정 (2026-12-17): ① 무결성 확인을 끝내 못 했을 때만 `기준값 없이 진행`을 그대로 입력하면 기록하고 진행, "실패"는 예외 없음 ② Basic ✓ · Device ✗도 멈춤 — 먼저 커뮤니티에서 정상 내수롬의 Device 통과를 확인하고, 그렇다면 판매자 문의 ③ "설치 대기 업데이트" [중단] 추가 ④ 내수롬 확인에는 임시 구글 계정, 전환 전 삭제 ⑤ 1절 파일 표의 서술 갱신(사실 변경 없음) ⑥ 새 단계는 독립 6단계(총 9단계) ⑦ 기기 주인은 이 태블릿에서 은행·결제 앱을 쓸 계획 — 위험 문구에 그대로 적되 진행 여부는 주인이 정함.

- **X1** `START_HERE` 새 6단계 "무결성 기준값 확인"(따라하기 8 → 9단계): 전환 전 내수롬에서 Play 무결성 Basic ✓ · Device ✓ 확인, ✗면 플래싱하지 않음(결과별 할 일 표) — 전환 뒤 무결성이 깨진 보고 2건(디시 #26568)이 있는데 전환 전 기준값이 없으면 공장 불량과 전환 탓을 구분할 수 없고, 교환·환불은 플래싱 전에만 쉬움.
- **X2** `run_lapiswitch`: 사전 점검 통과 뒤 '시작' 전에 무결성 결과를 물어 `C:\Y900\records\integrity_history.txt`에 "사람이 답함"으로 기록. `통과`/`pass`만 계속, `실패`/`fail`은 종료 코드 2(예외 없음), 그 밖은 종료 코드 2이되 `기준값 없이 진행`을 그대로 입력하면 기록하고 계속. `-Auto`는 묻지 않고 종전처럼 사전 점검 뒤 0/2(안내 문장 1개 추가). 마지막 확인 목록에 7(무결성 위험)·8(대기 업데이트·계정 삭제) 추가 — 무결성은 허용된 adb 명령으로 확인할 수 없어서 되돌릴 수 없는 단계 앞에 사람 답변 관문을 둠. 거짓 "통과" 입력을 부르지 않도록 확인 불가의 길은 기록이 남는 문장으로만 열었음.
- **X3** `preflight` 새 [중단] "설치 대기 업데이트": `ota.warm_reset`이 `1`이거나 `ota.other.vbmeta_digest`가 64자리 16진수면 중단, 아니면 [참고] 줄(이미 허용된 `shell getprop`만 사용) — 무결성 확인 때문에 Wi-Fi를 켜게 되면서, 설치가 끝나 재시작만 남은 업데이트는 슬롯 `_a`·옛 빌드로 보여 기존 점검을 통과하는 틈이 생김(AOSP 소스 확인, ZUXOS 미검증).
- **X4** `preflight` [참고] "보안 패치 날짜"(`ro.build.version.security_patch`, `ro.vendor.build.security_patch`, 기록에는 Android 버전·`ro.boot.vbmeta.device_state`도) + 새 수준 `참고`(회색, 통과·주의·중단 집계 제외), try/catch로 감싸 실패해도 앞 판정은 그대로 — 내수롬의 실제 패치 날짜를 기록해 "Strong ✗는 정상" 여부와 디시 #24388 주장을 이 기기에서 확인하려고. 판정에는 쓰지 않음.
- **X5** `START_HERE` 맨 위 위험 요약(은행·결제 앱 상자 추가, 실패 1건 → 2건), "위험과 보고 사례" 2행(무결성 손상 2건, Strong 불가)과 "무결성과 lapiSwitch" 문단, 출처 5행, 용어 3행 — 벽돌이 아니어도 생길 수 있는 손해(앱 인증)와 Strong을 잃는다는 점이 문서에 전혀 없었음.
- **X6** Wi-Fi·업데이트·계정 순서: 4단계 "첫 설정은 Wi-Fi 없이 · 자동 업데이트 끄기", 5단계 "개발자 옵션의 자동 시스템 업데이트 끄기", 6단계 "Wi-Fi는 여기서만 · 임시 구글 계정 · 끝나면 Wi-Fi 끄기·계정 삭제 · 다시 시작 누르지 않기", DRM Info 사진을 5단계에서 6단계로 옮김 — v5는 "Wi-Fi 건너뛰기"와 "Play 스토어의 DRM Info"가 서로 맞지 않았고, 계정이 남으면 초기화 보호(FRP)에 걸릴 수 있음(추론).
- **X7** `START_HERE` 9단계(완료): 무결성 다시 확인·6단계 사진과 비교, ✗로 바뀌면 하루 뒤 재확인 뒤 기록만(고치는 시도 금지), "DRM Info가 L1이면 기기는 정상" → "Widevine은 정상" — Widevine 정상이 앱 인증 정상을 뜻하지 않음.
- **X8** QFIL `rawprogram_unsparse0.xml` 복구로 persist가 지워진 사례를 비상 카드·`diagnose` CrashDump 안내·AI_GUIDE·3절 진행 중 감시에 — "다른 도구를 쓰지 않는다"는 기존 안내의 실제 근거가 생김.
- **X9** `AI_GUIDE`: 할 수 있는 일 6번(새 [중단]·[참고] 설명)·7번(종료 코드 0은 기술 점검일 뿐, 무결성 질문에 대신 답하지 않음)·새 11번(무결성 사실 설명 규칙), 금지 3줄(`adb install`·앱 조작, 무결성 "고치기", 질문 대리 응답), 넘기기 1·3·4·7번과 새 8번, 고정 값에 롬 보안 패치 — AI가 앱 설치·대리 응답·우회 제안으로 규칙을 넘지 않게.
- **X10** 단계 번호: `START_HERE` id `s6`~`s9`·`data-step`·"0 / 9"·"7단계 사전 점검"·"7단계부터 다시", `run_lapiswitch` 끝 안내 "9단계", lapiSwitch 앱의 단계는 "lapiSwitch 9단계(펌웨어 설치)"로 표기 — 키트 9단계(완료 확인)와 앱 9단계(펌웨어 설치)가 헷갈리지 않게.
- **X11** 버전 표기 v6: `.bat` 7개, 스크립트 제목, `README.txt`(+ 무결성 안내 1줄), `AI_GUIDE`·`HANDOFF` 제목, HTML 제목·footer(2026-12-17)·localStorage 키 `y900kit_v6_steps`·변경 이력, HANDOFF의 "v5 → v6"·"매뉴얼 v6을 만든다"를 v7로 — 새 버전 구분. v6 번호를 이번에 써서 실기기 결과 반영본은 v7이 됨. `common.ps1` 27줄 "v5:"와 `preflight`의 "v4:" 주석은 도입 시점 기록이라 그대로 둠.
- **X12** `HANDOFF`: 1절 파일 표 3줄(서술만), 2절 "v6 조사 결과"(로컬 표시)·"v6 실행 결과", 3절 관문 0·2·3·진행 중 감시·완료 후, 4절 열린 질문 7개 — 로컬에서 얻은 결과를 1절의 클라우드 확인 사실과 섞지 않고, 다음 세션이 모르는 것을 바로 알게.

검토 반영 (v6 안에서 고침, Fable 5.2 High + GPT-Astra 6.3(Codex, 읽기 전용) 교차검증 · 두 검토 모두 "v5의 [중단] 완화 없음, 태블릿 쓰기 없음" 확인):

- **X13** `run_lapiswitch` 무결성 질문: 예외 문장은 첫 답이 정확히 `못함`/`skip`일 때만 묻고, 그 밖의 모든 입력(`실패!`, `x`, 빈 입력 등)은 "알 수 없는 입력"으로 종료 2 — X2는 `통과`·`실패`가 아닌 모든 입력을 예외 경로로 보내서, Device 실패를 본 사람이 `실패!`처럼 입력해도 예외 문장으로 진행할 수 있었음(규칙 4 취지 위반, 두 검토 모두 지적).
- **X14** 예외 문장 비교를 `Trim` 없이 `[string]::Equals(…, Ordinal)`로 — `-ceq`+`Trim`은 앞뒤 공백·보이지 않는 문자(U+200D)가 붙은 입력도 받아 줌(Astra 재현).
- **X15** `run_lapiswitch`: 입력이 키보드가 아니면(`[Console]::IsInputRedirected`) 질문 전에 종료 2 — 파이프로 `통과`·`시작`을 흘리면 자동화가 사람 대신 답하고 lapiSwitch를 열 수 있었음(Fable 지적). 기록에 입력 원문도 남김. 실패 안내를 Basic 실패 / Device만 실패(커뮤니티 확인 먼저)로 나눔.
- **X16** `preflight` "설치 대기 업데이트"를 안전 쪽 판정으로: 두 속성이 정상으로 비어 있을 때(`ota.warm_reset`은 `0`도 허용)만 [참고], 예상 밖 값·adb 오류 문구가 섞이면 [중단] "표시를 제대로 읽지 못했습니다" — X3은 읽기 실패(`error: device offline` 등)를 "표시 없음"으로 통과시켰음. 비영구 속성이라 재부팅 뒤에는 비어 있는 것이 정상(AOSP).
- **X17** `preflight` 보안 패치 [참고]: 날짜끼리 비교(`(Get-Date).Date`), 문구를 "Strong 무결성은 통과할 수 없음"으로, vendor가 최근이면 "boot 패치는 읽지 못하므로 Strong 가능 여부는 이것만으로 알 수 없음"을 붙임 — 시각 비교 오차, "문구 없음 = Strong 가능" 오해 방지.
- **X18** 내수롬 Strong 표기: START_HERE 6단계·4_RUN 질문·AI_GUIDE 넘기기 3번의 "Strong ✗는 정상"을 "Strong은 판단에 넣지 않음"으로 — 확인된 것은 047(ROW)뿐이고 내수롬은 미확인(규칙 6).
- **X19** START_HERE 6단계의 "5·6단계 순서를 바꿔도 돼요" 삭제 → "Wi-Fi 전에 4단계와 5단계(자동 시스템 업데이트 끄기)를 끝내요" — 순서를 바꾸면 개발자 옵션의 자동 업데이트를 켜 둔 채 Wi-Fi를 켜게 됨. 사전 점검 표의 OTA 기준을 코드와 같게(64자리, 읽기 실패도 중단).
- **X20** 기준값 없이 진행한 경우의 완료 후 안내(START_HERE 9단계·AI_GUIDE 8번), 9단계 재확인은 "이제 쓸 본인 계정으로", 리허설 문단 "lapiSwitch 3~5단계", 사례 ①의 "이 키트와 같은 방법"을 "lapiSwitch만 썼다고 함 · 세부 미확인"으로, 맨 위 실패 집계에 "도구 미상" 단서.
- **X22** (2차 검증 반영) 무결성 첫 답도 입력 원문을 글자 그대로(`Ordinal`) 비교 — `Trim().ToLower()`+`-ceq`는 `PASS`, ` pass `, 보이지 않는 문자가 붙은 `skip`·`통과`를 받아 줬음(두 검토 모두 재현). 리디렉션으로 멈출 때는 종료 대기(Read-Host)도 건너뜀(Astra).
- **X23** (2차 검증 반영) `preflight` "설치 대기 업데이트": 두 getprop의 adb 종료 코드가 0이 아니면 [중단], 빈 값 판정은 길이로, `1`·`0` 비교는 `Ordinal` — 출력 없이 실패한 adb와 보이지 않는 문자만 있는 값이 "표시 없음"으로 지나갈 수 있었음(Astra·Fable).
- **X24** (2차 검증 반영) 남은 문구: `run_lapiswitch` 마지막 확인 7번·HANDOFF 2절·관문 0의 "이 키트와 같은 경로/이 방법" → "lapiSwitch만 썼다고 함 · 세부 미확인", HANDOFF 관문 0·AI_GUIDE의 Strong 표기를 "패치 날짜는 확인, Strong ✗는 예상, 내수롬 미확인"으로, AI_GUIDE 넘기기에 개발자 옵션 자동 업데이트 끄기·`못함` 경로, START_HERE에 "첫 질문에 `못함` 먼저"와 OTA `0` 허용 범위, 기준값 없이 진행한 경우의 완료 후 재확인(HANDOFF 완료 후).
- **X21** 검은 창 제목의 단계 번호: `1단계`·`2단계`·`4단계`를 `1_SETUP_PC (매뉴얼 2단계)`·`2_GET_ROM (매뉴얼 3단계)`·`4_RUN_LAPISWITCH (매뉴얼 7·8단계)`로, `check_rom`·`check_backup` 머리 주석도 파일 이름으로 — 매뉴얼 단계 번호와 달라 헷갈림(v5부터 있던 문제). `run_lapiswitch`의 "변환"을 "전환"으로 통일.


## v7 수정 기록 (2026-12-17)

한 줄에 하나씩: 무엇을 고쳤나 — 왜. 근거는 2절 "v7 실제 전환 결과"와 "v7 커뮤니티 원문 확인". lapiSwitch 커밋·소스 ZIP·`device.toml` 1줄 수정·롬은 v6과 같다. `app.rs`에 자동 입력을 더해서 **다시 빌드가 필요하다**(v6 빌드는 `lapi_old_…`로 보관됨). **사전 점검의 [중단] 기준은 바꾸지 않았다.**

- **Z1** `START_HERE` 맨 위 요약·"위험과 보고 사례"·출처: 전환 성공 1대, 디시 원문, 부팅 불가 3건 — "공개된 성공 사례가 없다"가 틀렸음.
- **Z2** 국가 코드: 기본 "유지" + KR은 리허설 조건 → KR과 "변경 안 함"을 비교해서 고르기(`START_HERE` 8단계, `run_lapiswitch` 마지막 확인 4번, `AI_GUIDE` 9번, 관문 2-1·3) — KR로 1대 성공했고 공개 절차(이슈 #2)도 거주 국가를 고르라고 함. 검사 없이 고를 때의 위험은 그대로 적음.
- **Z3** `START_HERE` 7·8단계 화면 캡처 5장(사용자 이름·시리얼이 없는 부분만), 실제 걸린 시간 — HANDOFF 완료 후 절의 요청.
- **Z4** USB 디버깅 허용이 한 번 더 필요함, 화면 캡처를 하면 클립보드의 롬 경로가 지워짐(`run_lapiswitch` 안내 2줄, `START_HERE` 7·8단계, `AI_GUIDE` 13번) — 실제로 여기서 멈췄음.
- **Z5** 5단계: C to C 케이블, USB-C 포트 1개(PSREF), 허용 창이 안 뜰 때, 자동 시스템 업데이트 메뉴가 없는 기기 — 실제로 나온 질문.
- **Z6** 6단계·`run_lapiswitch` 8번: `frp`를 지우지 않는다는 사실, 계정을 남기면 아이디·비밀번호가 필요 — 코드 확인.
- **Z7** 비상 카드: 9단계에서 끊기면 EDL 재연결 뒤 이어하기(#25949) — 실제 복구 사례.
- **Z8** 9단계: 항목별 보는 법, `####6020#`·`####6030#` 입력 금지 — 실제로 나온 질문.
- **Z9** `AI_GUIDE` 12번: 진행 중에는 PC 기록 파일만 읽기 — 커밋 4584707의 USB 조회 문제를 피하면서 지켜볼 수 있음을 확인.
- **Z10** 새 `START.bat` + `scripts/oneclick.ps1`(WPF 창): 기존 스크립트를 자식 프로세스로 차례로 실행하고 결과를 보여 줌. 준비 → (드라이버를 새로 깔았으면 재시작, HKCU RunOnce로 다시 열림) → 태블릿 감지(`adb devices`) → `preflight` → 무결성·국가·확인 질문 → lapiSwitch 열기 → 진행 감시 → 백업 복사와 해시 비교 — 기기 주인 요청("손이 거의 안 가게"). 플래싱 중에는 `state.json`(`recovery.phase`)·`logs`만 읽는다. 새로 시작하기 전마다 열려 있는 lapiSwitch와 끝나지 않은 작업을 확인한다.
- **Z11** `setup_pc -Phase All|Admin|User`: 관리자 권한이 필요한 설치(7-Zip, Build Tools, 드라이버)와 나머지(Rust, 빌드, adb)를 나눔 — 권한 창을 1번으로, 빌드는 일반 권한으로. 인자 없이 실행하면 예전과 같은 순서.
- **Z12** lapiSwitch `app.rs`에 시작 인자 `--firmware=DIR --country=KR|keep`(`files/lapiSwitch-prefill.json`으로 적용, 전후 SHA-256 확인, 사람이 읽는 diff는 `.patch`). 정상 펌웨어 검사를 거친 뒤 최종 확인 화면만 연다. 동의는 빈칸이고 시작 조건은 그대로다. 끝나지 않은 작업이 있으면 아무것도 하지 않는다.
- **Z13** 원클릭 창의 질문은 화면 버튼으로 답한다. `4_RUN`의 키보드 입력 검사(X15)와 같은 강도는 아니다(화면 자동 조작을 막지 못함) — `AI_GUIDE` 14번에서 금지.
- **Z14** 포터블판: `bin/lapiSwitch.exe`(d836a89 + `device.toml` 1줄 + 자동 입력, Rust 1.95.0, `+crt-static`, 경로 숨김 빌드, SHA-256 `C0E68BD69486D688FC451AE59926F235B03BED3A53DFFFE7E98BE574A1CB4C8B`). `common.ps1`의 `$UsePortable`이 지문을 확인하면 `$LapiExe`를 이 파일로 바꾸고 Build Tools·Rust·빌드를 건너뛴다. GPL-3.0이라 `LICENSE.txt`·`README_SOURCE.txt`와 원본 소스 ZIP·패치를 같이 넣었다. 저장소 폴더에는 실행 파일을 넣지 않고 **ZIP에만** 넣는다(저장소 용량). 롬·드라이버·adb·TWRP는 재배포하지 않고 실행할 때 받는다.
- **Z15** `START_HERE`에 "위험과 멈춰야 하는 징후"(`#stop`): 감수할 것, 시작 금지 조건, 시작 직전 확인, 단계별 정상·멈춤 신호, 즉시 멈출 문구, 금지 행동 — 기기 주인 요청. 원클릭 창의 [설명서 · 멈춰야 할 때]가 이 장을 연다.

### v7 시험 결과 (2026-12-17)

- lapiSwitch 소스: 원본 `device.toml` + 자동 입력 패치로 `cargo test --workspace` 534개 통과, 실패 0(새 시험 1개 포함). `deviceinfo_write = true`로 바꾸면 "덤프만 지원" 시험 1개만 실패(예상).
- 자동 입력 빌드를 실제 롬으로 열어 최종 확인 화면(ROW · KR · 초기화, 동의 빈칸, [플래싱 시작] 꺼짐) 확인. 누르지 않고 닫음. `state.json` 변화 없음.
- `setup_pc -Phase User` 실제 실행: 자동 입력 적용·빌드·지문 확인 통과. `-Phase Admin`은 이미 설치된 PC라 건너뛰는 것만 확인.
- 원클릭 창(가짜 adb·가짜 lapiSwitch, 실제 USB 사용 안 함): 성공 / 완료했지만 경고 있음 / 쓰기 전 중단 / 준비 중 실패 → 원본으로 되돌림(`RESTORED`) / 9단계 중단 → 같은 창에서 이어하기 → 성공 / 이어하기도 실패 → 반복 금지 안내 / 이어하기 화면에서 lapiSwitch를 그냥 닫음 → 새 시작을 주지 않음 / 국가 단계 중단 / 시작 전에 lapiSwitch 닫힘 / 빈 `state.json` → 새 시작 차단 / 설치 중 창을 닫고 다시 열기 → 두 번째 lapiSwitch 없이 다시 붙음 / 쓰기 전 중단 → lapiSwitch에서 바로 다시 시작 → 성공 / lapiSwitch의 원본 복구 성공 / 이어하기 없이 열었다 닫기 / 미완료 작업이 있는 lapiSwitch가 이미 열려 있음 / 무결성 실패 → 중단 / 문구 없이 `못함` → 진행 불가 / 허용 범위보다 새 빌드(`261201C`) → 차단. 백업 복사·해시 비교 포함.
- 준비 단계(가짜): 권한 거절 → 롬을 받는 중에도 이유와 [다시 시도] 표시, 다시 시도·창 다시 열기 뒤에도 롬 작업이 하나만 돎.
- 시험하며 고친 것: 답을 마우스로만 인식(키보드 선택 무시), 멈췄을 때 만든 옛 백업을 완료 뒤에도 사용, 이어하기 뒤 옛 중단 문구를 다시 읽음.
- 검토(Fable 5.2 High, 읽기 전용)에서 지적받아 고친 것 15개: ① 원본으로 되돌린 실패를 "설치가 끝났어요"로 표시(`stage`는 `RESTORED`도 `DONE` → `recovery.phase`로 판정) ② 이어하기 중 닫으면 "태블릿은 그대로" ③ 롬을 쓴 뒤인데 원본 복구 안내 ④ 창을 다시 열면 설치 중에 adb·두 번째 lapiSwitch 실행 ⑤ 국가 단계 오류에 이어하기 권유 ⑥ 국가 KR 미리 선택 ⑦ 태블릿 준비 순서가 매뉴얼과 반대 ⑧ 시작 직후 경고 없이 창이 닫힘 ⑨ 쓰기 전 중단의 막다른 안내 ⑩ 준비 작업 중복 실행 ⑪ 권한 거절 이유가 늦게 보임 ⑫ 완료 화면에서 닫으면 백업이 안 됨 ⑬ 재시작이 다른 프로그램을 강제로 닫음(`/t 0`으로) ⑭ 읽지 못하는 `state.json`을 "미완료 없음"으로 봄 ⑮ 창이 안 뜰 때 이유가 안 보임.
- 재검토(같은 검토자)에서 지적받아 고친 것: 멈춤 화면에서도 새 기록·새 상태가 생기면 다시 지켜봄(lapiSwitch에서 바로 이어하기를 누르는 경우. 전에는 설치 중에 "창을 닫으라"고 할 수 있었음) / lapiSwitch의 [원본 복구] 성공(`state.json`을 `history`로 옮김)을 알아봄 / 실제로 이어서 돌기 시작했을 때만 이어하기 횟수를 셈 / 미완료 작업이 있으면 "처음부터 해도 된다"고 하지 않음 / 매번 adb를 쓰기 전에 설치가 시작됐는지 확인 / 빠진 프로그램 이름을 알려 주고 비상용 Google 드라이버는 없어도 막지 않음 / 국가 검증이 끝난 뒤의 오류는 국가 단계로 보지 않음. 이 수정은 가짜 장치 시험으로 확인했고, 세 번째 검토는 받지 않았다.
- GPT-Astra(Codex) 교차검토는 하지 않았다.
- **하지 않은 것:** 포터블 실행 파일로 실제 설치(직접 빌드한 파일과 바이너리가 다름), 원클릭 창이 실제 태블릿을 찾는 부분, 원클릭 창으로 실제 전환, 새 PC에서 처음부터 설치(권한 창·Build Tools·드라이버·재시작 뒤 자동 열기), 원클릭 창으로 롬 새로 받기.

---

## 3. 실기기 최종 검증 프로토콜 (벽돌 방지)

원칙:
- **기본 경로는 잠긴 부트로더다.** 언락은 아래 "부트로더 언락 원칙"의 조건에서만 검토하고, 그때도 멈춘 뒤 기기 주인이 따로 조사해서 결정한다.
- **되돌릴 수 없는 단계 앞에는 관문이 있다.** 관문을 하나라도 통과하지 못하면 멈추고 원인을 해결한다. 우회하지 않는다.
- 태블릿에 쓰는 버튼은 사람만 누른다. AI는 화면을 읽고 판단을 돕는다.
- lapiSwitch의 1~2단계(파일 검사, 기기·슬롯 확인)는 읽기만 한다. 3단계(원본 백업)부터 EDL에 들어가고, 4단계부터 태블릿에 쓴다(덤프도 같다).

### 관문 0 · 도착 직후 (태블릿에 아무것도 안 함)

- [ ] 첫 설정을 Wi-Fi 없이 했다. 시스템 업데이트를 받지 않았다. 자동 업데이트(시스템 업데이트 설정, 개발자 옵션 "자동 시스템 업데이트")를 껐다.
- [ ] 설정의 모델 `TB522FU`, 빌드 번호(`_ST_` 날짜 ≤ 261125)를 사진으로 남겼다. **Wi-Fi를 켜기 전에** 찍었다.
- [ ] 빌드 날짜가 `260924`보다 새것이면(예: 261026·261103·261125) 기기 주인이 진행 여부를 정했다. lapiSwitch는 허용하지만, 그 빌드에서 ROW 047로 바꾼 공개 보고는 없다(보고가 있는 출발점은 2.5.10.028 = 260924뿐). AI는 결정하지 않고 사실만 설명한다.
- [ ] 활성 슬롯을 확인했다 (사전 점검 기록 `preflight_*.txt`의 Slot, 또는 lapiSwitch 대시보드). `_a`가 아니면 여기서 멈추고 기기 주인과 상의한다. OTA로 슬롯을 바꾸라고 권하지 않는다(펌웨어가 허용 범위 261125C를 넘을 수 있음).
- [ ] 며칠 정상 사용으로 하드웨어 이상(화면, 충전, USB 포트)이 없음을 확인했다. 초기 불량 기기로 작업하지 않는다.
- [ ] DRM Info의 Widevine 레벨과 System ID를 사진으로 남겼다(작업 전 기준값). 아래 무결성 확인과 같은 Wi-Fi 시간에 한다.

**무결성 기준값 (v6 · START_HERE 6단계 · 사람이 태블릿에서 직접)**

- [ ] 내수롬 그대로, 임시 구글 계정으로 Play 스토어 → "Play Integrity API Checker" 결과를 사진으로 남겼다: **Basic ✓ · Device ✓**. Strong은 ✓든 ✗든 판단에 넣지 않고 결과만 적는다(내수롬의 Strong은 미확인). ✓였다면 047로 바꾼 뒤 ✗가 될 것으로 예상된다(047의 boot·vendor 패치 날짜는 이 PC에서 확인, Strong ✗는 구글 기준에 따른 예상 · 2절 v6 조사 결과).
- [ ] Basic ✗ → **멈춘다. 플래싱하지 않는다.** 결과·빌드 번호 사진과 사전 점검 기록을 보관하고 판매자에게 교환·환불을 문의한다.
- [ ] Basic ✓ · Device ✗ → **멈춘다. 플래싱하지 않는다.** 먼저 커뮤니티에서 정상 Y900 13 내수롬이 Device ✓인지 확인하고, 그렇다면 판매자에게 문의한다(기기 주인 결정).
- [ ] 확인을 못 함(Play 스토어 설치 불가, 확인 앱 오류 등) → 멈춘다. START_HERE 6단계 "확인을 못 했다면"의 다른 방법을 쓴다. 그래도 안 되면 기기 주인이 정한다. 기준값 없이 진행하면 `4_RUN`에서 `기준값 없이 진행`을 입력해야 하고 기록에 남는다.
- [ ] 확인이 끝나면 Wi-Fi를 껐다. 설정에서 구글 계정을 삭제했다. 태블릿에 "업데이트 설치됨 · 다시 시작" 표시가 없다(있으면 누르지 않고 멈춘다).
- [ ] 기기 주인이 다음을 읽고 진행을 정했다: 전환 뒤 Basic/Device가 깨질 수 있다(디시 #26568 사례 ①은 lapiSwitch만 썼다고 함 · 세부 미확인). 깨지면 이 키트 규칙 안에서는 고칠 방법이 없다(keybox 설치·루팅·우회 금지). Strong은 047에서 통과하지 못하므로 Strong을 요구하는 앱은 전환 뒤 동작하지 않는다. 은행·결제 앱을 쓸 계획이면 이 손해를 감수하는 결정이다. AI는 결정하지 않고 사실만 설명한다.
- AI는 무결성 확인 앱을 대신 설치하지 않고(`adb install` 금지), `4_RUN`의 무결성 질문에 대신 답하지 않으며, keybox·우회·재플래싱을 제안하지 않는다.

### 관문 1 · PC 준비 (2절 1~9 통과)

- [ ] `0_STATUS.bat`에서 필수 항목이 모두 OK다.
- [ ] Qualcomm 드라이버와 Google USB 드라이버(비상용)가 준비됐다.
- [ ] PC를 재부팅했다. Windows 업데이트를 7일 일시 중지했다.
- [ ] 노트북이면 충전기를 연결했다. 데스크톱이면 정전 위험이 없는 시간대를 골랐다.

### 관문 2 · 연결 확인 (아직 쓰기 없음)

- [ ] USB 디버깅을 켜고 PC 본체 포트에 직접 연결했다(허브 금지). 데이터 케이블이다.
- [ ] `scripts\preflight.ps1`에 [중단]이 0개다(활성 슬롯 `_a`, v6의 "설치 대기 업데이트" 포함). 기록 파일을 보관했다.
- [ ] 사전 점검 [참고] "보안 패치 날짜"의 system·vendor 값을 2절 "v6 조사 결과"의 빈칸에 적었다(내수롬 값 확인).
- [ ] "설치 대기 업데이트"가 [참고] "표시 없음"이어도 태블릿 알림에 업데이트 재시작 요청이 없는지 사람이 봤다(이 표시는 ZUXOS에서 미검증).
- [ ] 장치 관리자에서 ADB 장치에 느낌표가 없다(`5_DIAGNOSE.bat`).
- [ ] lapiSwitch 기기 화면에 TB522FU / ADB / 슬롯 a / 드라이버 정상이 나온다.

### 관문 2-1 · 리허설 "DeviceInfo 덤프" (선택 · 태블릿에 씀)

KR이 되는지 미리 확인하고 싶을 때만 한다(v7부터 KR의 필수 조건이 아님).

- 덤프는 읽기 작업이 아니다. 플래싱 3~5단계와 같은 준비(GPT 일부 수정, TWRP 넣기, misc boot-recovery)를 하고 되돌린다(1절 "덤프도 쓴다"). 디시 #25160이 이 단계에서 실패했다.
- 새로운 종류의 위험은 아니다(플래싱도 같은 준비를 한다). 실패해도 DeviceInfo가 아직 PRC인, 가장 되돌리기 쉬운 상태다. 그래도 한 번 더 위험 구간을 지나는 것이므로 기기 주인이 정한다.
- [ ] 덤프 화면의 EDL 로더는 롬 image 폴더의 `xbl_s_devprg_ns.melf`를 골랐다(`xbl_s.melf`, `.x` 파일은 고르지 않는다 · 1절 7b85471).
- [ ] 덤프가 끝났다. 백업 폴더(`%LOCALAPPDATA%\lapiSwitch\backup\DeviceInfo_Dump\…`)와 덤프 폴더를 USB 등에 복사했다.
- [ ] `6_CHECK_BACKUP.bat`이 "KR 선택 가능"이다. 아니면 국가 "유지".
- [ ] TWRP 시간 초과가 나면: 멈춤, 다시 시도하지 않음, 케이블 그대로, `5_DIAGNOSE`, 사진 (아래 진행 중 감시와 같다).

### 관문 3 · 펌웨어 검사 화면 (아직 쓰기 없음)

- [ ] 펌웨어 플래싱 → 폴더 선택 후 검사 결과가 TB522FU / ROW / Lenovo다.
- [ ] 롤백 값이 `boot 1749081600`, `vbmeta_system 1785888000`이다(047 기준). 다르면 멈추고 롬을 확인한다.
- [ ] 국가: (v7) 기기 주인이 KR과 "변경 안 함" 중에서 골랐다(START_HERE 8단계 비교표). 관문 2-1의 검사를 했는데 "KR 선택 가능"이 아니면 "변경 안 함". 롤백 초기화 / 사용자 데이터 초기화 / 백업 위치 여유 공간을 확인했다.
- [ ] 비상 카드(START_HERE.html)를 다른 기기(폰)에 열어 뒀다.
- [ ] `4_RUN`의 무결성 질문에 사람이 `통과`로 답했다(관문 0의 사진과 같다). `C:\Y900\records\integrity_history.txt`에 남았다. `기준값 없이 진행`으로 들어왔다면 기기 주인의 결정임을 다시 확인한다.

→ 여기까지 모두 체크한 뒤에만 사람이 **플래싱 시작**을 누른다.

### 진행 중 감시 (사람 + AI)

| 단계 | 정상 | 즉시 행동 기준 |
|---|---|---|
| 3 원본 백업 (EDL) | 태블릿 화면 꺼짐, 앱 진행 | EDL 대기 45초 넘음 → `5_DIAGNOSE`로 9008 드라이버 확인. **이 시점은 아직 파티션 쓰기 전** |
| 5 TWRP 연결 | TWRP 화면, 수십 초 안에 연결 | 60초 넘음 → `5_DIAGNOSE` → ADB 장치 느낌표면 비상 카드의 "ADB 드라이버 수동 연결". 3분 안에 끝낸다 |
| TWRP 시간 초과 (3분) | — | **멈춘다.** 무작정 다시 시도하지 않는다. 케이블 그대로, `5_DIAGNOSE`, 화면 사진. 이때 앱은 아무것도 되돌리지 않는다(misc boot-recovery 남음). 다음 행동은 화면과 기록을 보고 사람이 정한다 |
| 7 EDL 연결 | 화면 꺼짐 | 3단계와 같다 |
| 9 펌웨어 설치 | 진행률 상승. 시작 직후 전체 막대가 펌웨어 크기를 잡을 때까지 20%에 머물고, 작은 "펌웨어 전송" 글씨가 잠깐 100%로 보일 수 있다(표시만의 문제, progress.rs 151-167줄) | 아무것도 하지 않는다. 이 단계가 시작되면 "원본 복구"는 더 이상 안 된다 |
| 10 국가·재부팅 | KR을 골랐다면 국가 칸 검사 | 국가 단계 오류면 "이어하기"를 반복하지 않는다(다시 플래싱한 뒤 같은 곳에서 실패). 멈추고 기록을 챙긴다 |
| 오류·900E 반복 | — | 케이블을 그대로 두고 화면을 촬영한다. 앱의 **이어하기**(펌웨어 설치 전이면 **원본 복구**도). 900E에서는 앱이 할 수 있는 일이 없다. 다른 도구(QFIL, edl-ng, fastboot)는 쓰지 않는다(QFIL `rawprogram_unsparse0.xml` 복구 사례는 persist가 지워졌고 무결성이 돌아오지 않았다 · 디시 #26568). 백업 폴더를 복사해 두고 도움을 요청한다 |

- 작업 중에는 다른 USB 장치를 꽂거나 빼지 않는다. 안드로이드 에뮬레이터·Android Studio는 시작 전에 끈다(사전 점검이 [중단]으로 막음).
- d836a89부터 작업 중 lapiSwitch 기기 칸은 모드 대신 "작업 중…"만 보인다(작업 중 USB 장치 조회 중지). 실제 모드는 `5_DIAGNOSE`(장치 관리자 읽기)로 본다.
- "원본 복구"에서 로더를 고를 때도 `xbl_s_devprg_ns.melf`만 고른다.

각 단계의 시작 시각과 걸린 시간을 기록한다(매뉴얼의 시간 추정 보정용).

### 부트로더 언락 원칙

- 기본은 **잠긴 부트로더**. AI는 언락·리락을 제안하지도 실행하지도 않는다(AI_GUIDE 금지 목록).
- 언락을 **검토**하는 경우는 두 가지뿐이다: (i) 활성 슬롯이 `_b`이고, 허용 범위(261125C)를 넘지 않고는 `_a`로 돌아갈 방법이 없을 때, (ii) 실기기에서 다른 막힘이 확인됐을 때.
- 그때도 **멈춘다.** 기기 주인이 따로 조사한 뒤 결정한다.
- **리락 자체가 벽돌 위험 지점이다.** 완전히 공식인 펌웨어 상태에서만 잠근다(이슈 #2도 ROW 설치 뒤에 다시 잠갔다).

### 완료 후

- [ ] 첫 부팅 후 설정에 Yoga Tab Plus Gen 2 / TB522FU, ROW 빌드가 나온다.
- [ ] Wi-Fi(5GHz 포함), 블루투스, 소리, 카메라, Play 스토어가 정상이다.
- [ ] DRM Info의 Widevine 레벨과 System ID를 작업 전과 비교했다. 넷플릭스 재생 사양을 기록했다.
- [ ] (v6) Play 스토어 업데이트 뒤 Play 무결성을 다시 확인하고 관문 0 사진·`integrity_history.txt`와 비교했다. 결과와 시각을 기록했다(당일, 그리고 Basic/Device가 ✗면 하루 뒤 한 번 더). `기준값 없이 진행`으로 왔다면 비교할 사진이 없으므로 결과와 날짜만 기록하고, ✗면 하루 뒤 한 번 더 확인한다(전환 전부터 그랬는지는 알 수 없음). Strong ✗는 예상된 결과다(047 패치 날짜 기준).
- [ ] (v6) Basic/Device가 ✗로 바뀌었다면 기록만 한다. 다시 플래싱·DeviceInfo 수정·원본 복구·keybox 설치·루팅·우회 모듈은 하지 않는다. 시리얼을 가린 기록으로 커뮤니티·lapiSwitch 이슈에 알릴지는 기기 주인이 정한다.
- [ ] `C:\Y900\records\lapiSwitch_data_*` 복사본이 생겼다. USB나 클라우드에 한 부 더 보관했다.
- [ ] OTA 업데이트가 표시되는지 확인했다. 설치는 결과를 기록한 뒤 별도로 판단한다. (글로벌 18.5.11.104도 vendor 보안 패치가 오래됐다는 주장이 있어, OTA로 Strong이 돌아온다고 기대하지 않는다 · 디시 #24388, 미확인)

(v7에서 반영함) 다음 결과가 나오면 매뉴얼 v8을 만든다. 실제 스크린샷을 넣되 시리얼·IMEI는 가린다. 시간 추정과 "미검증" 표시를 정리한다.

---

## 4. 열린 질문

- Y900 TWRP의 Windows WinUSB 자동 연결: (v7) 1대에서 자동으로 됨. TWRP 상태의 USB VID/PID는 기록하지 않았다.
- TB522FU의 수동 9008(EDL) 진입 방법. 문서가 없다. 형제 기종(TB321FU/TB322FU) 사용자 보고는 "완전히 끈 상태에서 볼륨 업 + 긴 쪽 USB-C 포트에 PC 케이블"이다. TB522FU에서는 미검증이며, 시험 여부는 기기 주인이 판단한다.
- 활성 슬롯 `_b` 기기에서의 동작 (R5). gpt.rs 295-313줄이 슬롯과 관계없이 `vbmeta_a`만 지우므로 `_b`에서는 TWRP 부팅 우회가 적용되지 않을 수 있다는 추론(검토자 "부분 지지", 확신 중간). 어느 쪽도 검증되지 않았다. 전체 플래싱 뒤 UFS boot LUN 1(슬롯 a)로 설정하면서 GPT 슬롯 비트는 바꾸지 않는 것(edl.rs 1579-1588줄)이 디시 #25160의 "boot LUN 1 vs active slot B" 불일치와 어떤 관계인지도 미확인이다.
- 롬이 쓰거나 지우는 파티션 (R9) — **추천 047 롬 + lapiSwitch aef3b81에 한해 확인됨(d836a89는 `vendor/`·`lapiswitch-core` 코드가 같아 결론이 그대로 적용됨 — 2026-12-16 git diff 확인).** 검토자가 lapiSwitch의 복호화 방법(vendor/ltbox-core/src/crypto.rs)으로 `rawprogram*.x`를 메모리에서만 풀어 확인했고, 이 세션에서도 같은 방법으로 다시 확인했다(파일로 저장하지 않음). 롬에는 전부 0인 1MiB `oemowninfo.img`가 있고 `rawprogram_unsparse0`에서만 쓰인다. lapiSwitch는 `rawprogram_save_persist_unsparse0`을 고른다(vendor/ltbox-device/src/edl/firmware_xml.rs 60-69줄). 여기서는 oemowninfo·persist·proinfo·misc(LUN0)와 rawprogram4의 devinfo, rawprogram5의 modemst1/2·fsg·fsc의 filename이 비어 있어 쓰지 않는다(rawprogram.rs 104줄: filename이 비면 건너뜀). `gpt_main0.bin`은 LUN0에 쓰이고, 그 안의 oemowninfo 위치는 시작 LBA 902, 256섹터(4096바이트 섹터, 1MiB)다. **남은 것:** `patch*.xml`(GPT 패치)은 보지 않았다. 다른 롬은 확인하지 않았다.
- 한국 잠긴 부트로더 성공 주장(원문 미확인)의 출처. "언락 없음" 기록은 이번 세션에서 다시 확인하지 못했다. 원문과 사용한 도구·버전을 찾아 확인한다.
- Y900 국가 코드 확인용 코드(`####6020#` Y700, `####5993#` 프로GT).
- 디시 무한 부팅 사례의 정확한 복구 절차(misc 정리, `set-bootable-part 2`). 공개 가이드는 없다.
- 디시 "y900 글롬 완료 근데 L3" 사례의 원인. 폰(S23U)도 L3였고, 폰만 넷플릭스 재설치로 해결됐다.
- (v6) 전환 뒤 Play 무결성 Basic/Device 손상(디시 #26568)의 원인. 공장 TEE 불량인지, 전환(DeviceInfo 리전 변경·롤백 인덱스 32개 초기화·펌웨어 교체) 때문인지 근거가 없다. (v7) 이 키트로 바꾼 1대는 전환 뒤에도 전과 같았다(사용자 확인).
- (v6) 정상 Y900 13 내수롬이 Play 무결성 Device를 통과하는지. 디시 글의 전제이고 키트는 확인하지 않았다. → (v7) 1대에서 Basic ✓ · Device ✓ 확인.
- (v6) 내수롬의 보안 패치 날짜(Strong 가능 여부). → (v7) 2.0.15.026은 vendor 2025-06-05, Strong ✗(1대).
- (v6) Y900은 RKP만 쓴다, 프로비저닝 명령이 -10005로 실패한다는 댓글 주장. 미검증이고, 키트는 프로비저닝 명령을 쓰지 않는다.
- (v6) 임시 구글 계정을 설정에서 삭제하면 글로벌롬 첫 설정에서 초기화 보호(FRP)가 걸리지 않는지. 미검증.
- (v6) `ota.warm_reset`·`ota.other.vbmeta_digest`가 ZUXOS에서도 쓰이는지, adb shell에서 읽히는지. 미검증이라 사전 점검의 "표시 없음"은 보장이 아니다.
- (v6 · 추론) 디시 #25160의 "boot LUN 1 vs active slot B" 불일치가 설치 후 재시작만 남은 업데이트 때문이었을 가능성. 근거 없음. 디시 #26568 사례 ②가 쓴 도구도 모른다.
- **Qualcomm 드라이버 설치 (pnputil `/force`).** Qualcomm 설치 프로그램(release-win-v1.00.95.6, `qcom_usb_kernel_drivers_x64.exe`)은 `C:\Program Files\Qualcomm\Qualcomm USB Drivers`에 파일을 푼 뒤 `qdinstall.exe -i`가 `pnputil /add-driver "…\*.inf" /subdirs /install /force`를 부른다. 이 PC(Windows 11 빌드 26300)의 pnputil은 `/force`를 모르는 옵션으로 보고 사용법만 출력하고 종료 코드 1로 끝난다(`C:\ProgramData\Qualcomm\QUD\kernel_drivers_install_log_20261204_100541.txt`). lapiSwitch의 드라이버 설치 버튼도 같은 exe를 인자 없이 관리자 권한으로 실행하므로 같은 빌드에서는 같은 이유로 실패할 것으로 본다. 예비 방법(카탈로그 서명 확인 → `pnputil /add-driver qcwdfser.inf /install`)은 `1_SETUP_PC`에 넣었고, 이 PC(빌드 26300)에서 성공했다(종료 코드 0, `Test-QcomDriver` = true). 실제 9008 장치에 이 드라이버가 붙는지는 아직 실기기에서 확인해야 한다. Qualcomm 쪽 수정 릴리스가 나오면 다시 본다.
