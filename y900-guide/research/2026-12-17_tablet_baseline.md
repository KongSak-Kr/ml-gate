# TB522FU 실물 기준값 기록 (전환 전 · 2026-12-17)

기기 주인이 태블릿 화면을 휴대폰으로 찍어 올린 사진 5장에서 옮겨 적은 값이다. 사진 원본은 기기 주인이 보관한다.
전환 뒤 START_HERE 9단계에서 이 값과 비교한다. 시리얼·IMEI는 사진에 없고 여기에도 적지 않는다.

## 1. 설정 → 태블릿 정보 (사진 1)

| 항목 | 값 |
|---|---|
| Device name | LenovoTab LEGION Y900 13 |
| System update | Version 2.0.15.026 |
| Model & hardware | TB522FU |
| CPU | Snapdragon® 8 Elite Mobile Platform |
| Storage | Available: 469 GB/512 GB |
| RAM | 16 GB+5 GB (RAM Expansion) |
| Software version | ZUXOS 2.0.15.026 Stable version |
| Android version | 16 |

## 2. 설정 → 태블릿 정보 → Android version (사진 2)

| 항목 | 값 |
|---|---|
| Android version | 16 |
| Android security update | August 5, 2026 |
| Kernel version | `6.6.102-android15-8-gab8eb70a71b8-ab14350911-4k` #1 Wed Oct 29 03:52:55 UTC 2025 |
| Build number | `TB522FU_CN_OPEN_USER_Q00012.0_A16_ZUXOS_2.0.15.026_ST_260825` |

판단: `_ST_` 뒤 날짜 260825 ≤ 허용 상한 261125 → 통과. 키트 START_HERE 4단계 표의 "ZUXOS 2.0.15.026 (260825) 통과"와 같다.

## 3. Play Integrity API Checker (사진 3 · 2026-12-17 목)

| 항목 | 결과 |
|---|---|
| MEETS_BASIC_INTEGRITY | ✓ |
| MEETS_DEVICE_INTEGRITY | ✓ |
| MEETS_STRONG_INTEGRITY | ✗ |

판단: Basic ✓ · Device ✓ → 무결성 기준값 통과(START_HERE 6단계). 4_RUN_LAPISWITCH 첫 질문에 사람이 `통과`로 답할 근거.
Strong ✗: 내수롬에서도 이미 ✗임을 이 기기에서 처음 확인(그동안 "내수롬 Strong 미확인"). 전환 뒤 Strong ✗는 새로 잃는 것이 아니다.
확인에는 임시 구글 계정을 썼다(Wi-Fi는 이때만 켬).

## 4. DRM Info (사진 4·5 · 오후 6:32)

**요약 칩:** Build BQ2A · SoC SM8750P · Display 4K · 144 Hz · HDR · Widevine L1

**Hardware**

| 항목 | 값 |
|---|---|
| Model | LENOVO TB522FU |
| Brand | Lenovo |
| Hardware | qcom |
| SoC Manufacturer | QTI |
| SoC Model | SM8750P |
| Total Memory (RAM) | 16 GB (15.0 GB available) |
| Supported ABI | arm64-v8a |

**System & OS**

| 항목 | 값 |
|---|---|
| Build | `TB522FU_CN_OPEN_USER_Q00012.0_A16_ZUXOS_2.0.15.026_ST_260825` |
| Build Type | user |
| Build Fingerprint | `Lenovo/TB522FU_PRC/TB522FU:16/BQ2A.250831.001/15.026.260825C:user/release-keys` |
| SDK Level | 36 |
| SDK Level Full | 3600000 |
| Release or Codename | 16 |
| Release Channel | Stable (GA) |
| Security Patch | 2026-08-05 |
| Play Integrity | Meets Integrity (Passed) |

