# Y900 13 (TB522FU) 글로벌롬 키트 v7 - 공통 함수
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

# 태블릿에 지금 깔린 롬의 허용 범위 (lapiSwitch d836a89의 devices/TB522FU/device.toml과 같음)
$MaxPrcDate = 261125   # YYMMDD, 끝 글자 C
$MaxRowDate = 261020   # YYMMDD, 끝 글자 W

# v5: aef3b81(v0.1.0-pre.2) → d836a89 (2026-12-14, main). 바뀐 것: PRC 상한 261125C, 실행 중 USB 장치 폴링 중지, 9단계 진행률 표시 수정.
$Commit       = 'd836a89c1c4262d71b6788f61df6299ce24832fc'
$RootName     = "lapiSwitch-$Commit"
$BundledZip   = Join-Path $Kit 'files\lapiSwitch-d836a89-source.zip'
$BundledHash  = 'E32E5330B26D0D0CF1C5ABE1F2AEF00440011D488427CA3493684101FBAEB087'
$SourceUrl    = "https://codeload.github.com/corrupt3904/lapiSwitch/zip/$Commit"
$TomlOrigHash = '1985E7E8320EAA35EF7819AD8B85F1E8EB5256054A7900FF32887C891212BCC0'
$TomlNewHash  = '89941F935A9B31FC2EE4A5BDBE6122722CD716DD47E4B452787D35045EEEA484'
# v7: 시작할 때 롬 폴더와 국가를 채워 최종 확인 화면을 여는 기능 (--firmware=, --country=). 화면(GUI) 파일 1개만 바꿈.
#     동의 체크와 [플래싱 시작]은 그대로 사람이 누름. 바꾼 내용: files\lapiSwitch-prefill.patch
$PrefillJson  = Join-Path $Kit 'files\lapiSwitch-prefill.json'
$AppRel       = 'crates\lapiswitch-gui\src\app.rs'
$AppOrigHash  = 'B1B17A1FD6C42ECE1E25B4C062B1FAEC1406BC4652CA59075D56DD81C7862914'
$AppNewHash   = 'EEF05A0760B6D836412B9656189C2650521491559094AD54C174028346C3588B'

# v7 포터블: ZIP에 미리 빌드한 lapiSwitch(bin\lapiSwitch.exe)가 들어 있고 지문이 맞으면 그것을 씀.
#     이때는 Build Tools와 Rust를 설치하지 않음. bin 폴더를 지우면 예전처럼 이 PC에서 직접 빌드함.
$PortableExe  = Join-Path $Kit 'bin\lapiSwitch.exe'
$PortableHash = 'C0E68BD69486D688FC451AE59926F235B03BED3A53DFFFE7E98BE574A1CB4C8B'
$UsePortable  = (Test-Path -LiteralPath $PortableExe) -and ((Get-FileHash -LiteralPath $PortableExe -Algorithm SHA256).Hash -eq $PortableHash)
if ($UsePortable) { $LapiExe = $PortableExe }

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
    if ($UsePortable) { return $true }
    $toml = Join-Path $LapiDir 'devices\TB522FU\device.toml'
    if (!(Test-Path -LiteralPath $LapiExe) -or !(Test-Path -LiteralPath $toml)) { return $false }
    $app = Join-Path $LapiDir $AppRel
    if (!(Test-Path -LiteralPath $app)) { return $false }
    if ((Get-FileHash -LiteralPath $app -Algorithm SHA256).Hash -ne $AppNewHash) { return $false }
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

