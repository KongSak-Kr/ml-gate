# Y900 13 (TB522FU) 글로벌롬 키트 v3 - 공통 함수
# 이 파일은 다른 스크립트가 불러서 씁니다. 직접 실행하지 않습니다.
# 이 키트의 스크립트는 PC 준비와 파일 검사만 합니다. 태블릿에는 아무것도 쓰지 않습니다.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
# Windows PowerShell 5.1은 TLS 1.2가 꺼져 있을 수 있어서 켬 (GitHub·Google·Microsoft 다운로드용)
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }

$Kit      = Split-Path -Parent $PSScriptRoot
$Base     = 'C:\Y900'
$RomDir   = 'C:\Y900\rom'
$DlDir    = 'C:\Y900\downloads'
$LapiDir  = 'C:\Y900\lapi'
$LapiExe  = 'C:\Y900\lapi\target\release\lapiSwitch.exe'
$LogDir   = Join-Path $Kit 'logs'
$RecDir   = 'C:\Y900\records'
$PtDir    = 'C:\Y900\platform-tools'
$Adb      = 'C:\Y900\platform-tools\adb.exe'
$UsbDrvDir = 'C:\Y900\usb_driver'
$LapiData = Join-Path $env:LOCALAPPDATA 'lapiSwitch'

# 태블릿에 지금 깔린 롬의 허용 범위 (lapiSwitch aef3b81의 devices/TB522FU/device.toml과 같음)
$MaxPrcDate = 261026   # YYMMDD, 끝 글자 C
$MaxRowDate = 261020   # YYMMDD, 끝 글자 W

$Commit       = 'aef3b811c78eea09e6791eef8d040b4def2872f3'
$RootName     = "lapiSwitch-$Commit"
$BundledZip   = Join-Path $Kit 'files\lapiSwitch-aef3b81-source.zip'
$BundledHash  = 'ECCC5FEC1FA885C905B2A12E9312E494DABA4921375370E7A3171FBAEF340897'
$SourceUrl    = "https://codeload.github.com/corrupt3904/lapiSwitch/zip/$Commit"
$TomlOrigHash = '79DDC6369820B8E9B82B9D218633A0E2EE2FEF44BEE84B4FF75C97D476849C4A'
$TomlNewHash  = '41C9AF08FBC714835A93357457FA1487679A6A15AED9F8C60482F29B9091A0BC'

$RomName    = 'TB522FU_ROW_OPEN_USER_Q32800.1_A17_ZUI_18.5.11.047_ST_260828'
$RomDriveId = '1VPJjokqPI_NgyL229jP-8Ni1Wyb_hHhA'
$RomPage    = "https://drive.google.com/file/d/$RomDriveId/view"
$RomDirect  = "https://drive.usercontent.google.com/download?id=$RomDriveId&export=download&confirm=t"
# 추천 롬 RAR의 실측 값 (2026-12-04 받은 파일 · 7-Zip 테스트 통과 · 내용 확인)
$RomSize    = 10080773677
$RomSha256  = 'E4626DBF50DA1FC8CFB65688055801B91FCB3489925DC3FAAA81822773E63F5F'

# 7-Zip 최소 버전. 24.09 미만은 보안 문제가 알려져 있음 (CVE-2024-11477, CVE-2025-0411)
$Min7zVersion = New-Object Version 24, 9

function Start-KitLog([string]$name) {
    New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
    $file = Join-Path $LogDir ('{0}_{1}.log' -f $name, (Get-Date -Format 'yyyyMMdd_HHmmss'))
    try { Start-Transcript -Path $file | Out-Null } catch { }
    return $file
}
function Stop-KitLog { try { Stop-Transcript | Out-Null } catch { } }

function Say([string]$m)  { Write-Host $m }
function Head([string]$m) { Write-Host ''; Write-Host "=== $m ===" -ForegroundColor Cyan }
function Ok([string]$m)   { Write-Host "[OK] $m" -ForegroundColor Green }
function Warn([string]$m) { Write-Host "[주의] $m" -ForegroundColor Yellow }

