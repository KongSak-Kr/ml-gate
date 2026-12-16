# 4단계: 사전 점검 → 확인 → lapiSwitch 실행 → (작업 중) PC 잠들기 방지 → (종료 후) 백업 복사
# 이 스크립트는 태블릿에 쓰지 않습니다. 설치 버튼은 lapiSwitch 화면에서 사람이 직접 누릅니다.
param([switch]$Auto)
$global:KitAuto = [bool]$Auto
. (Join-Path $PSScriptRoot 'common.ps1')
$log = Start-KitLog 'run_lapiswitch'

try {
    Head 'Y900 글로벌롬 키트 v5 · 4단계 lapiSwitch 실행'

    # 1. 사전 점검 (읽기 전용 게이트)
    $pf = Join-Path $PSScriptRoot 'preflight.ps1'
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $pf -Auto
    if ($LASTEXITCODE -ne 0) {
        Write-Host ''
        Write-Host '사전 점검에서 [중단] 항목이 나왔습니다. 위의 빨간 줄을 해결한 뒤 다시 실행하세요.' -ForegroundColor Red
        Write-Host 'lapiSwitch는 열지 않았습니다. 태블릿에는 아무 변화가 없습니다.'
        Wait-Exit 2
    }

    if ($global:KitAuto) {
        Ok '사전 점검 통과. 여기서부터는 사람이 4_RUN_LAPISWITCH.bat를 직접 더블클릭해서 진행합니다.'
        Wait-Exit 0
    }

    # 2. 사람 확인
    Write-Host ''
    Write-Host '  시작 전 마지막 확인' -ForegroundColor Cyan
    Write-Host '  1. 태블릿의 사진·앱·계정이 모두 지워집니다.'
    Write-Host '  2. 설치가 끝날 때까지 USB 케이블, PC, 태블릿에 손대지 않습니다. 다른 USB 장치도 꽂거나 빼지 않습니다.'
    Write-Host '  3. 이 창은 작업 중 PC가 잠들지 않게 지킵니다. 닫지 마세요.'
    Write-Host '  4. lapiSwitch 값: 펌웨어 플래싱(리전 변경) / 폴더 붙여넣기 / 롤백 초기화'
    Write-Host "     국가: 6_CHECK_BACKUP.bat가 'KR 선택 가능'이라고 했을 때만 KR, 그 밖에는 '유지'"
    Write-Host '  5. 연결 대기 화면이 1분 넘게 안 넘어가면 START_HERE.html의 "비상 카드"를 봅니다.'
    Write-Host '  6. 오류가 나면 케이블을 뽑지 말고 화면을 사진 찍은 뒤 5_DIAGNOSE.bat를 실행합니다.'
    Write-Host ''
    $typed = Read-Host "위 내용을 이해했으면 '시작'이라고 입력하세요 (그 밖의 입력은 취소)"
    if (@('시작', 'start') -notcontains $typed.Trim().ToLower()) { Say '취소했습니다. 아무것도 바뀌지 않았습니다.'; Wait-Exit 2 }

    # 3. 롬 경로 복사, 실행
    # 사전 점검과 같은 폴더(검사를 통과한 첫 번째 image 폴더)를 씀
    $romPath = $null
    foreach ($d in @(Find-ImageDirs $RomDir)) { try { $romPath = (Test-RomImage $d).Path; break } catch { } }
    if ($romPath) {
        if (Copy-Path $romPath) { Ok "롬 폴더 경로를 클립보드에 복사했습니다: $romPath" }
    } else { Warn '검사를 통과한 롬 폴더를 찾지 못했습니다. lapiSwitch에서 폴더를 직접 고르세요.' }

    Add-Type -Namespace Y900Kit -Name Power -MemberDefinition '[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);'
    $AWAKE_ON  = [uint32]2147483651   # ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED (0x80000003)
    $AWAKE_OFF = [uint32]2147483648   # ES_CONTINUOUS (0x80000000) = 원래대로

    $started = Get-Date
    $proc = Start-Process -FilePath $LapiExe -WorkingDirectory (Split-Path -Parent $LapiExe) -PassThru
    [void][Y900Kit.Power]::SetThreadExecutionState($AWAKE_ON)
    Ok 'lapiSwitch를 열었습니다. 작업이 끝나고 lapiSwitch를 닫을 때까지 PC 잠들기를 막습니다.'
    Write-Host '이 창은 닫지 마세요. (최소화는 괜찮아요)' -ForegroundColor Yellow

    try { $proc.WaitForExit() } finally { [void][Y900Kit.Power]::SetThreadExecutionState($AWAKE_OFF) }
    $ended = Get-Date

    # 4. 작업 기록과 백업 복사 (원본은 그대로 둠)
    New-Item -ItemType Directory -Path $RecDir -Force | Out-Null
    $stamp = $ended.ToString('yyyyMMdd_HHmmss')
    if (Test-Path -LiteralPath $LapiData) {
        $dest = Join-Path $RecDir "lapiSwitch_data_$stamp"
        Copy-Item -LiteralPath $LapiData -Destination $dest -Recurse
        Ok "lapiSwitch 기록·백업을 복사했습니다: $dest"
        Say '원본(%LOCALAPPDATA%\lapiSwitch)은 지우지 마세요. 이 복사본은 USB나 클라우드에도 한 부 더 보관하세요.'
    } else { Warn 'lapiSwitch 데이터 폴더가 없습니다 (작업을 시작하지 않았다면 정상).' }
    $mins = [math]::Round(($ended - $started).TotalMinutes, 1)
    $note = "lapiSwitch 실행 $($started.ToString('s')) ~ $($ended.ToString('s')) ($mins 분)"
    Add-Content -LiteralPath (Join-Path $RecDir 'run_history.txt') -Value $note -Encoding UTF8
    Ok $note
    Say '다음: START_HERE.html 8단계(완료 확인).'
    Wait-Exit 0
} catch {
    Write-Host ''
    Write-Host ('[STOP] ' + $_.Exception.Message) -ForegroundColor Red
    Say "기록 파일: $log"
    Wait-Exit 2
}
