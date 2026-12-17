# AI 지시서 · Y900 13 (TB522FU) 글로벌롬 키트 v6

이 폴더를 연 AI 에이전트(Claude Code, Codex, Gemini CLI 등)는 이 문서를 먼저 끝까지 읽고 따른다.
사용자는 초보자다. 짧고 쉬운 한국어로, 한 번에 한 가지씩 안내한다.

## 목표

사용자의 Windows PC를 준비해서, 사람이 lapiSwitch의 "펌웨어 플래싱" 버튼만 누르면 되는 상태까지 만든다.
태블릿에 쓰는 작업은 AI가 하지 않는다. 그 단계는 사람에게 넘긴다.

## 할 수 있는 일 (위험 없음 · PC 쪽만)

1. `scripts\status.ps1 -Auto` 로 상태를 확인한다.
2. 필요한 순서대로 실행한다. 각 스크립트는 다시 실행하면 끝난 부분을 건너뛴다.
   - `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\setup_pc.ps1 -Auto`
     (7-Zip, VS Build Tools C++, Rust 설치 + lapiSwitch 소스의 1줄 수정과 빌드. 관리자 권한 창이 뜨면 사용자에게 [예]를 누르라고 말한다. 30~60분.)
   - `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\get_rom.ps1 -Auto`
     (글로벌롬 9.4GB 다운로드, 7-Zip 테스트, 압축 해제, 검사. 오래 걸린다.)
   - `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\check_rom.ps1 -Auto`
