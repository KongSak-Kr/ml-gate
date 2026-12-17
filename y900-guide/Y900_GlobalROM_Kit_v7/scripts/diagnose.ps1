# 비상 진단 · 읽기 전용
# 태블릿이 지금 어떤 모드로 PC에 보이는지 장치 관리자 정보만 읽어서 알려 줍니다.
# 태블릿에 명령을 보내지 않습니다. lapiSwitch가 작업 중이어도 실행해도 됩니다.
param([switch]$Auto)
$global:KitAuto = [bool]$Auto
. (Join-Path $PSScriptRoot 'common.ps1')
$log = Start-KitLog 'diagnose'

try {
    Head 'Y900 글로벌롬 키트 v7 · 비상 진단 (읽기 전용)'
    Write-Host '먼저: USB 케이블을 뽑지 마세요. lapiSwitch 창을 닫지 마세요. 화면을 사진 찍어 두세요.' -ForegroundColor Yellow

    $usb = @(Get-TabletUsb)
    if ($usb.Count -eq 0) {
        Warn 'PC에 태블릿 관련 USB 장치가 보이지 않습니다.'
        Say '  - 태블릿 화면이 꺼져 있고 lapiSwitch가 "EDL 연결을 기다립니다"라면: 아직 전환 중일 수 있으니 3분까지 기다립니다.'
        Say '  - 레노버 로고가 반복된다면: 케이블을 PC 본체의 다른 포트로 옮겨 다시 꽂고 이 진단을 다시 실행합니다.'
    } else {
        $usb | Format-Table Mode, Status, Name -AutoSize -Wrap | Out-String -Width 200 | Write-Host
        foreach ($u in $usb) {
            switch -Wildcard ($u.Mode) {
                'EDL*' {
                    Say '▶ EDL(9008) 모드입니다. lapiSwitch의 [이어하기] 또는 [원본 복구]를 EDL 연결에서 진행할 수 있는 상태입니다.'
                }
                'CrashDump*' {
                    Say '▶ CrashDump(900E) 모드입니다. 디시 실패 사례와 같은 증상일 수 있습니다.'
                    Say '  다른 명령을 시도하지 말고, lapiSwitch 기록 폴더와 이 진단 결과를 챙겨 도움을 요청하세요.'
                    Say '  케이블은 그대로 두고 화면을 사진 찍으세요. %LOCALAPPDATA%\lapiSwitch\backup 폴더는 지우지 말고 USB 등에 복사만 해 두세요.'
                    Say '  이 상태에서는 lapiSwitch도 할 수 있는 일이 없습니다(9008만 엽니다). 디시 #25160은 AI 도움으로 데이터 손실 없이 복구됐습니다(전문가 수준의 명령이 필요했음).'
                    Say '  QFIL 같은 다른 도구로 직접 복구하지 마세요. QFIL의 rawprogram_unsparse0.xml로 복구한 사례는 persist가 지워졌고, 백업을 되돌려도 앱 인증(무결성)이 돌아오지 않았습니다(디시 26568).'
                }
                'Fastboot' {
                    Say '▶ Fastboot 모드입니다. lapiSwitch 작업 전이라면 태블릿 화면에서 START가 선택된 상태로 전원 버튼을 짧게 눌러 Android로 돌아갑니다.'
                    Say '  작업 도중이었다면 lapiSwitch 안내를 우선 따르세요.'
                }
                'ADB' { Say '▶ ADB 장치가 보입니다 (Android 또는 TWRP). lapiSwitch가 연결을 기다리는 중이면 곧 넘어갈 수 있습니다.' }
            }
            if ($u.Status -ne 'OK') {
                Write-Host "▶ 드라이버 문제: $($u.Name) [$($u.Mode)] 상태=$($u.Status)" -ForegroundColor Red
                if ($u.Mode -eq 'EDL (9008)') { Say '  Qualcomm USB 드라이버(qcwdfser.inf)가 필요합니다. 케이블과 lapiSwitch 창은 그대로 두고 1_SETUP_PC.bat를 다시 실행한 뒤, lapiSwitch의 [이어하기]를 쓰세요.'; Say '  그래도 같으면 장치 관리자에서 그 장치 → 드라이버 업데이트 → 자동 검색 → PC 재부팅.' }
                else { Say '  START_HERE.html 비상 카드의 "ADB 드라이버 수동 연결" 순서를 따르세요 (Google USB 드라이버 → Android ADB Interface).' }
            }
        }
    }

    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    New-Item -ItemType Directory -Path $RecDir -Force | Out-Null
    $rec = Join-Path $RecDir "diagnose_$stamp.txt"
    $recLines = @("Y900 키트 v7 비상 진단 $stamp ($((Get-Date).ToString('yyyy-MM-dd HH:mm:ss')))", '')
    if ($usb.Count -eq 0) { $recLines += '태블릿 관련 USB 장치 없음 (VID 05C6 / 17EF / 18D1)' }
    else { $recLines += "태블릿 관련 USB 장치 $($usb.Count)개"; $recLines += ($usb | Format-List | Out-String -Width 220) }
    [IO.File]::WriteAllLines($rec, [string[]]$recLines, (New-Object System.Text.UTF8Encoding($true)))
    Say "진단 기록: $rec"
    Say "lapiSwitch 로그: $LapiData\logs"
    Wait-Exit 0
} catch {
    Write-Host ('[STOP] ' + $_.Exception.Message) -ForegroundColor Red
    Wait-Exit 2
}
