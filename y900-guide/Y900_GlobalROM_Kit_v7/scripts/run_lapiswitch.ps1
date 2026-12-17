# 4_RUN_LAPISWITCH (매뉴얼 7·8단계): 사전 점검 → 확인 → lapiSwitch 실행 → (작업 중) PC 잠들기 방지 → (종료 후) 백업 복사
# 이 스크립트는 태블릿에 쓰지 않습니다. 설치 버튼은 lapiSwitch 화면에서 사람이 직접 누릅니다.
param([switch]$Auto)
$global:KitAuto = [bool]$Auto
. (Join-Path $PSScriptRoot 'common.ps1')
$log = Start-KitLog 'run_lapiswitch'

try {
    Head 'Y900 글로벌롬 키트 v7 · 4_RUN_LAPISWITCH · lapiSwitch 실행 (매뉴얼 7·8단계)'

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
        Say '무결성 기준값 확인(START_HERE 6단계)은 사람이 했는지 물어보세요. 이 점검은 그것을 확인하지 못합니다.'
        Wait-Exit 0
    }

    # 1-2. 작업 전 Play 무결성 (v6). adb로는 확인할 수 없으므로 사람이 본 결과를 입력받아 기록만 함.
    # 사람이 키보드로 답해야 함: 입력이 파이프·파일로 들어오면(자동화가 대신 답하는 경우) 멈춤.
    if ([Console]::IsInputRedirected) {
        Write-Host '입력이 키보드가 아닙니다. 이 단계는 사람이 4_RUN_LAPISWITCH.bat를 더블클릭해서 직접 답해야 합니다.' -ForegroundColor Red
        Write-Host 'lapiSwitch는 열지 않았습니다. 태블릿에는 아무 변화가 없습니다.'
        $global:KitAuto = $true   # 종료 대기(Read-Host)도 리디렉션된 입력을 기다리지 않게
        Wait-Exit 2
    }
    New-Item -ItemType Directory -Path $RecDir -Force | Out-Null
    $intLog = Join-Path $RecDir 'integrity_history.txt'
    Write-Host ''
    Write-Host '  작업 전 Play 무결성 확인 (START_HERE 6단계)' -ForegroundColor Cyan
    Write-Host '  내수롬 상태에서 Play Integrity API Checker로 본 결과를 아래 낱말 그대로 입력하세요.'
    Write-Host '    통과 = Basic과 Device가 둘 다 통과 (Strong은 통과든 실패든 여기서는 판단에 넣지 않음)'
    Write-Host '    실패 = Basic이나 Device 중 하나라도 실패'
    Write-Host '    못함 = 확인 자체를 하지 못함'
    Write-Host ''
    $raw = Read-Host "결과를 입력하세요 (통과 / 실패 / 못함)"
    if ($null -eq $raw) { $raw = '' }
    # 입력 원문을 글자 그대로(Ordinal) 비교. 앞뒤 공백·대문자·보이지 않는 문자가 붙으면 '알 수 없는 입력'으로 멈춤.
    function Test-Word([string]$a, [string[]]$words) { foreach ($w in $words) { if ([string]::Equals($a, $w, [StringComparison]::Ordinal)) { return $true } }; return $false }
    $now = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    $shown = $raw.Replace("`r", '').Replace("`n", ' ')
    if (Test-Word $raw @('통과', 'pass')) {
        Add-Content -LiteralPath $intLog -Value "$now 전환 전 무결성(사람이 답함): 통과 [입력: $shown]" -Encoding UTF8
        Ok '기록했습니다: 통과'
    } elseif (Test-Word $raw @('못함', 'skip')) {
        Write-Host ''
        Write-Host '무결성 결과를 확인하지 못했다면 START_HERE 6단계의 "확인을 못 했다면"을 먼저 보세요.' -ForegroundColor Yellow
        Write-Host '그래도 확인할 수 없고 기기 주인이 기준값 없이 진행하기로 정했다면, 다음 문장을 앞뒤 공백 없이 그대로 입력하세요: 기준값 없이 진행'
        $ans2 = Read-Host "입력 (그 밖의 입력은 취소)"
        if ([string]::Equals($ans2, '기준값 없이 진행', [StringComparison]::Ordinal)) {
            Add-Content -LiteralPath $intLog -Value "$now 전환 전 무결성(사람이 답함): 못함 - 기준값 없이 진행" -Encoding UTF8
            Warn '기록했습니다: 기준값 없이 진행. 전환 뒤 무결성이 깨져도 원인을 구분할 수 없습니다.'
        } else {
            Add-Content -LiteralPath $intLog -Value "$now 전환 전 무결성(사람이 답함): 못함 - 취소" -Encoding UTF8
            Say '취소했습니다. lapiSwitch는 열지 않았습니다. 태블릿에는 아무 변화가 없습니다.'
            Wait-Exit 2
        }
    } else {
        # '실패'와 그 밖의 모든 입력: 예외 없이 멈춤
        $kind = if (Test-Word $raw @('실패', 'fail')) { '실패' } else { '알 수 없는 입력' }
        Add-Content -LiteralPath $intLog -Value "$now 전환 전 무결성(사람이 답함): $kind [입력: $shown]" -Encoding UTF8
        Write-Host ''
        if ($kind -eq '실패') {
            Write-Host '설치하지 않습니다. 결과 화면과 빌드 번호 사진을 보관하세요.' -ForegroundColor Red
            Write-Host '  Basic 실패 → 판매자에게 교환·환불을 문의하세요.'
            Write-Host '  Basic 통과 · Device 실패 → 먼저 커뮤니티에서 정상 Y900 13 내수롬이 Device를 통과하는지 확인하고, 그렇다면 판매자에게 문의하세요.'
        } else {
            Write-Host "'통과', '실패', '못함' 중 하나를 앞뒤 공백 없이 그대로 입력해야 합니다. 실패였다면 설치하지 마세요. 4_RUN_LAPISWITCH.bat를 다시 실행하세요." -ForegroundColor Red
        }
        Write-Host 'lapiSwitch는 열지 않았습니다. 태블릿에는 아무 변화가 없습니다.'
        Wait-Exit 2
    }

    # 2. 사람 확인
    Write-Host ''
    Write-Host '  시작 전 마지막 확인' -ForegroundColor Cyan
    Write-Host '  1. 태블릿의 사진·앱·계정이 모두 지워집니다.'
    Write-Host '  2. 설치가 끝날 때까지 USB 케이블, PC, 태블릿에 손대지 않습니다. 다른 USB 장치도 꽂거나 빼지 않습니다.'
    Write-Host '  3. 이 창은 작업 중 PC가 잠들지 않게 지킵니다. 닫지 마세요.'
    Write-Host '  4. lapiSwitch 값: 펌웨어 플래싱(리전 변경) / 폴더 붙여넣기 / 롤백 초기화'
    Write-Host "     국가: KR 또는 '변경 안 함(유지)'. 차이와 위험은 START_HERE.html 8단계. 6_CHECK_BACKUP.bat를 돌렸는데 '유지'를 권했으면 유지"
    Write-Host '  5. 연결 대기 화면이 1분 넘게 안 넘어가면 START_HERE.html의 "비상 카드"를 봅니다.'
    Write-Host '  6. 오류가 나면 케이블을 뽑지 말고 화면을 사진 찍은 뒤 5_DIAGNOSE.bat를 실행합니다.'
    Write-Host '  7. 전환 뒤 앱 인증(Play 무결성 Basic/Device)이 깨졌다는 보고가 2건 있습니다(1건은 lapiSwitch만 썼다고 함 · 세부 미확인). 깨지면 이 키트 규칙 안에서는 고칠 방법이 없습니다.' -ForegroundColor Yellow
    Write-Host '     Strong은 이 글로벌롬에서 원래 안 됩니다(보안 패치 날짜). 은행·결제 앱이 안 될 수 있습니다.' -ForegroundColor Yellow
    Write-Host "  8. 태블릿에 '업데이트 설치됨/다시 시작' 알림이 없고, 설정에서 구글 계정을 삭제했습니다(남겨 뒀다면 그 계정의 아이디·비밀번호를 압니다)."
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
    Say "lapiSwitch가 '연결 확인 중'에서 안 넘어가면 태블릿 화면을 보세요. USB 디버깅 허용 창이 한 번 더 뜹니다 (lapiSwitch는 사전 점검과 다른 인증 키를 씁니다)."
    Say '화면 캡처를 하면 복사해 둔 롬 경로가 지워집니다. 그때는 위에 나온 경로를 다시 복사하세요.'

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
    Say '다음: START_HERE.html 9단계(완료 확인 · 무결성 다시 확인).'
    Wait-Exit 0
} catch {
    Write-Host ''
    Write-Host ('[STOP] ' + $_.Exception.Message) -ForegroundColor Red
    Say "기록 파일: $log"
    Wait-Exit 2
}
