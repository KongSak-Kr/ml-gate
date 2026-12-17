# 1_SETUP_PC (매뉴얼 2단계): PC 자동 준비
# 7-Zip, Visual Studio Build Tools(C++), Rust를 설치하고 lapiSwitch를 빌드합니다.
# 태블릿은 연결하지 않아도 됩니다. 태블릿에는 아무것도 쓰지 않습니다.
# v7: -Phase Admin = 관리자 권한이 필요한 것만(7-Zip, Build Tools, USB 드라이버), User = 나머지(Rust, lapiSwitch 빌드, adb), All = 전부(예전과 같음)
param([switch]$Auto, [ValidateSet('All','Admin','User')][string]$Phase = 'All')
$DoAdmin = $Phase -ne 'User'
$DoUser  = $Phase -ne 'Admin'
$global:KitAuto = [bool]$Auto
. (Join-Path $PSScriptRoot 'common.ps1')
$log = Start-KitLog $(if ($Phase -eq 'All') { 'setup_pc' } else { "setup_pc_$Phase" })

try {
    Head 'Y900 글로벌롬 키트 v7 · 1_SETUP_PC · PC 자동 준비 (매뉴얼 2단계)'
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

    if ($DoAdmin) {
    # ---- 1. 7-Zip ----
    Head '1/7 7-Zip (압축 프로그램)'
    $z = Find-7z
    $zv = Get-7zVersion $z
    if ($z -and $null -ne $zv -and $zv -ge $Min7zVersion) { Ok "이미 설치되어 있습니다 (버전 $(Format-7zVersion $zv))" }
    else {
        if ($z) { Warn "설치된 7-Zip이 옛 버전입니다 (버전 $(Format-7zVersion $zv)). 보안 문제가 알려진 버전이라 24.09 이상으로 업데이트합니다." }
        $page = (Invoke-WebRequest -Uri 'https://www.7-zip.org/download.html' -UseBasicParsing).Content
        $url = Find-7zDownloadUrl $page
        if (!$url) { throw '7-Zip 다운로드 주소(24.09 이상)를 찾지 못했습니다. https://www.7-zip.org 에서 64-bit x64 최신 버전을 직접 설치한 뒤 다시 실행하세요.' }
        $exe = Join-Path $DlDir (Split-Path -Leaf $url)
        Say "다운로드: $url"
        Get-File $url $exe
        $sig = Get-AuthenticodeSignature -FilePath $exe
        if ($sig.Status -eq 'NotSigned') { Say '참고: 7-Zip 설치 파일은 원래 디지털 서명이 없습니다 (공식 주소에서 받았으니 괜찮아요).' }
        elseif ($sig.Status -ne 'Valid') { throw "7-Zip 설치 파일의 서명 상태가 이상합니다 ($($sig.Status)). 설치하지 않았습니다. 파일을 지우고 다시 실행하세요: $exe" }
        Say '관리자 권한 창에서 [예]를 누르세요.'
        Start-Process -FilePath $exe -ArgumentList '/S' -Verb RunAs -Wait
        $z = Find-7z
        if (!$z) { throw '7-Zip 설치가 확인되지 않습니다. 관리자 권한 창에서 [예]를 눌렀는지 확인하고 다시 실행하세요.' }
        $zv = Get-7zVersion $z
        if ($null -eq $zv -or $zv -lt $Min7zVersion) { throw "7-Zip이 아직 옛 버전입니다 (버전 $(Format-7zVersion $zv)). 7-Zip 창이 열려 있으면 닫고 다시 실행하세요. 계속 안 되면 https://www.7-zip.org 에서 최신 버전을 직접 설치하세요." }
        Ok "7-Zip 설치 완료 (버전 $(Format-7zVersion $zv))"
    }

    # ---- 2. Build Tools ----
    Head '2/7 Visual Studio Build Tools 2022 (C++ 빌드 도구)'
    if ($UsePortable) { Ok '필요 없습니다 (미리 빌드한 lapiSwitch 사용)' }
    elseif (Find-VcTools) { Ok "이미 설치되어 있습니다: $(Find-VcTools)" }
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

    }
    if ($DoUser) {
    # ---- 3. Rust ----
    Head '3/7 Rust (프로그래밍 언어 도구)'
    if ($UsePortable) { Ok '필요 없습니다 (미리 빌드한 lapiSwitch 사용)' }
    elseif (Find-Cargo) { Ok "이미 설치되어 있습니다: $(Find-Cargo)" }
    else {
        $ri = Join-Path $DlDir 'rustup-init.exe'
        Get-File 'https://win.rustup.rs/x86_64' $ri
        & $ri -y --profile minimal --default-host x86_64-pc-windows-msvc
        $rcRust = $LASTEXITCODE
        if ($rcRust -ne 0) { throw "Rust 설치 실패 (rustup-init 종료 코드 $rcRust)" }
        if (!(Find-Cargo)) { throw 'Rust는 설치됐지만 cargo를 찾지 못했습니다. 이 창을 닫고 1_SETUP_PC.bat를 다시 실행하세요.' }
        Ok 'Rust 설치 완료'
    }

    # ---- 4. lapiSwitch ----
    Head '4/7 lapiSwitch 만들기 (설정 1줄 수정 + 빌드)'
    if ($UsePortable) { Ok "키트에 든 lapiSwitch 확인 (SHA-256 일치): $LapiExe" }
    elseif (Test-LapiBuilt) { Ok "이미 만들어져 있습니다: $LapiExe" }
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

        # v7: 화면(GUI) 파일 1개에 '시작할 때 롬 폴더·국가 채우기'를 추가. 바꾸기 전후 지문을 확인함.
        $app = Join-Path $src $AppRel
        if ((Get-FileHash -LiteralPath $app -Algorithm SHA256).Hash -ne $AppOrigHash) { throw '원본 화면 파일(app.rs)이 예상과 다릅니다.' }
        $code = [IO.File]::ReadAllText($app)
        foreach ($e in ([IO.File]::ReadAllText($PrefillJson) | ConvertFrom-Json)) {
            $at = $code.IndexOf($e.old, [StringComparison]::Ordinal)
            if ($at -lt 0 -or $code.IndexOf($e.old, $at + 1, [StringComparison]::Ordinal) -ge 0) { throw '화면 파일에서 바꿀 곳을 정확히 1개 찾지 못했습니다.' }
            $code = $code.Substring(0, $at) + $e.new + $code.Substring($at + $e.old.Length)
        }
        [IO.File]::WriteAllText($app, $code, (New-Object System.Text.UTF8Encoding($false)))
        if ((Get-FileHash -LiteralPath $app -Algorithm SHA256).Hash -ne $AppNewHash) { throw '화면 파일 수정 결과가 예상과 다릅니다.' }
        Ok '자동 입력 추가: 롬 폴더와 국가가 채워진 최종 확인 화면을 바로 엽니다 (동의와 시작은 사람이 누름)'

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
            $rcBuild = $LASTEXITCODE
            if ($rcBuild -ne 0) { throw "빌드 실패 (cargo 종료 코드 $rcBuild). 위쪽에서 처음 나온 error 줄을 확인하세요. (link.exe / SDK 오류면 PC 재부팅 후 다시 실행)" }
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

    }
    if ($DoAdmin) {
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
    $qDir = Join-Path $env:ProgramFiles 'Qualcomm\Qualcomm USB Drivers'
    $qLog = Join-Path $env:ProgramData 'Qualcomm\QUD'
    if (Test-QcomDriver) { Ok '이미 설치되어 있습니다 (qcwdfser.inf).' }
    else {
        # (1) Qualcomm 공식 설치 프로그램 (콘솔 프로그램 · 공식 안내대로 --install, 관리자 권한)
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
            Say '관리자 권한 창에서 [예]를 누르세요. 검은 창이 잠깐 열렸다 저절로 닫힙니다 (누를 것 없음).'
            $p = Start-Process -FilePath $qexe -ArgumentList '--install' -Verb RunAs -Wait -PassThru
            Say "Qualcomm 설치 프로그램 종료 코드: $($p.ExitCode) (설치 기록 폴더: $qLog)"
        } catch {
            Warn ('Qualcomm 설치 프로그램 실행 실패: ' + $_.Exception.Message)
        }

        # (2) 예비 방법: 설치 프로그램이 풀어 둔 드라이버를 Windows 기본 도구(pnputil)로 직접 추가
        #     (이 Windows 빌드의 pnputil은 Qualcomm 설치 프로그램이 쓰는 /force 옵션을 받지 않음)
        if (!(Test-QcomDriver)) {
            $qInf = Join-Path $qDir 'drivers\qcwdfser.inf'
            if (!(Test-Path -LiteralPath $qInf)) { Warn "예비 방법에 쓸 드라이버 파일이 없습니다: $qInf" }
            else {
                $catName = 'qcwdfserial.cat'
                $cm = Select-String -LiteralPath $qInf -Pattern '^\s*CatalogFile(\.\w+)?\s*=\s*([^\s;]+)' | Select-Object -First 1
                if ($cm) { $catName = $cm.Matches[0].Groups[2].Value }
                $cat = Join-Path (Split-Path -Parent $qInf) $catName
                $cs = $null
                if ($catName -match '^[\w.\-]+\.cat$' -and (Test-Path -LiteralPath $cat)) { $cs = Get-AuthenticodeSignature -LiteralPath $cat }
                if ($null -eq $cs -or $cs.Status -ne 'Valid') {
                    $st = if ($cs) { $cs.Status } else { '파일 없음' }
                    Warn "드라이버 카탈로그($catName) 서명을 확인하지 못해서 예비 설치를 하지 않았습니다 ($st)."
                } else {
                    Say "예비 방법: Windows 기본 도구(pnputil)로 드라이버를 추가합니다 (서명 확인: $catName Valid)."
                    Say '관리자 권한 창에서 [예]를 누르세요.'
                    try {
                        $pp = Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\pnputil.exe') -ArgumentList "/add-driver `"$qInf`" /install" -Verb RunAs -Wait -PassThru
                        Say "pnputil 종료 코드: $($pp.ExitCode)"
                    } catch { Warn ('pnputil 실행 실패: ' + $_.Exception.Message) }
                }
            }
        }

        if (Test-QcomDriver) {
            Ok 'Qualcomm USB 드라이버 설치 완료 (qcwdfser.inf)'
            Warn '태블릿 작업 전에 PC를 한 번 재부팅하세요.'
        } else {
            Warn 'Qualcomm USB 드라이버 설치를 확인하지 못했습니다.'
            Say '  관리자 권한 창에서 [예]를 눌렀는지 확인하고 1_SETUP_PC.bat를 다시 실행한 뒤 PC를 재부팅하세요.'
            Say "  그래도 0_STATUS.bat에서 [필요]로 나오면 설치 기록 폴더($qLog)와 logs 폴더를 챙겨 도움을 요청하세요."
        }
    }

    }
    Head '1_SETUP_PC 완료'
    if (Test-PendingReboot) { Warn '설치 프로그램이 재부팅을 요청했습니다. 지금 PC를 재부팅하세요.' }
    if ($DoAdmin -and !(Test-QcomDriver)) { Warn 'Qualcomm USB 드라이버만 아직 없습니다. 태블릿 작업 전까지 위 7/7 안내대로 해결하세요.' }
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