# ---------- lapiSwitch 백업·덤프 검사 (읽기 전용 · 6_CHECK_BACKUP) ----------
# 규칙은 lapiSwitch d836a89 소스와 같음 (aef3b81과 이 부분 동일 · core·devices/TB522FU 줄 번호 변화 없음):
#   국가 코드 칸: devices/TB522FU/device.toml 46-52줄 [country] (oemowninfo, 크기 0x100000, 0xE4부터 0x20바이트)
#                crates/lapiswitch-core/src/country/oemowninfo.rs 21-44줄 detect()
#                crates/lapiswitch-core/src/country.rs 12-19줄 KNOWN_CODES
#   DeviceInfo:  crates/lapiswitch-core/src/deviceinfo.rs 8줄 SHARED_SIZE = 0x1000
#                crates/lapiswitch-core/src/deviceinfo/map.rs 158-163줄 check_buffer ("ANDROID-BOOT!"), 165-194줄 region
#                devices/TB522FU/deviceinfo.toml 197-234줄 region_magic_1(0xCC8) region(0xCD4) region_fill(0xCD7, 13) region_magic_2(0xCE4)
$OemInfoSize   = 0x100000
$OemInfoOffset = 0xE4
$OemInfoField  = 0x20
$CountryCodes  = @(
    'CN','KR','JP','US','GB','DE','FR','IT','ES','NL','AT','BE','BG','HR','CY','CZ',
    'DK','EE','FI','GR','HU','IE','LV','LT','LU','MT','PL','PT','RO','SK','SI','SE',
    'AU','CA','IN','RU','BR','MX','SA','AE','WW','AM','AR','AZ','BH','CH','CL','CO',
    'CR','EC','EG','GE','GH','GT','HK','ID','IL','IS','JO','KE','KG','KW','KZ','LB',
    'MA','MD','MY','MZ','NG','NO','NZ','OM','PA','PE','PH','PK','QA','RS','SG','SV',
    'TH','TJ','TN','TR','TW','TZ','UA','UG','UY','UZ','VE','VN','ZA'
)
$DeviceInfoSize = 0x1000

