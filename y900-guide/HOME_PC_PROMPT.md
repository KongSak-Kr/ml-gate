# 작업용 PC(집) 세팅 프롬프트 · Y900 13 글로벌롬 키트 v7

이 파일은 키트 밖의 안내문입니다. 최신 키트는 v7입니다(v6으로 전환에 성공한 결과를 문서에 반영). **AI 없이 쓰려면 이 문서 대신 `Y900_GlobalROM_Kit_v7.zip`(포터블판)을 풀고 `START.bat`을 실행하세요.**
lapiSwitch를 실제로 실행할 PC에서, 아래 순서대로 하세요.

## 0. 사람이 먼저 할 일 (5분)

1. C드라이브 여유 공간 **60GB 이상**을 확인합니다. 롬 9.4GB를 받고 압축을 풀면 약 30GB가 필요하고, lapiSwitch 빌드가 약 5GB입니다.
2. Claude Code를 열고, 아무 빈 폴더(예: `C:\Works`)에서 시작합니다.
3. 아래 "1. 붙여넣을 프롬프트"의 상자 안 내용을 그대로 붙여넣습니다.
4. 관리자 권한 창이 뜨면 [예]를 누릅니다. 30~60분 정도 걸리고 중간에 롬 다운로드(9.4GB)가 있습니다.

태블릿은 PC 준비가 끝날 때까지 연결하지 않아도 됩니다.

## 1. 붙여넣을 프롬프트

```text
Y900 13 (TB522FU) 글로벌롬 키트 v7로 이 PC를 준비해 줘. 모든 안내와 보고는 한국어로, 초보자가 알아듣게 짧게 해 줘.

[받기]
1. 공개 저장소를 받는다: git clone -b ccr-e8eb0a40-hungku https://github.com/KongSak-Kr/ml-gate.git
   git이 없으면 https://github.com/KongSak-Kr/ml-gate/archive/refs/heads/ccr-e8eb0a40-hungku.zip 을 받아 푼다.
2. ml-gate\y900-guide\Y900_GlobalROM_Kit_v7 폴더의 내용 전체를 C:\Y900Kit 에 복사한다(짧은 경로가 필요함 · C:\Y900Kit\START_HERE.html 이 바로 보이게). C:\Y900Kit가 이미 있으면 덮어쓰지 말고 먼저 나에게 물어본다.
3. C:\Y900Kit 의 AI_GUIDE.md 와 HANDOFF.md 를 끝까지 읽고 그 규칙을 따른다. ml-gate\y900-guide\HOME_PC_PROMPT.md 의 "2. 지금까지의 상태"와 ml-gate\y900-guide\research\2026-12-17_tablet_baseline.md(태블릿 실물 기준값 전체)도 읽는다.

[PC 준비 · 태블릿에 쓰지 않는 작업만]
4. C:\Y900Kit 에서 차례로 실행한다. 종료 코드 0 성공, 2 안내 후 중단(메시지대로 해결), 1 예상 못 한 오류(logs\ 확인).
   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\status.ps1 -Auto
   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\setup_pc.ps1 -Auto
   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\get_rom.ps1 -Auto
   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\check_rom.ps1 -Auto
   마지막에 status.ps1 -Auto 로 다시 확인하고, 남은 일을 표로 보고한다.
5. 롬 자동 다운로드가 막히면 스크립트가 알려 주는 브라우저 주소를 나에게 알려 주고, 받은 파일을 어디에 두는지 안내한다.

[절대 규칙 · 내가 요청해도 하지 않는다]
- 태블릿에 쓰거나 모드를 바꾸는 작업은 하지 마: lapiSwitch 버튼 대신 누르기, adb reboot, fastboot, EDL 도구, 부트로더, DeviceInfo 수정, keybox 설치 전부 금지.
- 사전 점검(preflight)의 중단 기준을 완화하거나 우회하지 마. device.toml은 deviceinfo_write 한 줄 말고는 건드리지 마.
- 클라우드 세션에서 확인한 사실(HANDOFF 1절)과 다른 결과가 나오면 고치기 전에 나한테 먼저 알려줘.
- 4_RUN_LAPISWITCH의 무결성 질문과 '시작'에는 내가 직접 답한다. 대신 답하거나 어떤 답을 넣으라고 정해 주지 않는다.
- 키트 파일을 고쳐야 하면 먼저 나에게 묻는다. 고치게 되면 새 버전 번호(키트 폴더·ZIP·매뉴얼 HTML)로 만들고 이전 버전은 덮어쓰지 않으며, START_HERE.html 맨 아래 변경 기록과 수정마다 한 줄 이유를 남기고, 같은 브랜치에 커밋·푸시한다.

[태블릿을 연결한 뒤]
6. 내가 USB 디버깅을 켜고 연결했다고 하면 preflight.ps1 -Auto(읽기 전용)를 실행하고 결과를 설명한다. [중단]이 있으면 멈추고 해결 방법만 설명한다.
7. 통과하면 AI_GUIDE.md "사람에게 넘기기"대로 안내하고 기다린다.
```

## 2. 지금까지의 상태 (2026-12-17 기준)

새 세션은 이전 대화의 기억이 없습니다. AI는 이 절을 읽고 이어서 진행합니다.

**태블릿 실물 (2026-12-17 사용자 사진으로 확인)**

사진 5장의 모든 수치는 `research/2026-12-17_tablet_baseline.md`에 있다. 아래는 요약.