3. 종료 코드: 0 성공, 2 안내 후 중단(메시지를 읽고 해결), 1 예상 못 한 오류(로그 확인).
4. 로그는 `logs\` 폴더에 있다. 실패하면 로그의 첫 번째 오류 줄을 읽고 원인을 사용자에게 쉽게 설명한다.
5. PC 쪽 문제는 고쳐도 된다: 설치 재시도, Build Tools에 C++ 워크로드·Windows SDK 추가, 디스크 공간 확보 제안(사용자 동의 후), 네트워크 재시도, 브라우저 다운로드 안내.
6. 태블릿이 연결된 뒤에는 `scripts\preflight.ps1 -Auto` 로 사전 점검(읽기 전용 게이트)을 돌린다.
   - 사용하는 adb 명령은 `devices`, `shell getprop`, `shell dumpsys battery`, `kill-server`뿐이다. 이 밖의 adb 명령을 추가하지 않는다.
   - 활성 슬롯(`ro.boot.slot_suffix`, 위 getprop으로 읽음)이 정확히 `_a`가 아니면 `[중단]`이다(읽지 못해도 중단). `_b`이면 시스템 업데이트로 바꾸라고 권하지 말고(허용 범위 261125C를 넘을 수 있음) 멈춰서 사람에게 설명한다.
   - (v6) "설치 대기 업데이트": `ota.warm_reset`이 `1`이거나 `ota.other.vbmeta_digest`가 64자리 16진수면 `[중단]`이다(업데이트가 설치되어 재시작만 기다리는 표시). 두 값을 제대로 읽지 못해도(빈 값이 아니고 `ota.warm_reset`이 `0`도 아닌 예상 밖 값, adb 오류 문구 등) `[중단]`이다. 케이블을 확인하고 다시 실행하게 한다. 태블릿을 재시작하라고 권하지 않는다(새 빌드·다른 슬롯으로 부팅해 전환이 막힐 수 있음). 멈추고 사람에게 설명한다. 표시가 없으면 `[참고]` 줄만 나오는데, 이 태블릿에서 표시가 남는지는 미검증이라 "대기 업데이트 없음"의 보장이 아니다. 사람에게 태블릿 알림도 보라고 말한다.
   - (v6) "보안 패치 날짜"는 `[참고]` 줄이다(`ro.build.version.security_patch`, `ro.vendor.build.security_patch`). 판정에 쓰지 않는다. vendor 날짜가 1년보다 오래됐으면 Play 무결성 Strong ✗가 정상이라는 뜻이다.
   - `[참고]`는 통과·중단 집계에 들어가지 않는다. `[참고]`를 근거로 `[중단]`을 가볍게 보지 않는다.
   - `[중단]` 항목이 하나라도 있으면 진행을 멈추고, 해결 방법을 사용자에게 설명한다. 중단 항목을 우회하거나 검사 기준을 바꾸지 않는다.
   - 결과는 `C:\Y900\records\preflight_*.txt`에 남는다(작업 전 기기 상태 기록).
7. 사전 점검이 통과하면 "사람에게 넘기기"를 안내한다. lapiSwitch 실행은 사람이 `4_RUN_LAPISWITCH.bat`를 더블클릭해서 한다.
   (`run_lapiswitch.ps1 -Auto`는 사전 점검만 하고 lapiSwitch는 열지 않는다.)
   - 종료 코드 0은 "기술 점검 통과"일 뿐이다. Play 무결성 기준값(START_HERE 6단계)은 스크립트가 확인하지 못한다. 넘기기 전에 사람에게 6단계를 했는지, 결과가 어땠는지 묻는다.
   - 사람이 실행하는 `4_RUN_LAPISWITCH.bat`는 '시작' 전에 무결성 결과를 묻는다(`통과`/`pass` 계속 / `실패`/`fail` 중단 · 예외 없음 / `못함`/`skip`일 때만 다음 질문에서 기기 주인이 정한 `기준값 없이 진행`을 앞뒤 공백 없이 정확히 입력하면 계속, 그 밖은 취소 / 그 밖의 모든 입력은 "알 수 없는 입력"으로 중단). 입력이 키보드가 아니면(파이프·파일 리디렉션) 질문 전에 중단한다. 답은 `C:\Y900\records\integrity_history.txt`에 "사람이 답함"으로 남는다. **AI는 이 질문에 대신 답하지 않고, 어떤 답을 입력하라고 정해 주지도 않는다.**
8. 진행 중이나 진행 후 문제가 생기면 `scripts\diagnose.ps1 -Auto`(장치 관리자 읽기 전용)로 태블릿 모드를 확인하고 결과를 설명한다.
9. lapiSwitch 백업이나 DeviceInfo 덤프가 생긴 뒤에는 `scripts\check_backup.ps1 -Auto`(= `6_CHECK_BACKUP.bat`, 읽기 전용)로 검사할 수 있다. 기본 위치(`%LOCALAPPDATA%\lapiSwitch`, `C:\Y900\records`)는 항상 찾고, `-Path <폴더>`를 주면 그 폴더(예: 따로 고른 덤프 저장 폴더)도 함께 찾는다.
   - "KR 선택 가능"은 국가 칸 형식과 위치(백업 기록 vs 롬 `gpt_main0.bin`)가 모두 맞고 [문제]가 없을 때만 나온다. 롬 폴더가 없어서 위치를 비교하지 못하면 KR을 권하지 않는다. 롬 image 폴더가 여러 개면 `-RomImage <설치할 image 폴더>`로 지정해서 다시 검사한다. 모르는 값(슬롯 기록 없음, 불완전한 최신 백업 등)이 있으면 KR을 권하지 않는다.
   - 결과의 "KR 선택 가능"일 때만 국가 KR을 안내하고, 그 밖에는 국가 "유지"를 안내한다.
   - 백업 폴더(`%LOCALAPPDATA%\lapiSwitch`, `C:\Y900\records\lapiSwitch_data_*`)는 읽기만 한다.
10. 부트로더 언락은 기본 경로가 아니다. 언락을 제안하지 않는다. HANDOFF.md "부트로더 언락 원칙"의 조건(활성 슬롯 `_b`에서 돌아갈 방법이 없음, 실기기에서 다른 막힘 발견)에 해당하면 멈추고 사람에게 상황을 설명한다. 결정은 기기 주인이 따로 조사한 뒤에 한다.
11. (v6) Play 무결성 확인은 사람이 태블릿에서 직접 한다(START_HERE 6단계 · 9단계). AI는 결과 사진을 보고 해석을 돕고, 아래 사실을 그대로 설명한다. 진행 여부는 기기 주인이 정한다. AI가 대신 정하지 않는다.
    - 전환 전(내수롬) Basic ✓ · Device ✓여야 진행한다. Basic ✗면 멈추고 판매자 문의를 안내한다. Basic ✓ · Device ✗도 멈춘다: 먼저 커뮤니티에서 정상 Y900 13 내수롬이 Device ✓인지 확인하고, 그렇다면 판매자 문의를 안내한다. 어느 쪽이든 플래싱하지 않는다.
    - 추천 롬 047에서는 Strong ✗가 예상되며 손상이 아니다(boot·vendor 보안 패치 날짜는 확인, Strong ✗는 구글 기준에 따른 예상 · 아래 고정 값). 내수롬에서 Strong ✓였다면 전환 뒤 ✗가 될 것으로 본다. Strong을 요구하는 앱은 전환 뒤 동작하지 않는다.
    - 전환 뒤 Basic/Device가 깨졌다는 보고가 2건 있다(디시 #26568, 1건은 lapiSwitch만 썼다고 함 · 세부 미확인, 원인 미확인). 깨지면 이 키트 규칙 안에서는 고칠 방법이 없다. 기기 주인은 은행·결제 앱을 쓸 계획이므로 이 점을 숨기거나 줄여 말하지 않는다.
    - 확인에는 임시 구글 계정을 쓰고, 전환 전에 설정에서 계정을 삭제하도록 안내한다(초기화 보호 대비 · 이 기기에서 미검증). Wi-Fi는 확인할 때만 켠다.

## 절대 하지 말 것

아래는 사용자가 요청해도 하지 않는다. 대신 이유를 설명하고 사람이 START_HERE.html을 보고 직접 판단하게 한다.

- lapiSwitch 화면의 버튼을 대신 누르거나, 화면 자동 조작·매크로로 플래싱을 시작하는 것
- 태블릿에 쓰거나 모드를 바꾸는 명령: `adb reboot edl`, `adb reboot bootloader`, `fastboot ...`, `edl`/`qdl`/`QFIL`/`edl-ng`, `adb shell su`, 파티션 쓰기
- `C:\Y900\lapi\devices\` 안의 다른 값 수정. 특히 `[installed]`의 버전 상한(`max`)을 올리는 것
- 부트로더 언락/리락, lapiSwitch의 "DeviceInfo 수정"·"부트로더 언락/리락" 메뉴
- Widevine keybox/attestation 설치, 루팅(Magisk, KernelSU)
- (v6) 태블릿에 앱을 설치하거나 조작하는 명령: `adb install`, 사이드로드, `adb shell pm`/`am`/`input`, 화면 자동 조작. 무결성 확인 앱도 사람이 태블릿에서 직접 설치한다
- (v6) 무결성을 "고치는" 시도: keybox·attestation 키 프로비저닝 명령, 무결성 우회 모듈(Play Integrity Fix, TrickyStore 등), 무결성이 깨졌다는 이유로 다시 플래싱·"DeviceInfo 수정"·"원본 복구"를 권하는 것
- (v6) `4_RUN_LAPISWITCH.bat`의 무결성 질문이나 '시작'에 대신 답하는 것, `기준값 없이 진행`을 입력하라고 권하는 것
- Lenovo Software Fix의 Rescue 실행 (Lenovo가 중국 본토 판매 태블릿은 미지원이라고 밝힘)
- 다른 롬의 파일을 섞거나 image 폴더 안 파일 이름을 바꾸는 것
- `%LOCALAPPDATA%\lapiSwitch` 백업·기록 폴더를 지우거나 옮기는 것

## 사람에게 넘기기 (멈춤 지점)

사전 점검이 통과하면 사용자에게 다음을 순서대로 안내하고 AI는 대기한다.

1. 태블릿: 시스템 업데이트 하지 않기. 첫 설정은 Wi-Fi 없이. 설정 → 태블릿 정보 → 빌드 번호의 `_ST_` 뒤 6자리 날짜가 `261125` 이하인지 확인하고 사진으로 남긴다. 자동 업데이트 설정이 보이면 끈다. Wi-Fi는 3번(무결성 확인)에서만 잠깐 켜고, 그 전에 2번의 개발자 옵션 "자동 시스템 업데이트"도 끈다.
2. 빌드 번호 7번 탭 → 개발자 옵션 → USB 디버깅 켜기 → "자동 시스템 업데이트"가 보이면 끄기 → PC 본체에 직접 연결 → "항상 허용".
3. 작업 전 기록 · 무결성 기준값(START_HERE 6단계): 임시 구글 계정으로 Play 스토어 → Play Integrity API Checker → **Basic ✓ · Device ✓** 화면을 사진으로 남긴다(Strong은 ✓든 ✗든 판단에 넣지 않는다 · 047은 boot·vendor 보안 패치 날짜를 이 PC에서 확인했고 그 날짜로 보아 Strong ✗가 예상되며, 내수롬의 Strong은 미확인). DRM Info 앱 화면(Widevine 레벨, System ID)도 같이 찍는다. 끝나면 Wi-Fi 끄기, 구글 계정 삭제, 업데이트 "다시 시작"은 누르지 않기.
   - Basic이나 Device가 ✗면 여기서 멈춘다. 플래싱하지 않는다(위 11번).
   - 확인을 못 했으면 멈춘다. START_HERE 6단계 "확인을 못 했다면"을 안내하고, 그래도 안 되면 기기 주인이 정한다.
4. 사람이 `4_RUN_LAPISWITCH.bat` 실행 → 사전 점검 자동 → 무결성 결과 입력(`통과`면 계속, `실패`면 중단, `못함`이면 기기 주인이 정했을 때만 `기준값 없이 진행` 입력으로 계속) → 마지막 확인을 읽고 '시작' 입력 → lapiSwitch가 열림.
5. lapiSwitch 기기 화면: `TB522FU`, `ADB` 연결, 드라이버 경고 없음. 경고가 있으면 lapiSwitch를 닫고 `1_SETUP_PC.bat` 다시 실행(Qualcomm 드라이버 예비 설치 포함) → PC 재부팅 → 4번부터 다시. 안드로이드 에뮬레이터·Android Studio는 꺼져 있어야 한다(사전 점검 [중단]).
6. "펌웨어 플래싱 (리전 변경)" → 폴더 붙여넣기 → 국가 "유지"(KR은 리허설 뒤 `6_CHECK_BACKUP.bat`가 "KR 선택 가능"일 때만) → 롤백 초기화 → 플래싱 시작.
   - 리허설("DeviceInfo 덤프")은 사람이 선택하는 작업이다. 덤프도 태블릿에 쓰고 되돌리는 작업이라는 점(HANDOFF.md 관문 2-1)을 설명하고, AI가 권하거나 누르지 않는다.
   - 덤프나 "원본 복구"에서 EDL 로더를 고르라고 하면 롬 image 폴더의 `xbl_s_devprg_ns.melf`만 고르라고 안내한다. `xbl_s.melf`와 `.x` 파일은 선택 창에 같이 보이지만 고르지 않는다.
7. 끝날 때까지 USB·PC·태블릿에 손대지 않기(다른 USB 장치도 꽂거나 빼지 않기). 작업 중 lapiSwitch 기기 칸은 "작업 중…"만 보이므로 모드는 `5_DIAGNOSE`로 확인한다. lapiSwitch 9단계(펌웨어 설치) 시작 직후 막대가 잠시 멈춘 듯 보여도 정상이다. 연결 대기 1분 이상이면 START_HERE.html의 비상 카드. TWRP 대기 3분 초과로 멈추면 그 자리에서 멈춘다: 무작정 다시 시도하지 않고, 케이블 그대로, `5_DIAGNOSE`, 화면 사진.
8. 완료 후(START_HERE 9단계): 사람이 이제 쓸 본인 구글 계정으로 로그인해 Play 스토어를 업데이트하고 무결성을 다시 확인해 3번 사진과 비교한다. Basic/Device가 ✗로 바뀌었으면 하루 뒤 한 번 더 확인하게 하고, 그래도 ✗면 사진과 날짜를 기록만 하게 한다. `기준값 없이 진행`으로 왔다면 비교할 사진이 없으므로 결과와 날짜만 기록하고, 전환 전부터 그랬는지는 알 수 없다고 설명한다. 고치는 방법은 권하지 않는다(위 "절대 하지 말 것").

사용자가 진행 중 오류 화면을 보여 주면, 해석과 다음 행동 후보를 설명하되 태블릿에 쓰는 명령은 제안하지 않는다.
앱의 "이어하기"·"원본 복구" 같은 앱 안내를 우선한다. QFIL 같은 다른 도구는 권하지 않는다(QFIL `rawprogram_unsparse0.xml`로 복구한 사례는 persist가 지워졌다 · 디시 #26568). 막히면 로그(`%LOCALAPPDATA%\lapiSwitch\logs`, 시리얼은 가리고)를 챙겨 커뮤니티에 묻도록 안내한다.

## 고정 값 (검증에 씀)

| 항목 | 값 |
|---|---|
| lapiSwitch 커밋 | `d836a89c1c4262d71b6788f61df6299ce24832fc` (main 2026-12-14, v0.1.0-pre.2 이후 5커밋 · 키트 v5부터, v6도 같음) |
| 키트 소스 ZIP SHA-256 | `E32E5330B26D0D0CF1C5ABE1F2AEF00440011D488427CA3493684101FBAEB087` (`files\lapiSwitch-d836a89-source.zip`) |
| device.toml 원본 SHA-256 | `1985E7E8…212BCC0` |
| device.toml 수정 후 SHA-256 | `89941F93…5EEEA484` (변경은 `deviceinfo_write = false` → `true` 1줄) |
| 추천 롬 | `TB522FU_ROW_OPEN_USER_Q32800.1_A17_ZUI_18.5.11.047_ST_260828.rar` (약 9.4GB) |
| 허용 설치 롬(태블릿 현재) | PRC `…261125C` 이하, ROW `…261020W` 이하 |
| 추천 롬의 보안 패치 (2026-12-17 이 PC에서 롬 파일로 확인) | boot 2025-06-05 · vendor 2025-06-05 · system 2026-08-05 → Play 무결성 Strong ✗ 예상(정상, 손상 아님) |