# 파일을 읽기 전용(다른 프로그램과 공유)으로 열어 전부 읽음
function Read-FileBytes([string]$p) {
    $fs = [IO.File]::Open($p, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
    try {
        $buf = New-Object byte[] ([int]$fs.Length)
        $n = 0
        while ($n -lt $buf.Length) { $r = $fs.Read($buf, $n, $buf.Length - $n); if ($r -le 0) { break }; $n += $r }
        return ,$buf
    } finally { $fs.Dispose() }
}
function Get-AsciiAt([byte[]]$b, [int]$at, [int]$len) {
    if ($b.Length -lt $at + $len) { return '' }
    return [Text.Encoding]::ASCII.GetString($b, $at, $len)
}
function Test-AllZero([byte[]]$b, [int]$at, [int]$len) {
    if ($b.Length -lt $at + $len) { return $false }
    for ($i = $at; $i -lt $at + $len; $i++) { if ($b[$i] -ne 0) { return $false } }
    return $true
}

# oemowninfo.img 국가 코드 칸 검사 (lapiSwitch detect()와 같은 규칙)
#   길이 = 0x100000, [0xE4..0xE6) = 알려진 2글자 코드(CN 포함), [0xE6..0xE8) = 'XX' 또는 'XE', [0xE8..0x104) = 모두 0
function Test-OemOwnInfo([byte[]]$b) {
    $code = ''; $suffix = ''
    if ($b.Length -ne $OemInfoSize) { return [pscustomobject]@{ Ok = $false; Code = ''; Reason = ('크기가 {0:N0}바이트입니다 (정상 {1:N0}바이트)' -f $b.Length, $OemInfoSize) } }
    $code = Get-AsciiAt $b $OemInfoOffset 2
    $suffix = Get-AsciiAt $b ($OemInfoOffset + 2) 2
    $hex = (($b[$OemInfoOffset..($OemInfoOffset + 7)] | ForEach-Object { $_.ToString('X2') }) -join ' ')
    if ($CountryCodes -cnotcontains $code) { return [pscustomobject]@{ Ok = $false; Code = $code; Reason = "알려진 국가 코드가 아닙니다 (0xE4: $hex)" } }
    if ($suffix -cne 'XX' -and $suffix -cne 'XE') { return [pscustomobject]@{ Ok = $false; Code = $code; Reason = "코드 뒤가 XX/XE가 아닙니다 (0xE4: $hex)" } }
    if (!(Test-AllZero $b ($OemInfoOffset + 4) ($OemInfoField - 4))) { return [pscustomobject]@{ Ok = $false; Code = $code; Reason = "칸의 나머지가 0이 아닙니다 (0xE4: $hex …)" } }
    return [pscustomobject]@{ Ok = $true; Code = "$code$suffix"; Reason = '' }
}

# DeviceInfo.bin 검사. Fatal = 구조가 다름(문제), Region = PRC/ROW/$null, MagicOk = 리전 앞뒤 표시값이 맞는지
function Test-DeviceInfoBin([byte[]]$b) {
    $notes = @()
    $fatal = $false
    if ($b.Length -ne $DeviceInfoSize) { $fatal = $true; $notes += ('크기 {0:N0}바이트 (정상 4,096)' -f $b.Length) }
    if ((Get-AsciiAt $b 0 13) -cne 'ANDROID-BOOT!') { $fatal = $true; $notes += '맨 앞이 ANDROID-BOOT!가 아님' }
    $region = $null
    $r = Get-AsciiAt $b 0xCD4 3
    if (($r -ceq 'PRC' -or $r -ceq 'ROW') -and (Test-AllZero $b 0xCD7 13)) { $region = $r }
    else { $notes += '리전 칸(0xCD4)이 PRC/ROW + 0 13바이트 형식이 아님' }
    $magicOk = ((Get-AsciiAt $b 0xCC8 8) -ceq 'deadbeef') -and ((Get-AsciiAt $b 0xCE4 8) -ceq 'beefdead')
    if (!$magicOk) { $notes += '리전 앞뒤 표시값(0xCC8 deadbeef / 0xCE4 beefdead)이 다름' }
    return [pscustomobject]@{ Fatal = $fatal; Region = $region; MagicOk = $magicOk; Notes = ($notes -join ', ') }
}

# JSON 값이 정수인지 (PowerShell 5.1 ConvertFrom-Json: 정수는 [int]/[long]. 문자열·실수·참거짓·null·배열은 아님)
function Test-JsonInt($v) { return (($v -is [int]) -or ($v -is [long])) }

# lapiSwitch 백업 폴더 후보 찾기 (manifest.json이 있거나 Partition 폴더가 있는 폴더). 최근 것부터.
# 각 후보: Dir, Manifest(파일 경로 또는 $null), Man(읽은 내용), Model, When(UTC), Problem(불완전하면 이유, 정상이면 '')
#   - 다른 모델(model이 TB522FU가 아닌 문자열)은 Other = $true 로 표시 (검사 대상에서 뺌)
#   - manifest가 없거나(중단된 작업) 읽지 못하거나 model이 없거나 Partition 폴더가 없으면 Problem에 이유
#   - 순서: manifest의 recorded_at, 읽지 못하면 manifest 또는 폴더의 수정 시각
# 근거: backup.rs 229-275줄(폴더를 만들 때 Partition 폴더부터 만들고 manifest는 나중에 씀), 19-25줄(이름·버전·작업 이름)
function Find-LapiBackups([string[]]$roots) {
    $dirs = @{}
    foreach ($root in $roots) {
        if (!$root -or !(Test-Path -LiteralPath $root)) { continue }
        foreach ($m in @(Get-ChildItem -LiteralPath $root -Recurse -Depth 6 -Filter 'manifest.json' -File -ErrorAction SilentlyContinue)) { $dirs[$m.DirectoryName] = $true }
        foreach ($p in @(Get-ChildItem -LiteralPath $root -Recurse -Depth 6 -Filter 'Partition' -Directory -ErrorAction SilentlyContinue)) { $dirs[$p.Parent.FullName] = $true }
    }
    $hits = @()
    foreach ($d in $dirs.Keys) {
        $mp = Join-Path $d 'manifest.json'
        $hasPart = Test-Path -LiteralPath (Join-Path $d 'Partition') -PathType Container
        $o = [pscustomobject]@{ Dir = $d; Manifest = $null; Man = $null; Model = ''; When = (Get-Item -LiteralPath $d).LastWriteTime.ToUniversalTime(); Problem = ''; Other = $false }
        if (!(Test-Path -LiteralPath $mp -PathType Leaf)) { $o.Problem = 'manifest.json이 없습니다 (작업이 중간에 끊긴 백업일 수 있음)' }
        else {
            $o.Manifest = $mp
            $o.When = (Get-Item -LiteralPath $mp).LastWriteTime.ToUniversalTime()
            try { $o.Man = [IO.File]::ReadAllText($mp) | ConvertFrom-Json } catch { }
            if ($null -eq $o.Man -or $o.Man -isnot [System.Management.Automation.PSCustomObject]) { $o.Man = $null; $o.Problem = 'manifest.json을 읽지 못했습니다 (잘렸거나 손상)' }
            elseif ($o.Man.model -isnot [string] -or !$o.Man.model) { $o.Problem = 'manifest.json에 model이 없습니다' }
            else {
                $o.Model = $o.Man.model
                if ($o.Model -cne 'TB522FU') { $o.Other = $true }
                elseif (!$hasPart) { $o.Problem = 'Partition 폴더가 없습니다' }
                $ra = $o.Man.recorded_at
                if ($ra -is [datetime]) { $o.When = $ra.ToUniversalTime() }
                elseif ($ra -is [string] -and $ra) {
                    $dto = [DateTimeOffset]::MinValue
                    if ([DateTimeOffset]::TryParse($ra, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref]$dto)) { $o.When = $dto.UtcDateTime }
                }
            }
        }
        $hits += $o
    }
    return @($hits | Sort-Object When -Descending)
}