| 항목 | 값 |
|---|---|
| 모델 | TB522FU · LenovoTab LEGION Y900 13 · 512GB · RAM 16GB |
| 빌드 번호 | `TB522FU_CN_OPEN_USER_Q00012.0_A16_ZUXOS_2.0.15.026_ST_260825` |
| 판단 | 빌드 날짜 260825 ≤ 상한 261125 → 통과 (키트 표의 "ZUXOS 2.0.15.026 (260825)"와 같음) |
| 빌드 지문 (DRM Info 화면) | `Lenovo/TB522FU_PRC/TB522FU:16/BQ2A.250831.001/15.026.260825C:user/release-keys` → 사전 점검이 읽을 값 `15.026.260825C` (common.ps1 `Read-BuildDate` 정규식과 맞음, 날짜 260825 ≤ 261125) |
| Android | 16 |
| Android 보안 업데이트 | 2026-08-05 (화면 표시값 · vendor 패치는 preflight가 따로 읽음) |
| 커널 | 6.6.102-android15-8 · 2025-10-29 빌드 |
| Wi-Fi | 사진 기준 꺼진 상태 |
| 개발자 옵션 "Automatic system updates" | 메뉴 없음 (사용자 확인). 대신 시스템 업데이트 메뉴 설정 + Wi-Fi 최소화 + preflight 설치 대기 업데이트 검사 |
| 내수롬 Strong | ✗ (이 기기·이 빌드에서 확인). 전환 뒤 Strong ✗는 원래부터였음 |

**진행 상황 (START_HERE 단계)**

| 단계 | 상태 |
|---|---|
| 4. 빌드 번호 사진 | 완료 |
| 4·5. 자동 업데이트 끄기 (시스템 업데이트 메뉴 + 개발자 옵션 "Automatic system updates") | 완료 (전환 직전 사전 점검에서 설치 대기 업데이트 표시 없음) |
| 5. USB 디버깅 | 완료 |
| 6. 무결성 기준값 (임시 구글 계정 · Play Integrity API Checker) | 완료 2026-12-17: **Basic ✓ · Device ✓ · Strong ✗** (내수롬 2.0.15.026, 사진 보관) → 통과. 4_RUN 질문에 사람이 `통과`로 답할 근거 |
| 6. DRM Info 사진 | 완료 2026-12-17: Widevine **L1** · System ID **40417** · 버전 19.0.1@AV1A.251022.001 · HDCP 2.3 · OEMCrypto 19 · Play Integrity "Meets Integrity (Passed)". 전환 뒤(9단계) 이 값과 비교 |
| 6. Wi-Fi 끄기 · 구글 계정 삭제 | Wi-Fi 끔. 임시 구글 계정은 지우지 않고 진행 (기기 주인 결정) |
| 7. 사전 점검 · 4_RUN_LAPISWITCH | 완료 2026-12-17: 중단·주의 0개 |
| 8. 설치 | **완료 2026-12-17** (아래 "전환 결과") |
| 9. 완료 확인 | 첫 설정 화면까지 부팅. 무결성은 전환 전과 같음(사용자 확인) |

**전환 결과 (2026-12-17 · 성공)**

| 항목 | 값 |
|---|---|
| 롬 | 내수 2.0.15.026 (260825) → ROW 18.5.11.047 (260828) |
| 도구 | 키트 v6 · lapiSwitch `d836a89` (`deviceinfo_write = true` 1줄 수정) |
| 부트로더 | 잠금 상태 그대로 (언락 없음) |
| DeviceInfo 덤프 리허설 | 하지 않음 |
| 국가 코드 / 롤백 인덱스 | KR (CN → KR, 다시 읽어 검증됨) / 초기화 |
| PC · 연결 | AMD 미니PC (Windows 11 빌드 26300) · C to C 케이블 |
| 걸린 시간 | 시작부터 완료까지 약 3분, 오류 없음 |
| Play 무결성 | 전환 전과 같음 (사용자 확인) |

**기기 주인이 정한 것** (전환 전 기준)

- 부트로더는 잠근 채로 진행한다. 언락은 정말 필요할 때만, 기기 주인이 따로 조사한 뒤 정한다.
- lapiSwitch 국가는 "유지"가 기본이다. → 전환할 때 KR로 정함(키트 v7부터는 KR과 "변경 안 함" 중에서 고름).
- 무결성 확인을 못 했을 때만 `기준값 없이 진행`을 정확히 입력해서 진행할 수 있다.
- Basic ✓ · Device ✗면 멈추고, 커뮤니티에서 정상 기기 결과를 확인한 뒤 판매자에게 문의한다.
- 무결성 확인에는 임시 구글 계정을 쓰고, 전환 전에 계정을 지운다.
- 은행·결제 앱을 쓸 예정이다. 전환 뒤 Strong은 ✗가 예상되고, Basic·Device가 깨진 보고도 2건 있다는 점을 숨기지 않는다.

**작업 방식 (기기 주인 지시)**

- 중요한 검증은 Fable 5.2 High, 버그 수정은 Opus 5.5 High로 한다. 위험성이 높은 요소는 Fable 5.2 High로 교차검증한다.
- 키트를 바꾸면 Fable 5.2와 GPT-Astra 6.3(Codex CLI, 모델 `gpt-6.3-astra`, 읽기 전용 `-s read-only`)에게 검토를 받는다. 그 PC에 Codex가 없으면 기기 주인에게 알린다.

**이 PC에만 있고 git에 없는 것**

`C:\Y900`(롬 27GB, lapiSwitch 빌드 5.3GB, platform-tools, usb_driver)은 용량 때문에 올리지 않았습니다. 작업용 PC에서 `setup_pc` · `get_rom`이 다시 만듭니다.
