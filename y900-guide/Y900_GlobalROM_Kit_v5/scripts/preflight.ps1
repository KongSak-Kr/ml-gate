# 사전 점검 (벽돌 방지 게이트) · 읽기 전용
# PC와 태블릿 상태를 확인만 합니다. 태블릿에는 아무것도 쓰지 않습니다.
# 사용한 adb 명령: devices, shell getprop, shell dumpsys battery, kill-server (모두 읽기·연결 정리)
# 결과: 0 = 통과(진행 가능), 2 = 하나 이상 [중단] 항목 있음
# v4: 활성 슬롯(ro.boot.slot_suffix, 이미 읽던 getprop 값)이 _a가 아니면 [중단]
param([switch]$Auto)
$global:KitAuto = [bool]$Auto
. (Join-Path $PSScriptRoot 'common.ps1')
$log = Start-KitLog 'preflight'

$checks = New-Object System.Collections.ArrayList
function Add-Check([string]$level, [string]$item, [string]$detail) {
    [void]$checks.Add([pscustomobject]@{ 결과 = $level; 항목 = $item; 내용 = $detail })
    $color = @{ '통과' = 'Green'; '주의' = 'Yellow'; '중단' = 'Red' }[$level]
    Write-Host ("[{0}] {1} - {2}" -f $level, $item, $detail) -ForegroundColor $color
}

