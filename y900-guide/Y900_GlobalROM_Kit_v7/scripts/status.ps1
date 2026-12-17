# 현재 준비 상태 확인 (읽기만 함). AI가 진행 상황을 볼 때도 씁니다.
param([switch]$Auto)
$global:KitAuto = [bool]$Auto
. (Join-Path $PSScriptRoot 'common.ps1')

$rows = @()
function Row([string]$name, [bool]$ok, [string]$detail) {
    $script:rows += [pscustomobject]@{ 항목 = $name; 상태 = $(if ($ok) { 'OK' } else { '필요' }); 내용 = $detail }
}

# 롬 검사를 먼저 함: 롬이 이미 준비됐으면 여유 공간 기준을 낮춤 (35GB → 10GB, 사전 점검의 백업 공간과 같음)
$romOk = $false; $romDetail = '2_GET_ROM.bat 실행 필요'
foreach ($d in @(Find-ImageDirs $RomDir)) {
    try { $r = Test-RomImage $d; $romOk = $true; $romDetail = "$($r.Path) ($($r.Region), $($r.SizeGB)GB)"; break } catch { $romDetail = "$d : $($_.Exception.Message)" }
}

$free = Get-FreeGB 'C'
if ($romOk) { $needGB = 10; $why = '원본 백업용' } else { $needGB = 35; $why = '롬 다운로드·압축 해제용' }
Row 'C드라이브 여유 공간' ($free -ge $needGB) "${free}GB (${why} ${needGB}GB 이상 필요)"
$z = Find-7z;     Row '7-Zip' ([bool]$z) "$z"
if (!$UsePortable) {
    $vc = Find-VcTools; Row 'Build Tools (C++)' ([bool]$vc) "$vc"
    $cg = Find-Cargo; Row 'Rust (cargo)' ([bool]$cg) "$cg"
}
$ad = Test-Path -LiteralPath $Adb; Row 'adb (사전 점검용)' $ad $(if ($ad) { $Adb } else { '1_SETUP_PC.bat 실행 필요' })
$ud = Test-Path -LiteralPath (Join-Path $UsbDrvDir 'android_winusb.inf'); Row 'Google USB 드라이버 (비상용)' $ud $(if ($ud) { $UsbDrvDir } else { '선택 사항 · 1_SETUP_PC.bat 재실행' })
$qd = Test-QcomDriver; Row 'Qualcomm USB 드라이버' $qd $(if ($qd) { '설치됨 (qcwdfser.inf)' } else { '1_SETUP_PC.bat를 다시 실행하세요 (예비 설치 포함) → PC 재부팅' })
$lb = Test-LapiBuilt; Row $(if ($UsePortable) { 'lapiSwitch (포터블)' } else { 'lapiSwitch (수정 빌드)' }) $lb $(if ($lb) { $LapiExe } else { '1_SETUP_PC.bat 실행 필요' })
Row '글로벌롬 image 폴더' $romOk $romDetail
# 참고(필수 아님): lapiSwitch 백업이 있는지만 봄. 검사는 6_CHECK_BACKUP.bat
$bk = @(Find-LapiBackups @($LapiData) | Where-Object { !$_.Other })
$rows += [pscustomobject]@{ 항목 = 'lapiSwitch 백업 (참고)'; 상태 = '참고'; 내용 = $(if ($bk.Count -gt 0) { "$($bk.Count)개 · 최근: $($bk[0].Dir) → 6_CHECK_BACKUP.bat로 검사" } else { '아직 없음 (lapiSwitch 실행 전이면 정상)' }) }

Head 'Y900 글로벌롬 키트 v7 · 준비 상태'
$rows | Format-Table -AutoSize -Wrap | Out-String -Width 200 | Write-Host
$required = @($rows | Where-Object { $_.상태 -eq '필요' -and $_.항목 -notmatch '비상용' })
if ($required.Count -eq 0) {
    Ok 'PC 쪽 준비 완료. 태블릿이 오면 START_HERE.html 4단계부터 진행하세요.'
    Wait-Exit 0
} else {
    Warn '아직 필요한 항목이 있습니다.'
    Wait-Exit 2
}