if ($null -eq $global:KitAuto) { $global:KitAuto = $false }

function Ask-YesNo([string]$q, [bool]$autoAnswer) {
    if ($global:KitAuto) { Say "$q (Y/N) -> 자동 모드: $(if ($autoAnswer) {'Y'} else {'N'})"; return $autoAnswer }
    $a = Read-Host "$q (Y/N)"
    return ($a -match '^\s*[Yyㅛ]')
}

function Get-FreeGB([string]$drive) {
    $d = Get-PSDrive -Name $drive.TrimEnd(':') -ErrorAction SilentlyContinue
    if ($null -eq $d) { return -1 }
    return [math]::Floor($d.Free / 1GB)
}

function Get-File([string]$url, [string]$out) {
    $dir = Split-Path -Parent $out
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $curl = Join-Path $env:SystemRoot 'System32\curl.exe'
    if (Test-Path -LiteralPath $curl) {
        & $curl -L --fail --retry 3 --retry-delay 3 -o $out $url
        if ($LASTEXITCODE -ne 0) { throw "다운로드 실패 (curl 종료 코드 $LASTEXITCODE): $url" }
    } else {
        Invoke-WebRequest -Uri $url -OutFile $out -UseBasicParsing
    }
    if (!(Test-Path -LiteralPath $out)) { throw "다운로드 파일이 없습니다: $out" }
}

function Add-CargoPath {
    $bin = Join-Path $env:USERPROFILE '.cargo\bin'
    if ((Test-Path -LiteralPath $bin) -and ($env:Path -notlike "*$bin*")) { $env:Path = "$env:Path;$bin" }
}
function Find-Cargo {
    Add-CargoPath
    $c = Get-Command cargo.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($c) { return $c.Source }
    $p = Join-Path $env:USERPROFILE '.cargo\bin\cargo.exe'
    if (Test-Path -LiteralPath $p) { return $p }
    return $null
}
function Find-7z {
    foreach ($p in @("$env:ProgramFiles\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe")) {
        if ($p -and (Test-Path -LiteralPath $p)) { return $p }
    }
    return $null
}
# 7z.exe의 파일 버전 (예: 23.01 → 23.1, 26.06 → 26.6). 읽지 못하면 $null.
function Get-7zVersion([string]$exe) {
    if (!$exe -or !(Test-Path -LiteralPath $exe)) { return $null }
    try {
        $vi = (Get-Item -LiteralPath $exe).VersionInfo
        return (New-Object Version ([int]$vi.FileMajorPart), ([int]$vi.FileMinorPart))
    } catch { return $null }
}
function Format-7zVersion($v) {
    if ($null -eq $v) { return '알 수 없음' }
    return ('{0}.{1:00}' -f $v.Major, $v.Minor)
}
# 7-zip.org 다운로드 페이지에서 64비트 설치 파일 주소 고르기.
# 1순위: GitHub 공식 저장소(github.com/ip7z/7zip) 절대 주소, 2순위: 예전 상대 주소(a/7zNNNN-x64.exe).
# 각 방식에서 가장 높은 버전을 고르고, $Min7zVersion보다 낮으면 $null.
function Find-7zDownloadUrl([string]$page) {
    $cands = @()
    foreach ($m in [regex]::Matches($page, 'https://github\.com/ip7z/7zip/releases/download/\d+\.\d+/7z(\d\d)(\d\d)-x64\.exe')) {
        $cands += [pscustomobject]@{ Url = $m.Value; Ver = (New-Object Version ([int]$m.Groups[1].Value), ([int]$m.Groups[2].Value)) }
    }
    if ($cands.Count -eq 0) {
        foreach ($m in [regex]::Matches($page, '(?<![\w/.:])a/7z(\d\d)(\d\d)-x64\.exe')) {
            $cands += [pscustomobject]@{ Url = ('https://www.7-zip.org/' + $m.Value); Ver = (New-Object Version ([int]$m.Groups[1].Value), ([int]$m.Groups[2].Value)) }
        }
    }
    $best = $cands | Sort-Object Ver -Descending | Select-Object -First 1
    if ($null -eq $best -or $best.Ver -lt $Min7zVersion) { return $null }
    return $best.Url
}
function Find-VcTools {
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (!(Test-Path -LiteralPath $vswhere)) { return $null }
    $path = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    if ($path) { return ($path | Select-Object -First 1) }
    return $null
}

