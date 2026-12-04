# 1단계: PC 자동 준비
# 7-Zip, Visual Studio Build Tools(C++), Rust를 설치하고 lapiSwitch를 빌드합니다.
# 태블릿은 연결하지 않아도 됩니다. 태블릿에는 아무것도 쓰지 않습니다.
param([switch]$Auto)
$global:KitAuto = [bool]$Auto
. (Join-Path $PSScriptRoot 'common.ps1')
$log = Start-KitLog 'setup_pc'

try {
    Head 'Y900 글로벌롬 키트 v2 · 1단계 PC 자동 준비'
    Say '이 창은 끝날 때까지 닫지 마세요. 관리자 권한 창이 뜨면 [예]를 누르세요.'

    # ---- 0. PC 조건 ----
    Head '0/7 PC 조건 확인'
    if (![Environment]::Is64BitOperatingSystem -or $env:PROCESSOR_ARCHITECTURE -ne 'AMD64') {
        throw '64비트(x64) Windows만 지원합니다. ARM 노트북이나 32비트 Windows는 사용할 수 없습니다.'
    }
    $build = [Environment]::OSVersion.Version.Build
    if ($build -lt 17763) { throw "Windows 10 1809 이상이 필요합니다 (현재 빌드 $build). Windows 업데이트 후 다시 실행하세요." }
    Ok "Windows x64 (빌드 $build)"
    $free = Get-FreeGB 'C'
    if ($free -ge 0 -and $free -lt 60) { Warn "C드라이브 여유 공간이 ${free}GB입니다. 60GB 이상을 권장합니다 (롬 다운로드·압축 해제에 약 30GB 필요)." }
    else { Ok "C드라이브 여유 공간 ${free}GB" }
    New-Item -ItemType Directory -Path $Base, $DlDir, $RomDir -Force | Out-Null

    # ---- 1. 7-Zip ----
    Head '1/7 7-Zip (압축 프로그램)'
    if (Find-7z) { Ok '이미 설치되어 있습니다.' }
    else {
        $page = (Invoke-WebRequest -Uri 'https://www.7-zip.org/download.html' -UseBasicParsing).Content
        $m = [regex]::Match($page, 'a/7z\d{4}-x64\.exe')
        if (!$m.Success) { throw '7-Zip 다운로드 주소를 찾지 못했습니다. https://www.7-zip.org 에서 64-bit x64 버전을 직접 설치한 뒤 다시 실행하세요.' }
        $exe = Join-Path $DlDir (Split-Path -Leaf $m.Value)
        Say "다운로드: https://www.7-zip.org/$($m.Value)"
        Get-File "https://www.7-zip.org/$($m.Value)" $exe
        $sig = Get-AuthenticodeSignature -FilePath $exe
        if ($sig.Status -ne 'Valid') { Warn "7-Zip 설치 파일 서명 상태: $($sig.Status)" }
        Say '관리자 권한 창에서 [예]를 누르세요.'
        Start-Process -FilePath $exe -ArgumentList '/S' -Verb RunAs -Wait
        if (!(Find-7z)) { throw '7-Zip 설치가 확인되지 않습니다. 관리자 권한 창에서 [예]를 눌렀는지 확인하고 다시 실행하세요.' }
        Ok '7-Zip 설치 완료'
    }

    # ---- 2. Build Tools ----
    Head '2/7 Visual Studio Build Tools 2022 (C++ 빌드 도구)'
    if (Find-VcTools) { Ok "이미 설치되어 있습니다: $(Find-VcTools)" }
    else {
        $vs = Join-Path $DlDir 'vs_BuildTools.exe'
        Get-File 'https://aka.ms/vs/17/release/vs_BuildTools.exe' $vs
        $sig = Get-AuthenticodeSignature -FilePath $vs
        if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Microsoft') { throw "Build Tools 설치 파일의 Microsoft 서명을 확인하지 못했습니다 ($($sig.Status))." }
        Say '설치 창이 뜨고 몇 GB를 받습니다. 10~30분 걸릴 수 있어요. 관리자 권한 창에서 [예]를 누르세요.'
        $vsArgs = '--passive --wait --norestart --nocache --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended'
        $p = Start-Process -FilePath $vs -ArgumentList $vsArgs -Verb RunAs -Wait -PassThru
        $code = $p.ExitCode
        if (!(Find-VcTools)) { throw "Build Tools 설치가 확인되지 않습니다 (종료 코드 $code). PC를 재부팅한 뒤 이 파일을 다시 실행하세요." }
        if ($code -eq 3010) { Warn 'Build Tools가 재부팅을 요청했습니다. 이번 준비가 끝나면 PC를 재부팅하세요.' }
        Ok 'Build Tools 설치 완료'
    }

    # ---- 3. Rust ----
    Head '3/7 Rust (프로그래밍 언어 도구)'
    if (Find-Cargo) { Ok "이미 설치되어 있습니다: $(Find-Cargo)" }
    else {
        $ri = Join-Path $DlDir 'rustup-init.exe'
        Get-File 'https://win.rustup.rs/x86_64' $ri
        & $ri -y --profile minimal --default-host x86_64-pc-windows-msvc
        if ($LASTEXITCODE -ne 0) { throw "Rust 설치 실패 (종료 코드 $LASTEXITCODE)" }
        if (!(Find-Cargo)) { throw 'Rust는 설치됐지만 cargo를 찾지 못했습니다. 이 창을 닫고 1_SETUP_PC.bat를 다시 실행하세요.' }
        Ok 'Rust 설치 완료'
    }

    # ---- 4. lapiSwitch ----
    Head '4/7 lapiSwitch 만들기 (설정 1줄 수정 + 빌드)'
    if (Test-LapiBuilt) { Ok "이미 만들어져 있습니다: $LapiExe" }
    else {
        $zip = $BundledZip
        if (!(Test-Path -LiteralPath $zip) -or (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $BundledHash) {
            Warn '키트에 든 소스 ZIP이 없거나 다릅니다. GitHub에서 같은 버전을 받습니다.'
            $zip = Join-Path $DlDir "lapiSwitch-$Commit.zip"
            Get-File $SourceUrl $zip
        } else { Ok '키트에 든 소스 ZIP 확인 (SHA-256 일치)' }

        $tmp = Join-Path $Base '_unzip'
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
        New-Item -ItemType Directory -Path $tmp -Force | Out-Null
        Expand-Archive -LiteralPath $zip -DestinationPath $tmp
        $src = Join-Path $tmp $RootName
        if (!(Test-Path -LiteralPath $src -PathType Container)) { throw '소스 ZIP 안의 폴더 구성이 예상과 다릅니다.' }

        $toml = Join-Path $src 'devices\TB522FU\device.toml'
        if ((Get-FileHash -LiteralPath $toml -Algorithm SHA256).Hash -ne $TomlOrigHash) { throw '원본 설정 파일(device.toml)이 예상과 다릅니다.' }
        $text = [IO.File]::ReadAllText($toml)
        $before = 'deviceinfo_write = false'
        if ([regex]::Matches($text, [regex]::Escape($before)).Count -ne 1) { throw '바꿀 줄을 정확히 1개 찾지 못했습니다.' }
        [IO.File]::WriteAllText($toml, $text.Replace($before, 'deviceinfo_write = true'), (New-Object System.Text.UTF8Encoding($false)))
        if ((Get-FileHash -LiteralPath $toml -Algorithm SHA256).Hash -ne $TomlNewHash) { throw '설정 수정 결과가 예상과 다릅니다.' }
        Ok '설정 1줄 수정: deviceinfo_write = true (TB522FU 쓰기 허용, 다른 값은 그대로)'

        if (Test-Path -LiteralPath $LapiDir) {
            $old = 'lapi_old_' + (Get-Date -Format 'yyyyMMdd_HHmmss')
            Rename-Item -LiteralPath $LapiDir -NewName $old
            Warn "예전 폴더는 $Base\$old 로 보관했습니다."
        }
        Move-Item -LiteralPath $src -Destination $LapiDir
        Remove-Item -LiteralPath $tmp -Recurse -Force

        $cargo = Find-Cargo
        Say '빌드를 시작합니다. 처음에는 필요한 부품을 받느라 10~30분 걸려요. 글자가 계속 올라가면 정상입니다.'
        Push-Location -LiteralPath $LapiDir
        try {
            & $cargo build --release --locked -p lapiswitch-gui
            if ($LASTEXITCODE -ne 0) { throw '빌드 실패. 위쪽에서 처음 나온 error 줄을 확인하세요. (link.exe / SDK 오류면 PC 재부팅 후 다시 실행)' }
        } finally { Pop-Location }
        if (!(Test-LapiBuilt)) { throw '실행 파일이 만들어지지 않았습니다.' }
        Ok "lapiSwitch 완성: $LapiExe"
    }

    # ---- 5. adb (사전 점검에서 읽기 전용으로만 사용) ----
    Head '5/7 Android platform-tools (사전 점검용 adb)'
    if (Test-Path -LiteralPath $Adb) { Ok "이미 있습니다: $Adb" }
    else {
        $ptZip = Join-Path $DlDir 'platform-tools-latest-windows.zip'
        Get-File 'https://dl.google.com/android/repository/platform-tools-latest-windows.zip' $ptZip
        Expand-Archive -LiteralPath $ptZip -DestinationPath $Base -Force
        if (!(Test-Path -LiteralPath $Adb)) { throw "adb.exe를 찾지 못했습니다: $Adb" }
        $sig = Get-AuthenticodeSignature -FilePath $Adb
        if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Google') {
            Remove-Item -LiteralPath $PtDir -Recurse -Force
            throw "adb.exe의 Google 서명을 확인하지 못했습니다 ($($sig.Status)). 다시 실행하세요."
        }
        Ok "platform-tools 준비 (Google 서명 확인): $Adb"
    }

    # ---- 6. Google USB 드라이버 (TWRP 연결 문제 대비용 · 드라이버 저장소에 추가만 함) ----
    Head '6/7 Google USB 드라이버 (비상용으로 미리 준비)'
    $inf = Join-Path $UsbDrvDir 'android_winusb.inf'
    if (Test-Path -LiteralPath $inf) { Ok "이미 있습니다: $UsbDrvDir" }
    else {
        try {
            $xml = (Invoke-WebRequest -Uri 'https://dl.google.com/android/repository/addon2-1.xml' -UseBasicParsing).Content
            $names = @([regex]::Matches($xml, 'usb_driver_r(\d+)-windows\.zip') | ForEach-Object { $_.Value } | Sort-Object { [int]([regex]::Match($_, '\d+').Value) } -Unique)
            if ($names.Count -eq 0) { throw 'Google 저장소 목록에서 USB 드라이버를 찾지 못했습니다.' }
            $zipName = $names[-1]
            $uz = Join-Path $DlDir $zipName
            Get-File "https://dl.google.com/android/repository/$zipName" $uz
            $tmpU = Join-Path $Base '_usbdrv'
            if (Test-Path -LiteralPath $tmpU) { Remove-Item -LiteralPath $tmpU -Recurse -Force }
            Expand-Archive -LiteralPath $uz -DestinationPath $tmpU -Force
            $found = Get-ChildItem -LiteralPath $tmpU -Recurse -Filter 'android_winusb.inf' | Select-Object -First 1
            if (!$found) { throw 'android_winusb.inf를 찾지 못했습니다.' }
            if (Test-Path -LiteralPath $UsbDrvDir) { Remove-Item -LiteralPath $UsbDrvDir -Recurse -Force }
            Move-Item -LiteralPath $found.DirectoryName -Destination $UsbDrvDir
            Remove-Item -LiteralPath $tmpU -Recurse -Force -ErrorAction SilentlyContinue
            Say '드라이버를 Windows 드라이버 저장소에 추가합니다. 관리자 권한 창에서 [예]를 누르세요.'
            $p = Start-Process -FilePath 'pnputil.exe' -ArgumentList "/add-driver `"$inf`"" -Verb RunAs -Wait -PassThru
            if ($p.ExitCode -ne 0 -and $p.ExitCode -ne 3010) { Warn "pnputil 종료 코드 $($p.ExitCode). 비상시 장치 관리자에서 $UsbDrvDir 폴더를 직접 지정하면 됩니다." }
            else { Ok "Google USB 드라이버 준비: $UsbDrvDir (필요할 때만 장치에 연결)" }
        } catch {
            Warn ('Google USB 드라이버 준비 실패: ' + $_.Exception.Message)
            Warn '필수는 아니지만 TWRP 연결 문제 대비용입니다. https://developer.android.com/studio/run/win-usb 에서 받아 C:\Y900\usb_driver 에 풀어 두세요.'
        }
    }

    # ---- 7. Qualcomm USB 드라이버 (EDL 연결용 · lapiSwitch가 쓰는 것과 같은 Qualcomm 공식 배포) ----
    Head '7/7 Qualcomm USB 드라이버 (EDL 연결용)'
    if (Test-QcomDriver) { Ok '이미 설치되어 있습니다.' }
    else {
        try {
            $api = 'https://api.github.com/repos/qualcomm/qcom-usb-kernel-drivers/releases?per_page=20'
            $rels = Invoke-RestMethod -Uri $api -Headers @{ 'User-Agent' = 'Y900Kit' }
            $rel = $rels | Where-Object { !$_.draft -and !$_.prerelease -and $_.tag_name -match 'win' -and ($_.assets | Where-Object { $_.name -eq 'qcom_usb_kernel_drivers_x64.exe' }) } |
                   Sort-Object { [datetime]$_.published_at } -Descending | Select-Object -First 1
            if (!$rel) { throw '정식 Windows 릴리즈를 찾지 못했습니다.' }
            $asset = $rel.assets | Where-Object { $_.name -eq 'qcom_usb_kernel_drivers_x64.exe' } | Select-Object -First 1
            $qexe = Join-Path $DlDir 'qcom_usb_kernel_drivers_x64.exe'
            Say "릴리즈 $($rel.tag_name)"
            Get-File $asset.browser_download_url $qexe
            $sig = Get-AuthenticodeSignature -FilePath $qexe
            if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Qualcomm') { throw "Qualcomm 서명을 확인하지 못했습니다 ($($sig.Status))." }
            Say '설치 창이 뜨면 안내대로 진행하세요. 관리자 권한 창에서 [예]를 누르세요.'
            Start-Process -FilePath $qexe -Verb RunAs -Wait
            if (Test-QcomDriver) { Ok 'Qualcomm USB 드라이버 설치 완료' }
            else { Warn '설치가 확인되지 않습니다. 태블릿 연결 후 lapiSwitch 기기 화면의 드라이버 설치를 사용하세요.' }
        } catch {
            Warn ('Qualcomm 드라이버 자동 설치 실패: ' + $_.Exception.Message)
            Warn '태블릿 연결 후 lapiSwitch 기기 화면의 [다운로드 및 설치]로 설치하면 됩니다.'
        }
    }

    Head '1단계 완료'
    if (Test-PendingReboot) { Warn '설치 프로그램이 재부팅을 요청했습니다. 지금 PC를 재부팅하세요.' }
    Ok 'PC 준비가 끝났습니다. 다음: 2_GET_ROM.bat'
    Say "기록 파일: $log"
    Wait-Exit 0
} catch {
    Write-Host ''
    Write-Host ('[STOP] ' + $_.Exception.Message) -ForegroundColor Red
    Say '해결한 뒤 1_SETUP_PC.bat를 다시 실행하면 끝난 부분은 건너뛰고 이어서 진행합니다.'
    Say "기록 파일: $log"
    Wait-Exit 2
}
