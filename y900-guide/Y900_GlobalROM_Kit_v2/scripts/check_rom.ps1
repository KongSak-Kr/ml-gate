# 3단계(선택): 글로벌롬 폴더 다시 검사 + 경로 복사
# 2_GET_ROM이 자동으로 하는 검사를 따로 실행합니다. 다른 곳에서 받은 롬을 검사할 때도 씁니다.
param([switch]$Auto, [string]$Path)
$global:KitAuto = [bool]$Auto
. (Join-Path $PSScriptRoot 'common.ps1')
$log = Start-KitLog 'check_rom'

try {
    Head 'Y900 글로벌롬 키트 v2 · 롬 폴더 검사'
    $dir = $Path
    if (!$dir) {
        $dirs = @(Find-ImageDirs $RomDir)
        if ($dirs.Count -ge 1) { $dir = $dirs[0]; Say "찾은 폴더: $dir" }
        elseif (!$global:KitAuto) {
            Add-Type -AssemblyName System.Windows.Forms
            $d = New-Object System.Windows.Forms.FolderBrowserDialog
            $d.Description = '압축 푼 글로벌롬의 image 폴더를 선택하세요.'
            $d.ShowNewFolderButton = $false
            $picked = $d.ShowDialog()
            $dir = $d.SelectedPath
            $d.Dispose()
            if ($picked -ne [Windows.Forms.DialogResult]::OK) { Say '취소했습니다.'; Wait-Exit 2 }
        } else { throw "$RomDir 아래에서 image 폴더를 찾지 못했습니다. 2_GET_ROM.bat를 먼저 실행하세요." }
    }
    $r = Test-RomImage $dir
    Ok "검사 통과: $($r.Path)"
    Say "  크기 $($r.SizeGB)GB · super 조각 $($r.Super)개 · 리전 $($r.Region)"
    if ($r.Fingerprint) { Say "  빌드 지문: $($r.Fingerprint)" } else { Warn '빌드 지문을 읽지 못했습니다. lapiSwitch 검사 결과를 꼭 확인하세요.' }
    if ($r.Region -ne 'ROW') { Warn '리전을 ROW로 확인하지 못했습니다. 파일 이름에 ROW가 있는지 확인하세요.' }
    Set-Clipboard -Value $r.Path
    Say '경로를 클립보드에 복사했습니다.'
    Wait-Exit 0
} catch {
    Write-Host ''
    Write-Host ('[STOP] ' + $_.Exception.Message) -ForegroundColor Red
    Say "기록 파일: $log"
    Wait-Exit 2
}