function Test-LapiBuilt {
    $toml = Join-Path $LapiDir 'devices\TB522FU\device.toml'
    if (!(Test-Path -LiteralPath $LapiExe) -or !(Test-Path -LiteralPath $toml)) { return $false }
    return ((Get-FileHash -LiteralPath $toml -Algorithm SHA256).Hash -eq $TomlNewHash)
}

# 압축 푼 글로벌롬의 image 폴더 찾기
function Find-ImageDirs([string]$root) {
    if (!(Test-Path -LiteralPath $root)) { return @() }
    $hits = @()
    foreach ($f in @(Get-ChildItem -LiteralPath $root -Recurse -Depth 4 -Filter 'vbmeta_system.img' -File -ErrorAction SilentlyContinue)) {
        $hits += $f.DirectoryName
    }
    return @($hits | Select-Object -Unique)
}

# image 폴더 검사. 성공하면 요약 객체, 실패하면 throw.
function Test-RomImage([string]$dir) {
    if (Test-Path -LiteralPath (Join-Path $dir 'image') -PathType Container) { $dir = Join-Path $dir 'image' }
    $files = @(Get-ChildItem -LiteralPath $dir -File)
    $miss = @()
    foreach ($n in 'vbmeta_system.img','vendor_boot.img','boot.img','vbmeta.img','xbl_s_devprg_ns.melf') {
        $f = $files | Where-Object { $_.Name -eq $n }
        if ($null -eq $f -or $f.Length -eq 0) { $miss += $n }
    }
    $raw   = @($files | Where-Object { $_.Name -match '^rawprogram.*\.(x|xml)$' })
    $super = @($files | Where-Object { $_.Name -match '^super.*\.img$' })
    $zst   = @($files | Where-Object { $_.Name -like '*.zst' })
    if ($raw.Count -eq 0)   { $miss += 'rawprogram*.x / .xml' }
    if ($super.Count -eq 0) { $miss += 'super*.img' }
    if ($zst.Count -gt 0)   { throw ('아직 압축된 .zst 파일이 있습니다: ' + $zst[0].Name + ' (압축을 다시 푸세요)') }
    if ($miss.Count -gt 0)  { throw ('없거나 0바이트인 파일: ' + ($miss -join ', ')) }

    # vbmeta_system.img 안의 빌드 지문으로 모델과 리전 확인 (읽기만 함)
    $region = '알 수 없음'
    $fp = ''
    $text = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes((Join-Path $dir 'vbmeta_system.img')))
    # 이미지 안에 지문이 여러 개 있음 (끝이 11.047.260828W 인 것, 47 인 것 등).
    # 안전 우선: 지문 중 하나라도 중국판처럼 보이면(끝이 C, 또는 _PRC/_CN) 순서와 관계없이 PRC로 봄.
    # 그 밖에는 incremental이 '숫자.숫자.6자리날짜+글자' 꼴인 지문을 우선 쓰고, 없으면 첫 번째 지문을 씀.
    $all = @([regex]::Matches($text, '[A-Za-z0-9_]+/TB522FU/TB522FU:\d+/[^/\x00]+/([^:/\x00]+):user/release-keys'))
    $prc = $all | Where-Object { $_.Groups[1].Value -match 'C$' -or $_.Groups[1].Value -match '_(PRC|CN)' } | Select-Object -First 1
    $m = $all | Where-Object { $_.Groups[1].Value -match '^\d+\.\d+\.\d{6}[A-Z]$' } | Select-Object -First 1
    if ($null -eq $m -and $all.Count -gt 0) { $m = $all[0] }
    if ($null -ne $prc) {
        $fp = $prc.Value
        $region = 'PRC'
    } elseif ($null -ne $m -and $m.Success) {
        $fp = $m.Value
        $inc = $m.Groups[1].Value
        if ($inc -match 'W$' -or $inc -match '_ROW') { $region = 'ROW' }
    } elseif ($text -match '/TB\d{3}[A-Z]{2}/') {
        throw 'TB522FU용 펌웨어가 아닙니다 (다른 모델의 빌드 지문이 들어 있습니다).'
    }
    if ($region -eq 'PRC') { throw '이 펌웨어는 중국판(PRC/CN)입니다. 글로벌롬(ROW)을 준비하세요.' }

    $gb = [math]::Round((($files | Measure-Object -Property Length -Sum).Sum / 1GB), 1)
    return [pscustomobject]@{ Path = $dir; SizeGB = $gb; Super = $super.Count; Region = $region; Fingerprint = $fp }
}