사전 점검(`common.ps1` `Read-BuildDate`, 정규식 `/(\d+\.\d+\.(\d{6})([A-Z])):user/`)이 읽을 값: `15.026.260825C` → 날짜 260825, 글자 C → 허용 범위 안. (사전 점검은 `ro.system_ext.build.fingerprint`를 먼저 읽으므로 실제 값은 preflight 기록으로 다시 확인한다.)

**Widevine CDM** (전환 뒤 비교 핵심)

| 항목 | 값 |
|---|---|
| Vendor | com.google.android.widevine |
| Version | 19.0.1@AV1A.251022.001 |
| Max HDCP Level Supported | HDCP 2.3 |
| Current HDCP Level | No Digital Output |
| **System ID** | **40417** |
| **Security Level** | **L1** |
| Max Number of Sessions | 30 |
| OEM Crypto API Version | 19 |
| Algorithms | AES/CBC/NoPadding,HmacSHA256 |

**ClearKey CDM**

| 항목 | 값 |
|---|---|
| Vendor | Google |
| Version | 14 |
| Max HDCP Level Supported | No Digital Output |
| Current HDCP Level | None |
| Max Number of Sessions | 10 |

**Media & Display**

| 항목 | 값 |
|---|---|
| Display Resolution | 2560 × 3840 (4K) |
| Supported Refresh Rate | 30 · 60 · 90 · 120 · 144 Hz |
| Seamless Refresh Rates | 30 · 90 · 120 · 144 Hz |
| Wide Color Gamut | Supported |
| Supported HDR Types | Dolby Vision · HDR10 · HLG |
| Hardware Decoder | audio/alac · audio/amr-wb+ · audio/amr-wb-plus · audio/dsd · audio/flac · audio/mp4a-latm · audio/x-ape · audio/x-ms-wma · video/av01 · video/avc · video/dolby-vision · video/hevc · video/x-vnd.on2.vp9 |
| Secure Decoder | video/av01 · video/avc · video/dolby-vision · video/hevc · video/x-vnd.on2.vp9 |
| Hardware Encoder | audio/3gpp · audio/amr-wb · audio/mp4a-latm · image/vnd.android.heic · video/avc · video/dolby-vision · video/hevc |

**Audio & Surround Formats**

| 항목 | 값 |
|---|---|
| Spatial Audio | Not Supported |
| Head Tracking | Not Supported |

## 5. 사용자가 말로 알려 준 것

- 개발자 옵션에 "Automatic system updates"(자동 시스템 업데이트) 메뉴가 없다. 대신 시스템 업데이트 메뉴의 자동 다운로드·설치 끄기, Wi-Fi 최소화, 사전 점검의 "설치 대기 업데이트" 검사로 막는다.
- 임시 구글 계정 삭제를 권했다(초기화 보호 대비). 처리 여부는 기기 주인이 확인한다.

## 6. 전환 뒤 비교할 항목 (START_HERE 9단계)

| 항목 | 전환 전 | 기대 |
|---|---|---|
| Basic | ✓ | ✓ 유지 |
| Device | ✓ | ✓ 유지 (깨진 보고 2건 · 깨지면 키트 규칙 안에서 고칠 방법 없음) |
| Strong | ✗ | ✗ (롬 047 boot·vendor 패치 2025-06-05) |
| Widevine Security Level | L1 | L1 유지 |
| Widevine System ID | 40417 | 40417 유지 |

## 7. 전환 후 (2026-12-18 · 사용자 말로 보고)

- 글로벌롬 전환 완료(집 PC).
- "전환 후 확인 대부분 했음, 그대로임" — 위 6절 비교 항목이 전환 전과 같다는 보고. 항목별 수치·사진은 아직 받지 않았고, 어떤 항목을 안 했는지도 미확인.
- 물리 키보드: 한글을 빨리 치고 엔터를 누르면 보내기 대신 줄바꿈이 되는 증상(여러 앱 공통). 물리 키보드 설정은 alphabet·한국어 모두 "자동: 영어(미국)" 배열 — 정상. 원인은 키보드 앱(입력기)의 조합 중 엔터 처리로 추정, 앱 이름 확인 중.
