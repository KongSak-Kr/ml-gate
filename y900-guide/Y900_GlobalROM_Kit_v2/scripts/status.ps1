# 현재 준비 상태 확인 (읽기만 함). AI가 진행 상황을 볼 때도 씁니다.
param([switch]$Auto)
$global:KitAuto = [bool]$Auto
. (Join-Path $PSScriptRoot 'common.ps1')

$rows = @()
function Row([string]$name, [bool]$ok, [string]$detail) {
    $script:rows += [pscustomobject]@{ 항목 = $name; 상태 = $(if ($ok) { 'OK' } else { '필요' }); 내용 = $detail }
}

$free = Get-FreeGB 'C'
Row 'C드라이브 여유 공간' ($free -ge 35) "${free}GB"
$z = Find-7z;     Row '7-Zip' ([bool]$z) "$z"
$vc = Find-VcTools; Row 'Build Tools (C++)' ([bool]$vc) "$vc"
$cg = Find-Cargo; Row 'Rust (cargo)' ([bool]$cg) "$cg"
$ad = Test-Path -LiteralPath $Adb; Row 'adb (사전 점검용)' $ad $(if ($ad) { $Adb } else { '1_SETUP_PC.bat 실행 필요' })
$ud = Test-Path -LiteralPath (Join-Path $UsbDrvDir 'android_winusb.inf'); Row 'Google USB 드라이버 (비상용)' $ud $(if ($ud) { $UsbDrvDir } else { '선택 사항 · 1_SETUP_PC.bat 재실행' })
$qd = Test-QcomDriver; Row 'Qualcomm USB 드라이버' $qd $(if ($qd) { '설치됨' } else { 'lapiSwitch 기기 화면에서 설치 (태블릿 연결 후)' })
$lb = Test-LapiBuilt; Row 'lapiSwitch (수정 빌드)' $lb $(if ($lb) { $LapiExe } else { '1_SETUP_PC.bat 실행 필요' })
$romOk = $false; $romDetail = '2_GET_ROM.bat 실행 필요'
foreach ($d in @(Find-ImageDirs $RomDir)) {
    try { $r = Test-RomImage $d; $romOk = $true; $romDetail = "$($r.Path) ($($r.Region), $($r.SizeGB)GB)"; break } catch { $romDetail = "$d : $($_.Exception.Message)" }
}
Row '글로벌롬 image 폴더' $romOk $romDetail

Head 'Y900 글로벌롬 키트 v2 · 준비 상태'
$rows | Format-Table -AutoSize -Wrap | Out-String -Width 200 | Write-Host
$required = @($rows | Where-Object { $_.상태 -ne 'OK' -and $_.항목 -notmatch '비상용|Qualcomm' })
if ($required.Count -eq 0) {
    Ok 'PC 쪽 준비 완료. 태블릿이 오면 START_HERE.html 4단계부터 진행하세요.'
    Wait-Exit 0
} else {
    Warn '아직 필요한 항목이 있습니다.'
    Wait-Exit 2
}