# ---------- 읽기 전용 기기 확인용 도우미 (태블릿에 쓰지 않음) ----------

# adb 실행 결과를 문자열로 돌려줌. 오류 출력도 함께 받되 예외로 멈추지 않음.
function Invoke-AdbText([string[]]$a) {
    if (!(Test-Path -LiteralPath $Adb)) { throw "adb가 없습니다 ($Adb). 1_SETUP_PC.bat를 다시 실행하세요." }
    $old = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { $out = & $Adb @a 2>&1 | ForEach-Object { "$_" } } finally { $ErrorActionPreference = $old }
    return (($out -join "`n").Trim())
}

# 이 PC의 adb 서버를 끔. lapiSwitch는 자체 USB 연결을 쓰므로 adb 서버가 켜져 있으면 충돌함.
function Stop-AdbServer {
    if (Test-Path -LiteralPath $Adb) { [void](Invoke-AdbText @('kill-server')) }
    Start-Sleep -Milliseconds 800
    Get-Process -Name adb -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch { } }
}

# 빌드 지문 끝의 incremental (예: 10.028.260924C) 분석. lapiSwitch의 build_date 방식과 같음.
function Read-BuildDate([string]$fp) {
    $m = [regex]::Match($fp, '/(\d+\.\d+\.(\d{6})([A-Z])):user/')
    if (!$m.Success) { return $null }
    return [pscustomobject]@{ Incremental = $m.Groups[1].Value; Date = [int]$m.Groups[2].Value; Letter = $m.Groups[3].Value }
}

# 연결된 퀄컴·레노버·안드로이드 USB 장치 목록 (장치 관리자 읽기)
function Get-TabletUsb {
    $list = @()
    foreach ($d in @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match 'VID_(05C6|17EF|18D1)' })) {
        $mode = '알 수 없음'
        if ($d.InstanceId -match 'VID_05C6&PID_9008') { $mode = 'EDL (9008)' }
        elseif ($d.InstanceId -match 'VID_05C6&PID_900E') { $mode = 'CrashDump/진단 (900E)' }
        elseif ($d.InstanceId -match 'VID_18D1&PID_D00D' -or $d.FriendlyName -match 'Bootloader|Fastboot') { $mode = 'Fastboot' }
        elseif ($d.FriendlyName -match 'ADB|Composite ADB') { $mode = 'ADB' }
        elseif ($d.InstanceId -match 'VID_17EF|VID_18D1') { $mode = 'USB (Android/MTP 등)' }
        $list += [pscustomobject]@{ Mode = $mode; Name = $d.FriendlyName; Status = $d.Status; Id = $d.InstanceId }
    }
    return $list
}

