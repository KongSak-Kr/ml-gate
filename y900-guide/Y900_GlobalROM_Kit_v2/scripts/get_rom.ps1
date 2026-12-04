# 2단계: 글로벌롬 준비 (다운로드 → 압축 테스트 → 압축 풀기 → 검사)
# 태블릿은 연결하지 않아도 됩니다. 태블릿에는 아무것도 쓰지 않습니다.
param([switch]$Auto)
$global:KitAuto = [bool]$Auto
. (Join-Path $PSScriptRoot 'common.ps1')
$log = Start-KitLog 'get_rom'

function Find-RomArchive {
    $places = @($RomDir, (Join-Path $Kit 'rom'), (Join-Path $env:USERPROFILE 'Downloads'))
    foreach ($p in $places) {
        if (!(Test-Path -LiteralPath $p)) { continue }
        $f = Get-ChildItem -LiteralPath $p -File -ErrorAction SilentlyContinue |
             Where-Object { $_.Name -match '^TB522FU_ROW_OPEN_USER_.*\.(rar|zip|7z)$' } |
             Sort-Object Length -Descending | Select-Object -First 1
        if ($f) { return $f.FullName }
    }
    return $null
}

try {
    Head 'Y900 글로벌롬 키트 v2 · 2단계 글로벌롬 준비'
    $sevenZip = Find-7z
    if (!$sevenZip) { throw '7-Zip이 없습니다. 먼저 1_SETUP_PC.bat를 실행하세요.' }
    New-Item -ItemType Directory -Path $RomDir -Force | Out-Null

    # 이미 풀려 있으면 검사만
    $dirs = @(Find-ImageDirs $RomDir)
    if ($dirs.Count -gt 0) {
        foreach ($d in $dirs) {
            try {
                $r = Test-RomImage $d
                Ok "이미 준비된 글로벌롬이 있습니다: $($r.Path)"
                Set-Clipboard -Value $r.Path
                Say '이 경로를 클립보드에 복사했습니다. lapiSwitch에서 폴더를 고를 때 붙여넣으면 됩니다.'
                Say '다음: 태블릿이 오면 START_HERE.html의 4단계부터.'
                Wait-Exit 0
            } catch { Warn "$d : $($_.Exception.Message)" }
        }
    }

    # 1. 압축파일 찾기 / 받기
    Head '1/3 롬 압축파일'
    $archive = Find-RomArchive
    if ($archive) { Ok "찾음: $archive" }
    else {
        Say "롬 압축파일이 없습니다. 아래 파일을 받아야 해요 (약 9.4GB)."
        Say "  $RomName.rar"
        Say "  출처: XDA 포럼 사용자 공유 구글 드라이브 (제3자) - $RomPage"
        $free = Get-FreeGB 'C'
        if ($free -ge 0 -and $free -lt 35) { throw "C드라이브 여유 공간이 ${free}GB입니다. 다운로드와 압축 해제에 35GB 이상 필요합니다." }
        if (!(Ask-YesNo '지금 자동으로 다운로드할까요? 시간이 오래 걸립니다' $true)) {
            Say "브라우저로 받으려면: $RomPage 에서 [다운로드] → [무시하고 다운로드]"
            Say "받은 파일을 $RomDir 또는 다운로드 폴더에 두고 2_GET_ROM.bat를 다시 실행하세요."
            Wait-Exit 2
        }
        $part = Join-Path $RomDir "$RomName.rar.part"
        $curl = Join-Path $env:SystemRoot 'System32\curl.exe'
        Say '다운로드 중... (중간에 끊겨도 다시 실행하면 이어 받습니다)'
        & $curl -L --fail -C - --retry 5 --retry-delay 5 -o $part $RomDirect
        $len = if (Test-Path -LiteralPath $part) { (Get-Item -LiteralPath $part).Length } else { 0 }
        $head = ''
        if ($len -gt 0) {
            $fs = [IO.File]::OpenRead($part)
            try { $buf = New-Object byte[] 4; [void]$fs.Read($buf, 0, 4); $head = [Text.Encoding]::ASCII.GetString($buf) } finally { $fs.Dispose() }
        }
        if ($head -ne 'Rar!' -or $len -lt 8GB) {
            if ($len -lt 10MB -and (Test-Path -LiteralPath $part)) { Remove-Item -LiteralPath $part -Force }
            Warn '자동 다운로드가 완료되지 않았습니다. (구글 드라이브 다운로드 한도 초과이거나 연결이 끊겼을 수 있어요)'
            Say "다시 실행하면 이어 받기를 시도합니다. 계속 안 되면 브라우저로 받으세요: $RomPage"
            Say "받은 파일은 $RomDir 또는 다운로드 폴더에 두면 됩니다."
            Start-Process $RomPage
            Wait-Exit 2
        }
        $archive = Join-Path $RomDir "$RomName.rar"
        Move-Item -LiteralPath $part -Destination $archive -Force
        Ok "다운로드 완료: $archive ($([math]::Round($len/1GB,1))GB)"
    }
    if ((Split-Path -Leaf $archive) -notmatch [regex]::Escape($RomName)) {
        Warn "추천 빌드(18.5.11.047 / 260828)와 다른 파일입니다: $(Split-Path -Leaf $archive)"
        Warn '다른 ROW 빌드도 lapiSwitch가 서명·모델·리전을 검사하지만, 한국 성공 기록은 047 빌드입니다.'
    }

    # 2. 압축 테스트와 풀기
    Head '2/3 압축 테스트 → 압축 풀기 (몇 분~10분 이상)'
    & $sevenZip t $archive
    if ($LASTEXITCODE -ne 0) { throw "압축파일이 손상됐습니다 (7-Zip 테스트 실패). 파일을 지우고 다시 받으세요: $archive" }
    Ok '압축 테스트 통과'
    $out = Join-Path $RomDir ([IO.Path]::GetFileNameWithoutExtension($archive))
    & $sevenZip x $archive "-o$out" -y
    if ($LASTEXITCODE -ne 0) { throw '압축 풀기 실패. 여유 공간을 확인하세요.' }
    Ok "압축 풀기 완료: $out"

    # 3. 검사
    Head '3/3 롬 검사'
    $dirs = @(Find-ImageDirs $out)
    if ($dirs.Count -eq 0) { throw "image 폴더(vbmeta_system.img가 있는 폴더)를 찾지 못했습니다: $out" }
    $r = Test-RomImage $dirs[0]
    Ok "글로벌롬 준비 완료: $($r.Path)"
    Say "  크기 $($r.SizeGB)GB · super 조각 $($r.Super)개 · 리전 $($r.Region)"
    if ($r.Fingerprint) { Say "  빌드 지문: $($r.Fingerprint)" }
    Set-Clipboard -Value $r.Path
    Say '이 경로를 클립보드에 복사했습니다. lapiSwitch에서 폴더를 고를 때 붙여넣으면 됩니다.'
    Say '파일 존재·모델·리전만 본 검사입니다. 서명 검사는 lapiSwitch가 시작 전에 다시 합니다.'
    Say '압축파일(.rar)은 지우지 말고 보관하세요.'
    Wait-Exit 0
} catch {
    Write-Host ''
    Write-Host ('[STOP] ' + $_.Exception.Message) -ForegroundColor Red
    Say "기록 파일: $log"
    Wait-Exit 2
}