try {
    Head 'Y900 글로벌롬 키트 v5 · 사전 점검 (벽돌 방지)'
    New-Item -ItemType Directory -Path $RecDir -Force | Out-Null

    # ===== PC =====
    Head 'PC'
    Add-Type -AssemblyName System.Windows.Forms
    $ps = [System.Windows.Forms.SystemInformation]::PowerStatus
    if ($ps.BatteryChargeStatus -match 'NoSystemBattery') { Add-Check '통과' '전원' '데스크톱(배터리 없음)' }
    elseif ($ps.PowerLineStatus -eq 'Online') { Add-Check '통과' '전원' '노트북 충전기 연결됨' }
    else { Add-Check '중단' '전원' '노트북이 배터리로 동작 중입니다. 충전기를 꽂으세요.' }

    if (Test-PendingReboot) { Add-Check '중단' 'Windows 재부팅 대기' '업데이트 때문에 재부팅이 예약돼 있습니다. 작업 중 강제 재부팅을 막으려면 먼저 PC를 재부팅하세요.' }
    else { Add-Check '통과' 'Windows 재부팅 대기' '없음' }

    $free = Get-FreeGB 'C'
    if ($free -lt 0) { Add-Check '주의' 'C드라이브 여유 공간' '확인 못 함' }
    elseif ($free -lt 10) { Add-Check '중단' 'C드라이브 여유 공간' "${free}GB (원본 백업 공간으로 10GB 이상 필요)" }
    else { Add-Check '통과' 'C드라이브 여유 공간' "${free}GB" }

    $bad = @()
    foreach ($n in 'fastboot','QFIL','QPSTServer','QPSTConfig','Software Fix','LMSA','Rescue and Smart Assistant','studio64','scrcpy','SmartSwitch','HiSuite','edl-ng','qdl','emulator','qemu-system-x86_64','qemu-system-aarch64') {
        if (Get-Process -Name $n -ErrorAction SilentlyContinue) { $bad += $n }
    }
    if ($bad.Count -gt 0) { Add-Check '중단' '충돌 프로그램' ('먼저 종료하세요: ' + ($bad -join ', ')) }
    else { Add-Check '통과' '충돌 프로그램' '없음' }

    if (Test-QcomDriver) { Add-Check '통과' 'Qualcomm USB 드라이버' '설치됨 (EDL 연결용)' }
    else { Add-Check '중단' 'Qualcomm USB 드라이버' '없음 (qcwdfser.inf). 1_SETUP_PC.bat를 다시 실행한 뒤 PC를 재부팅하세요.' }

    # ===== 키트 =====
    Head '키트'
    if (Test-LapiBuilt) { Add-Check '통과' 'lapiSwitch' '수정 빌드 확인 (deviceinfo_write = true, 나머지 원본)' }
    else { Add-Check '중단' 'lapiSwitch' '수정 빌드가 없습니다. 1_SETUP_PC.bat 실행.' }

    $rom = $null
    foreach ($d in @(Find-ImageDirs $RomDir)) { try { $rom = Test-RomImage $d; break } catch { } }
    if ($null -eq $rom) { Add-Check '중단' '글로벌롬' '검사 통과한 image 폴더가 없습니다. 2_GET_ROM.bat 실행.' }
    elseif ($rom.Region -ne 'ROW') { Add-Check '중단' '글로벌롬' "리전을 ROW로 확인하지 못했습니다: $($rom.Path)" }
    elseif ($rom.Path -notmatch [regex]::Escape('18.5.11.047')) { Add-Check '주의' '글로벌롬' "검증 기록이 있는 047 빌드가 아닙니다: $($rom.Path)" }
    else { Add-Check '통과' '글로벌롬' "$($rom.Path) ($($rom.SizeGB)GB, super $($rom.Super)개)" }

    # ===== 태블릿 (읽기 전용) =====
    Head '태블릿 (읽기만 함)'
    $dev = $null
    if (!(Test-Path -LiteralPath $Adb)) { Add-Check '중단' 'adb' "없음 ($Adb). 1_SETUP_PC.bat 다시 실행." }
    else {
        # adb devices가 adb 서버를 스스로 켬 ("* daemon ..." 줄에는 탭이 없어서 아래 필터가 무시함)
        $deadline = (Get-Date).AddSeconds(30)
        do {
            $lines = @((Invoke-AdbText @('devices')) -split "`n" | Where-Object { $_ -match "`t" })
            if ($lines.Count -gt 0 -and ($lines | Where-Object { $_ -match "`tdevice$" })) { break }
            Start-Sleep -Seconds 2
        } while ((Get-Date) -lt $deadline)

        if ($lines.Count -eq 0) { Add-Check '중단' '태블릿 연결' 'ADB로 보이는 기기가 없습니다. USB 디버깅을 켜고 데이터 케이블로 PC 본체에 직접 연결하세요.' }
        elseif ($lines.Count -gt 1) { Add-Check '중단' '태블릿 연결' "Android 기기가 $($lines.Count)대 연결돼 있습니다. 태블릿 1대만 연결하세요." }
        elseif ($lines[0] -match "`tunauthorized") { Add-Check '중단' '태블릿 연결' '태블릿 화면의 USB 디버깅 허용 창에서 [항상 허용] 체크 후 [허용]을 누르고 다시 실행하세요.' }
        elseif ($lines[0] -notmatch "`tdevice") { Add-Check '중단' '태블릿 연결' "상태: $($lines[0])" }
        else {
            Add-Check '통과' '태블릿 연결' 'ADB 연결됨 (1대)'
            function Prop([string]$n) { return (Invoke-AdbText @('shell', 'getprop', $n)) }
            $model = Prop 'ro.product.model'
            $device = Prop 'ro.product.device'
            $fp = Prop 'ro.system_ext.build.fingerprint'
            if (!$fp) { $fp = Prop 'ro.build.fingerprint' }
            $vbs = Prop 'ro.boot.verifiedbootstate'
            $locked = Prop 'ro.boot.flash.locked'
            $slot = Prop 'ro.boot.slot_suffix'
            $display = Prop 'ro.build.display.id'
            $bat = Invoke-AdbText @('shell', 'dumpsys', 'battery')
            $level = -1
            $mb = [regex]::Match($bat, 'level:\s*(\d+)')
            if ($mb.Success) { $level = [int]$mb.Groups[1].Value }

            $dev = [pscustomobject]@{ Model = $model; Device = $device; Fingerprint = $fp; Display = $display; VerifiedBoot = $vbs; FlashLocked = $locked; Slot = $slot; Battery = $level }

            if ($model -match 'TB522FU' -or $device -match 'TB522FU|mojito') { Add-Check '통과' '모델' "$model / $device" }
            else { Add-Check '중단' '모델' "TB522FU가 아닙니다: $model / $device" }

            # 활성 슬롯 (v4 새 게이트). lapiSwitch의 TWRP 준비는 슬롯과 상관없이 vbmeta_a만 지우고 vbmeta_b는 남김
            # (gpt.rs 295-313). 활성 슬롯이 _b이면 이 우회가 적용되지 않을 수 있음(미검증) → _a일 때만 진행.
            if ($slot -ceq '_a') { Add-Check '통과' '활성 슬롯' '_a' }
            else {
                $shown = if ($slot) { $slot } else { '읽지 못함' }
                Add-Check '중단' '활성 슬롯' "$shown - 이 키트는 활성 슬롯이 _a일 때만 진행합니다. _b에서는 lapiSwitch의 TWRP 준비가 제대로 적용되지 않을 수 있어요(검증 안 됨). 진행하지 말고 기기 주인과 상의하세요. (업데이트로 슬롯을 바꾸면 허용 범위 261125C를 넘을 수 있어서 이 키트는 업데이트를 권하지 않습니다.)"
            }

            $bd = Read-BuildDate $fp
            if ($null -eq $bd) { Add-Check '중단' '현재 롬 버전' "순정 빌드 번호를 읽지 못했습니다: $fp" }
            elseif ($bd.Letter -eq 'W') { Add-Check '중단' '현재 롬 버전' "이미 글로벌롬(ROW)입니다: $($bd.Incremental). 이 작업이 필요 없습니다." }
            elseif ($bd.Letter -ne 'C') { Add-Check '중단' '현재 롬 버전' "알 수 없는 리전 글자: $($bd.Incremental)" }
            elseif ($bd.Date -gt $MaxPrcDate) { Add-Check '중단' '현재 롬 버전' "$($bd.Incremental) - 허용 범위($MaxPrcDate C)보다 새 빌드입니다. lapiSwitch가 막습니다. 진행하지 마세요." }
            else { Add-Check '통과' '현재 롬 버전' "$($bd.Incremental) (허용 범위 $MaxPrcDate C 이하)" }

            if ($vbs -eq 'green') { Add-Check '통과' '부트로더' "잠김 (verifiedbootstate=green, flash.locked=$locked)" }
            else { Add-Check '주의' '부트로더' "verifiedbootstate=$vbs, flash.locked=$locked. 잠금 해제된 기기는 이 매뉴얼의 검증 범위 밖입니다." }

            if ($level -lt 0) { Add-Check '주의' '태블릿 배터리' '읽지 못함. 화면에서 직접 확인하세요 (70% 이상).' }
            elseif ($level -lt 50) { Add-Check '중단' '태블릿 배터리' "$level% (50% 미만). 충전 후 다시 실행하세요." }
            elseif ($level -lt 70) { Add-Check '주의' '태블릿 배터리' "$level% (70% 이상 권장)" }
            else { Add-Check '통과' '태블릿 배터리' "$level%" }
        }
        Stop-AdbServer
        Add-Check '통과' 'adb 서버 정리' 'lapiSwitch와 충돌하지 않도록 종료함'
    }

    # ADB 장치 드라이버 상태 (참고)
    $usb = @(Get-TabletUsb)
    $errUsb = @($usb | Where-Object { $_.Status -ne 'OK' })
    if ($errUsb.Count -gt 0) { Add-Check '주의' 'USB 장치 드라이버' ('드라이버 문제가 있는 장치: ' + (($errUsb | ForEach-Object { "$($_.Name) [$($_.Mode)]" }) -join ', ')) }

    # ===== 기록 =====
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $rec = Join-Path $RecDir "preflight_$stamp.txt"
    $lines = @("Y900 키트 v5 사전 점검 $stamp", '')
    $lines += ($checks | Format-Table -AutoSize -Wrap | Out-String -Width 220)
    if ($dev) { $lines += ''; $lines += '[태블릿 작업 전 상태]'; $lines += ($dev | Format-List | Out-String -Width 220) }
    if ($rom) { $lines += "[글로벌롬] $($rom.Path)"; $lines += "[롬 빌드 지문] $($rom.Fingerprint)" }
    [IO.File]::WriteAllLines($rec, $lines, (New-Object System.Text.UTF8Encoding($true)))

    $fails = @($checks | Where-Object { $_.결과 -eq '중단' })
    $warns = @($checks | Where-Object { $_.결과 -eq '주의' })
    Head '결과'
    Say "기록: $rec"
    if ($fails.Count -gt 0) {
        Write-Host "[중단] $($fails.Count)개 항목을 해결하기 전에는 진행하지 마세요." -ForegroundColor Red
        Wait-Exit 2
    }
    if ($warns.Count -gt 0) { Write-Host "[주의] $($warns.Count)개 항목을 읽고 이해한 뒤 진행하세요." -ForegroundColor Yellow }
    Ok '사전 점검 통과'
    Wait-Exit 0
} catch {
    Write-Host ''
    Write-Host ('[STOP] ' + $_.Exception.Message) -ForegroundColor Red
    try { Stop-AdbServer } catch { }
    Say "기록 파일: $log"
    Wait-Exit 2
}