# Qualcomm 커널 드라이버(qcwdfser.inf · EDL 9008 연결용)가 Windows에 설치됐는지 확인 (읽기만 함).
# lapiSwitch(vendor\ltbox-device\src\driver\windows.rs)와 같은 기준:
#   lapiSwitch의 Windows 기본값은 커널 드라이버 모드이고, 이때 필요한 INF는 qcwdfser.inf 하나뿐.
#   (1) pnputil /enum-drivers 출력에서 ':' 뒤 값이 qcwdfser.inf 인 줄 ("원래 이름: qcwdfser.inf"), 또는
#   (2) DriverStore\FileRepository 안에 qcwdfser.inf 로 시작하는 폴더.
#   qcserlib.inf 는 사용자 모드(userspace) 드라이버라서 세지 않음.
function Test-QcomDriver {
    $inf = 'qcwdfser.inf'
    $old = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $lines = @(); $okRun = $false
    try {
        $lines = @(& (Join-Path $env:SystemRoot 'System32\pnputil.exe') /enum-drivers 2>$null)
        $okRun = ($LASTEXITCODE -eq 0)
    } catch { $okRun = $false } finally { $ErrorActionPreference = $old }
    if ($okRun) {
        foreach ($line in $lines) {
            $s = "$line"
            $i = $s.IndexOf(':')
            if ($i -ge 0 -and $s.Substring($i + 1).Trim() -ieq $inf) { return $true }
        }
    }
    $repo = Join-Path $env:SystemRoot 'System32\DriverStore\FileRepository'
    $hit = Get-ChildItem -LiteralPath $repo -Directory -Filter "$inf*" -ErrorAction SilentlyContinue | Select-Object -First 1
    return ($null -ne $hit)
}

# 경로를 클립보드에 복사. 클립보드가 잠겨 있으면 멈추지 않고 경로를 화면에 보여 줌.
function Copy-Path([string]$p) {
    try { Set-Clipboard -Value $p; return $true }
    catch {
        Warn '클립보드에 복사하지 못했습니다 (다른 프로그램이 클립보드를 쓰는 중일 수 있어요). 아래 경로를 직접 복사하세요.'
        Say "  $p"
        return $false
    }
}

# 받는 중인 롬 파일(.part) 상태: none / partial / complete / oversize / bad
function Get-RomPartState([string]$path) {
    $len = 0; $head = ''
    if (Test-Path -LiteralPath $path) {
        $len = (Get-Item -LiteralPath $path).Length
        if ($len -ge 4) {
            $fs = [IO.File]::OpenRead($path)
            try { $buf = New-Object byte[] 4; [void]$fs.Read($buf, 0, 4); $head = [Text.Encoding]::ASCII.GetString($buf) } finally { $fs.Dispose() }
        }
    }
    $state = 'partial'
    if ($len -eq 0) { $state = 'none' }
    elseif ($len -gt $RomSize) { $state = 'oversize' }
    elseif ($len -ge 10MB -and $head -ne 'Rar!') { $state = 'bad' }
    elseif ($len -eq $RomSize -and $head -eq 'Rar!') { $state = 'complete' }
    return [pscustomobject]@{ State = $state; Length = $len; Head = $head }
}

# 추천 롬 RAR의 크기와 SHA-256 확인 (약 1분). 다르면 throw. 파일은 지우지 않음.
function Assert-RomArchive([string]$archive) {
    $len = (Get-Item -LiteralPath $archive).Length
    if ($len -ne $RomSize) {
        throw ("추천 롬 파일의 크기가 다릅니다 ({0:N0}바이트, 정상은 {1:N0}바이트). 덜 받아졌거나 다른 파일입니다. 자동으로 지우지 않았습니다. 이 파일을 지우고 다시 받으세요: {2}" -f $len, $RomSize, $archive)
    }
    $h = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash
    if ($h -ne $RomSha256) {
        throw "추천 롬 파일의 SHA-256이 다릅니다 ($h). 손상됐거나 내용이 바뀐 파일입니다. 자동으로 지우지 않았습니다. 이 파일을 지우고 다시 받으세요: $archive"
    }
}

function Test-PendingReboot {
    $keys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired',
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
    )
    foreach ($k in $keys) { if (Test-Path -LiteralPath $k) { return $true } }
    return $false
}

# 종료 코드: 0 = 성공, 2 = 안내 후 중단(사람이 할 일 있음). 1은 예상 못 한 오류.
function Wait-Exit([int]$code) {
    Stop-KitLog
    if (!$global:KitAuto) {
        Write-Host ''
        Read-Host '창을 닫으려면 Enter를 누르세요' | Out-Null
    }
    exit $code
}
