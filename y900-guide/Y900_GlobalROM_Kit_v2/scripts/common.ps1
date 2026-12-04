# Y900 13 (TB522FU) 글로벌롬 키트 v2 - 공통 함수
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
        if ($LASTEXITCODE -ne 0) { throw "다운로드 실패: $url" }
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
    $m = [regex]::Match($text, '[A-Za-z0-9_]+/TB522FU/TB522FU:\d+/[^/\x00]+/([^:/\x00]+):user/release-keys')
    if ($m.Success) {
        $fp = $m.Value
        $inc = $m.Groups[1].Value
        if ($inc -match 'W$' -or $inc -match '_ROW') { $region = 'ROW' }
        elseif ($inc -match 'C$' -or $inc -match '_(PRC|CN)') { $region = 'PRC' }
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

function Test-QcomDriver {
    $old = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { $t = (& pnputil.exe /enum-drivers 2>&1 | Out-String) } finally { $ErrorActionPreference = $old }
    return ($t -match 'qcwdfser\.inf' -or $t -match 'qcserlib\.inf')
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