# GPT 파일(예: 롬의 gpt_main0.bin)에서 파티션 하나의 위치 읽기. 섹터 크기 4096 (lapiSwitch gpt.rs 11줄).
# 헤더는 LBA 1 (오프셋 4096), 항목: 첫 LBA +32, 끝 LBA +40, 이름 UTF-16LE +56 (gpt.rs 18줄 NAME_RANGE, 227-228줄. 헤더 읽기는 117-127줄).
# 쓰지 않는 항목(종류 GUID 16바이트가 모두 0이거나, 첫 LBA와 끝 LBA가 모두 0)은 건너뜀 — lapiSwitch의
# entry_used (gpt.rs 171-173줄)와 entries()/find() (gpt.rs 220-236줄: 사용 중인 항목 중 이름이 같은 첫 항목)와 같음.
function Get-GptEntry([string]$gptFile, [string]$name) {
    $S = 4096
    $b = Read-FileBytes $gptFile
    if ($b.Length -lt 2 * $S -or (Get-AsciiAt $b $S 8) -cne 'EFI PART') { return $null }
    $elba = [BitConverter]::ToUInt64($b, $S + 72)
    $n = [BitConverter]::ToUInt32($b, $S + 80)
    $es = [BitConverter]::ToUInt32($b, $S + 84)
    if ($es -lt 128) { return $null }
    $base = [long]$elba * $S
    for ($i = 0; $i -lt $n; $i++) {
        $o = $base + [long]$i * $es
        if ($o + $es -gt $b.Length) { break }
        $typeUsed = $false
        for ($t = 0; $t -lt 16; $t++) { if ($b[[int]$o + $t] -ne 0) { $typeUsed = $true; break } }
        $f0 = [BitConverter]::ToUInt64($b, [int]$o + 32); $l0 = [BitConverter]::ToUInt64($b, [int]$o + 40)
        if (!$typeUsed -or ($f0 -eq 0 -and $l0 -eq 0)) { continue }
        $nm = [Text.Encoding]::Unicode.GetString($b, [int]$o + 56, 72).TrimEnd([char]0)
        if ($nm -ceq $name) {
            if ($l0 -lt $f0 -or $f0 -gt [long]::MaxValue -or $l0 -gt [long]::MaxValue) { return [pscustomobject]@{ Name = $nm; StartSector = -1; NumSectors = -1 } }
            return [pscustomobject]@{ Name = $nm; StartSector = [long]$f0; NumSectors = [long]($l0 - $f0 + 1) }
        }
    }
    return $null
}
# DeviceInfo 덤프(DeviceInfo.bin + info.json) 찾기. 최근 것부터.
function Find-LapiDumps([string[]]$roots) {
    $hits = @()
    foreach ($root in $roots) {
        if (!$root -or !(Test-Path -LiteralPath $root)) { continue }
        foreach ($f in @(Get-ChildItem -LiteralPath $root -Recurse -Depth 6 -Filter 'DeviceInfo.bin' -File -ErrorAction SilentlyContinue)) {
            $ij = Join-Path $f.DirectoryName 'info.json'
            if (!(Test-Path -LiteralPath $ij)) { continue }
            # 순서: info.json의 unix_time (읽지 못하면 파일 수정 시각)
            $when = [long]([DateTimeOffset]$f.LastWriteTime.ToUniversalTime()).ToUnixTimeSeconds()
            try { $info = [IO.File]::ReadAllText($ij) | ConvertFrom-Json; if ($info.unix_time) { $when = [long]$info.unix_time } } catch { }
            $hits += [pscustomobject]@{ File = $f; When = $when }
        }
    }
    return @($hits | Sort-Object When -Descending | ForEach-Object { $_.File })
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
