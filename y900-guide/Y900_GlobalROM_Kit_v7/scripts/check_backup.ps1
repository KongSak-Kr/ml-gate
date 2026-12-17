# 6_CHECK_BACKUP(선택): lapiSwitch 백업·DeviceInfo 덤프 검사 · 읽기 전용
# %LOCALAPPDATA%\lapiSwitch 와 C:\Y900\records (그리고 -Path로 준 폴더)에서 가장 최근 TB522FU 백업(manifest.json)과
# 덤프(DeviceInfo.bin)를 찾아 읽기만 합니다. 아무것도 고치거나 옮기거나 지우지 않습니다. 태블릿과 통신하지 않습니다.
# 확인: (a) 국가 코드 칸(oemowninfo.img) 형식, (a2) 그 칸의 위치가 롬 GPT와 같은지, (b) DeviceInfo 리전,
#       (c) 활성 슬롯, (d) 백업 기록(manifest)
# 규칙의 출처는 common.ps1의 "lapiSwitch 백업·덤프 검사" 부분 주석과 아래 주석에 있습니다.
# 원칙: 모르는 것이 하나라도 있으면 "KR 선택 가능"을 내지 않습니다. KR 선택 가능은 (a)(a2)가 통과하고 [문제]가 0개일 때만.
# 결과: 0 = 모두 정상(KR 선택 가능), 2 = 확인하거나 조치할 것이 있음
#   -Path <폴더>      : 기본 위치에 더해 이 폴더도 찾음 (예: lapiSwitch에서 따로 고른 덤프 저장 폴더)
#   -RomImage <폴더>  : 롬 image 폴더를 직접 지정 (롬 검사를 통과해야 하고 gpt_main0.bin이 있어야 함)
#   -RomRoot <폴더>   : 롬을 C:\Y900\rom 이 아닌 곳에 풀었을 때 그 위치 (그 아래에서 검사를 통과한 폴더가 정확히 1개여야 함)
#   -NoDefaultRoots   : 시험용. 기본 위치를 찾지 않고 -Path만 찾음
param([switch]$Auto, [string]$Path, [string]$RomImage, [string]$RomRoot, [switch]$NoDefaultRoots)
$global:KitAuto = [bool]$Auto
. (Join-Path $PSScriptRoot 'common.ps1')
$log = Start-KitLog 'check_backup'

# lapiSwitch d836a89(aef3b81과 동일)가 쓰는 값 (crates/lapiswitch-core/src/backup.rs)
#   24줄 MANIFEST_VERSION = 8, 25줄 MANIFEST_OPERATION = "recovery_deviceinfo_v6"
#   (356-357줄: 덤프·펌웨어 플래싱 등 모든 작업의 백업이 같은 값을 씀, 430-431줄: 다르면 백업을 쓰지 않음)
#   파일 이름: stage1.rs 211줄 "<파티션 이름>.img" → oemowninfo.img, 위치는 <백업 폴더>\Partition\ (backup.rs 414-421줄)
#   슬롯: slot.rs 4-9줄 serde 소문자 → "a" 또는 "b"
#   위치(partition): storage.rs 8-15줄 { name, lun, start_sector, num_sectors } (deny_unknown_fields)
#   위치 규칙: country/oemowninfo.rs 8-19줄 validate_partition (이름 oemowninfo, LUN 0, 크기 = 0x100000)
#             storage.rs 18-26줄 size_bytes (LUN ≤ 5, 섹터 수 > 0, 섹터 4096바이트)
$ManVersion = 8
$ManOperation = 'recovery_deviceinfo_v6'
$OemFileName = 'oemowninfo.img'

$results = New-Object System.Collections.ArrayList
function Add-Result([string]$level, [string]$item, [string]$detail) {
    [void]$results.Add([pscustomobject]@{ 결과 = $level; 항목 = $item; 내용 = $detail })
    $color = @{ '정상' = 'Green'; '주의' = 'Yellow'; '문제' = 'Red' }[$level]
    Write-Host ("[{0}] {1} - {2}" -f $level, $item, $detail) -ForegroundColor $color
}
function Show-Val($v) {
    if ($null -eq $v) { return 'null' }
    if ($v -is [array]) { return "[목록 $($v.Count)개]" }
    return "'$v' ($($v.GetType().Name))"
}
# 백업 기록의 oemowninfo 위치가 lapiSwitch가 받아들이는 모양인지 (정수, 이름·LUN·크기 규칙)
function Test-OemPartition($bp) {
    if ($bp -isnot [System.Management.Automation.PSCustomObject]) { return "위치 기록이 객체가 아닙니다 ($(Show-Val $bp))" }
    $names = @($bp.PSObject.Properties | ForEach-Object { $_.Name } | Sort-Object)
    if (($names -join ',') -cne 'lun,name,num_sectors,start_sector') { return "위치 기록의 항목이 다릅니다 ($($names -join ','))" }
    if ($bp.name -isnot [string] -or $bp.name -cne 'oemowninfo') { return "위치 이름이 oemowninfo가 아닙니다 ($(Show-Val $bp.name))" }
    foreach ($k in 'lun', 'start_sector', 'num_sectors') { if (!(Test-JsonInt $bp.$k)) { return "위치 값 $k 가 정수가 아닙니다 ($(Show-Val $bp.$k))" } }
    if ($bp.lun -ne 0) { return "LUN이 0이 아닙니다 ($($bp.lun))" }
    if ($bp.start_sector -lt 0 -or $bp.num_sectors -le 0) { return '시작 섹터나 섹터 수가 올바르지 않습니다' }
    if ([long]$bp.num_sectors * 4096 -ne $OemInfoSize) { return "크기가 1MiB가 아닙니다 ($($bp.num_sectors)섹터 × 4096)" }
    return ''
}

try {
    Head 'Y900 글로벌롬 키트 v7 · lapiSwitch 백업 검사 (읽기 전용)'
    $roots = @()
    if (!$NoDefaultRoots) { $roots += @($LapiData, $RecDir) }
    if ($Path) {
        if (!(Test-Path -LiteralPath $Path)) { throw "폴더가 없습니다: $Path" }
        $roots += $Path
    }
    Say ('찾는 곳: ' + ($roots -join ' , '))

    $cands = @(Find-LapiBackups $roots)
    $dumps = @(Find-LapiDumps $roots)
    if ($dumps.Count -eq 0 -and !$Path -and !$global:KitAuto) {
        Say 'DeviceInfo 덤프(DeviceInfo.bin)를 찾지 못했습니다. lapiSwitch에서 덤프 저장 폴더를 따로 골랐다면 그 폴더를 지정할 수 있어요.'
        if (Ask-YesNo '덤프 폴더를 직접 고를까요?' $false) {
            Add-Type -AssemblyName System.Windows.Forms
            $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
            $dlg.Description = 'lapiSwitch의 DeviceInfo 덤프 저장 폴더를 선택하세요.'
            $dlg.ShowNewFolderButton = $false
            if ($dlg.ShowDialog() -eq [Windows.Forms.DialogResult]::OK) { $dumps = @(Find-LapiDumps @($dlg.SelectedPath)) }
            $dlg.Dispose()
        }
    }
    $slotTxt = @()
    $oemOk = $false     # (a) 국가 칸 형식 통과
    $locOk = $false     # (a2) 국가 칸 위치가 롬 GPT와 같음
    $entry = $null

    # ===== (d) 백업 기록 + (a) 국가 코드 칸 =====
    Head '백업 (manifest.json · Partition\oemowninfo.img)'
    $tb = @($cands | Where-Object { !$_.Other })
    $good = @($tb | Where-Object { !$_.Problem })
    $sel = if ($good.Count -gt 0) { $good[0] } else { $null }
    # 고른 백업보다 새것(또는 같은 시각)인데 불완전한 백업 폴더가 있으면 문제 (가장 최근 작업이 끊겼을 수 있음)
    $badNewer = @($tb | Where-Object { $_.Problem -and ($null -eq $sel -or $_.When -ge $sel.When) })
    foreach ($x in $badNewer) { Add-Result '문제' '백업 폴더' "$($x.Dir) : $($x.Problem). 가장 최근 백업이 온전하지 않아서 판단하지 않습니다." }
    if ($null -eq $sel) {
        if ($badNewer.Count -eq 0) { Add-Result '문제' '백업' 'TB522FU용 lapiSwitch 백업을 찾지 못했습니다. (리허설 "DeviceInfo 덤프"나 펌웨어 플래싱 3단계에서 생깁니다)' }
    } else {
        $bdir = $sel.Dir
        $man = $sel.Man
        if ($good.Count -gt 1) { Say "TB522FU 백업 $($good.Count)개 중 기록 시각(recorded_at)이 가장 최근인 것을 봅니다." }
        Add-Result '정상' '백업 폴더' $bdir
        $verOk = (Test-JsonInt $man.version) -and $man.version -eq $ManVersion
        $opOk = ($man.operation -is [string]) -and $man.operation -ceq $ManOperation
        $filesOk = ($man.files -is [array])
        if (!$verOk) { Add-Result '문제' '백업 기록' "형식 버전이 정수 $ManVersion 이 아닙니다 ($(Show-Val $man.version)). 이 키트로는 판단할 수 없습니다." }
        if (!$opOk) { Add-Result '문제' '백업 기록' "작업 이름이 '$ManOperation'이 아닙니다 ($(Show-Val $man.operation))." }
        if (!$filesOk) { Add-Result '문제' '백업 기록' "files가 목록이 아닙니다 ($(Show-Val $man.files))." }
        if ($verOk -and $opOk -and $filesOk) { Add-Result '정상' '백업 기록' "TB522FU · 버전 $ManVersion · 기록 시각 $($man.recorded_at)" }

        # (c) 활성 슬롯: 백업을 골랐으면 manifest의 slot이 정확히 "a" (소문자)여야 함
        if (($man.slot -is [string]) -and $man.slot -ceq 'a') { $slotTxt += 'manifest.json=a' }
        else { Add-Result '문제' '활성 슬롯' "manifest.json의 slot이 'a'가 아니거나 없습니다 ($(Show-Val $man.slot)). 진행하지 말고 기기 주인과 상의하세요." }

        if (!($verOk -and $opOk -and $filesOk)) { Add-Result '문제' '국가 코드 칸' '백업 기록 형식이 맞지 않아서 검사하지 않았습니다.' }
        else {
            $ents = @($man.files | Where-Object { $_ -is [System.Management.Automation.PSCustomObject] -and $_.filename -is [string] -and $_.filename -ceq $OemFileName })
            $oemPath = Join-Path $bdir ('Partition\' + $OemFileName)
            if ($ents.Count -ne 1) { Add-Result '문제' '국가 코드 칸' "백업 기록에 $OemFileName 항목이 $($ents.Count)개입니다 (정확히 1개여야 함)." }
            elseif (!(Test-Path -LiteralPath $oemPath -PathType Leaf)) { Add-Result '문제' '국가 코드 칸' "파일이 없습니다: $oemPath" }
            elseif (!(Test-JsonInt $ents[0].size_bytes) -or $ents[0].sha256 -isnot [string] -or $ents[0].sha256 -notmatch '^[0-9a-fA-F]{64}$') { Add-Result '문제' '국가 코드 칸' '백업 기록의 크기·SHA-256 값 형식이 맞지 않습니다.' }
            else {
                $entry = $ents[0]
                $len = (Get-Item -LiteralPath $oemPath).Length
                $sha = (Get-FileHash -LiteralPath $oemPath -Algorithm SHA256).Hash
                if ($len -ne [long]$entry.size_bytes -or $sha -ne $entry.sha256.ToUpperInvariant()) {
                    $entry = $null
                    Add-Result '문제' '국가 코드 칸' 'oemowninfo.img가 백업 기록(크기·SHA-256)과 다릅니다. 백업 파일을 건드리지 말고 도움을 요청하세요.'
                } else {
                    $t = Test-OemOwnInfo (Read-FileBytes $oemPath)
                    if ($t.Ok) { $oemOk = $true; Add-Result '정상' '국가 코드 칸' "형식 정상 (지금 값 $($t.Code))" }
                    else { Add-Result '문제' '국가 코드 칸' "$($t.Reason) → 국가 '유지' 권장" }
                }
            }
        }
    }

    # ===== (a2) 국가 칸 위치: 백업 기록 vs 롬 GPT =====
    # lapiSwitch는 국가를 바꾸기 전에, 펌웨어를 쓴 뒤 기기의 GPT에서 읽은 oemowninfo 위치(Partition 전체: 이름·LUN·시작·섹터 수)가
    # 백업 기록의 위치와 같은지 비교하고, 다르면 오류로 멈춤 (workflow/oemowninfo.rs 58-76줄, validate_partition 73줄).
    # 추천 047 롬은 gpt_main0.bin을 LUN 0에 쓰므로, 펌웨어를 쓴 뒤의 위치는 롬의 gpt_main0.bin과 같다고 봄 (patch 파일은 미확인).
    Head '국가 칸 위치 (백업 기록 vs 롬 GPT)'
    if ($oemOk -and $entry) {
        $bpErr = Test-OemPartition $entry.partition
        if ($bpErr) { Add-Result '문제' '국가 칸 위치' "백업 기록: $bpErr. lapiSwitch는 이 경우 국가 변경을 하지 않습니다 → 국가 '유지' 권장" }
        else {
            $bp = $entry.partition
            # 롬 image 폴더 고르기 (N1)
            $img = $null
            if ($RomImage) {
                try { $img = (Test-RomImage $RomImage).Path } catch { Add-Result '주의' '국가 칸 위치' "지정한 롬 폴더가 롬 검사를 통과하지 못했습니다: $($_.Exception.Message)" }
            } else {
                $rr = if ($RomRoot) { $RomRoot } else { $RomDir }
                $passing = @()
                foreach ($d in @(Find-ImageDirs $rr)) { try { $passing += (Test-RomImage $d).Path } catch { } }
                $passing = @($passing | Select-Object -Unique)
                if ($passing.Count -eq 0) { Add-Result '주의' '국가 칸 위치' "롬 검사를 통과한 image 폴더가 없습니다 ($rr). 모르는 상태라 KR은 권하지 않습니다." }
                elseif ($passing.Count -gt 1) { Add-Result '주의' '국가 칸 위치' "롬 image 폴더가 $($passing.Count)개라 어느 롬으로 설치할지 알 수 없습니다. 6_CHECK_BACKUP 대신 PowerShell에서 -RomImage <설치할 image 폴더>로 지정해 다시 검사하세요." }
                else { $img = $passing[0] }
            }
            if ($img) {
                $gptFile = Join-Path $img 'gpt_main0.bin'
                if (!(Test-Path -LiteralPath $gptFile -PathType Leaf)) { Add-Result '주의' '국가 칸 위치' "롬 폴더에 gpt_main0.bin이 없습니다: $gptFile" }
                else {
                    $g = $null
                    try { $g = Get-GptEntry $gptFile 'oemowninfo' } catch { }
                    $bTxt = "LUN $($bp.lun) · 시작 $($bp.start_sector) · $($bp.num_sectors)섹터"
                    if ($null -eq $g) { Add-Result '주의' '국가 칸 위치' "롬 GPT에서 사용 중인 oemowninfo 항목을 찾지 못했습니다: $gptFile" }
                    elseif ($g.NumSectors -le 0 -or [long]$g.NumSectors * 4096 -ne $OemInfoSize) { Add-Result '주의' '국가 칸 위치' "롬 GPT의 oemowninfo 크기가 1MiB가 아닙니다 (시작 $($g.StartSector), $($g.NumSectors)섹터). lapiSwitch가 받아들이지 않습니다 → 국가 '유지' 권장 ($gptFile)" }
                    elseif ([long]$bp.start_sector -eq $g.StartSector -and [long]$bp.num_sectors -eq $g.NumSectors) {
                        $locOk = $true; Add-Result '정상' '국가 칸 위치' "백업과 롬이 같음 ($bTxt) · 비교한 파일: $gptFile"
                    } else {
                        Add-Result '주의' '국가 칸 위치' "백업($bTxt)과 롬(LUN 0 · 시작 $($g.StartSector) · $($g.NumSectors)섹터)이 다릅니다. KR을 고르면 펌웨어를 다 쓴 뒤 lapiSwitch가 '위치가 다름' 오류로 멈춥니다 → 국가 '유지' 권장 ($gptFile)"
                    }
                }
            }
        }
    } else {
        Say '국가 칸 형식 검사를 통과하지 못해서 위치 비교는 건너뜁니다.'
    }

    # ===== (b) DeviceInfo 덤프 =====
    Head 'DeviceInfo 덤프 (DeviceInfo.bin · info.json)'
    if ($dumps.Count -eq 0) {
        Add-Result '주의' 'DeviceInfo' '덤프가 없어서 확인을 건너뜁니다. (리허설을 하지 않았다면 정상)'
    } else {
        $bin = $dumps[0]
        if ($dumps.Count -gt 1) { Say "덤프 $($dumps.Count)개 중 가장 최근 것을 봅니다." }
        Add-Result '정상' '덤프 폴더' $bin.DirectoryName
        $info = $null
        try { $info = [IO.File]::ReadAllText((Join-Path $bin.DirectoryName 'info.json')) | ConvertFrom-Json } catch { Add-Result '문제' 'DeviceInfo' "info.json을 읽지 못했습니다: $($_.Exception.Message)" }
        if ($info) {
            if ($info.model -isnot [string] -or $info.model -cne 'TB522FU') { Add-Result '문제' 'DeviceInfo' "덤프 모델이 TB522FU가 아닙니다 ($(Show-Val $info.model))" }
            $h = (Get-FileHash -LiteralPath $bin.FullName -Algorithm SHA256).Hash
            if ($info.sha256 -and $h -ne "$($info.sha256)".ToUpperInvariant()) { Add-Result '문제' 'DeviceInfo' 'DeviceInfo.bin이 info.json의 SHA-256과 다릅니다.' }
            # 덤프의 slot은 없을 수도 있음(null). 있으면 정확히 "a" (소문자)여야 함.
            if ($null -ne $info.slot) {
                if (($info.slot -is [string]) -and $info.slot -ceq 'a') { $slotTxt += 'info.json=a' }
                else { Add-Result '문제' '활성 슬롯' "info.json의 slot이 'a'가 아닙니다 ($(Show-Val $info.slot)). 진행하지 말고 기기 주인과 상의하세요." }
            }
        }
        $d = Test-DeviceInfoBin (Read-FileBytes $bin.FullName)
        if ($d.Fatal) { Add-Result '문제' 'DeviceInfo' "구조가 예상과 다릅니다: $($d.Notes)" }
        elseif ($d.Region -eq 'PRC') { Add-Result '정상' 'DeviceInfo 리전' 'PRC (바꾸기 전 정상 상태)' }
        elseif ($d.Region -eq 'ROW') { Add-Result '주의' 'DeviceInfo 리전' '이미 ROW입니다. 전환 작업 뒤의 덤프인지 확인하세요.' }
        else { Add-Result '문제' 'DeviceInfo 리전' "읽지 못했습니다: $($d.Notes)" }
        if (!$d.Fatal -and !$d.MagicOk) { Add-Result '주의' 'DeviceInfo 표시값' "$($d.Notes) (lapiSwitch 자체는 이 값을 검사하지 않음)" }
    }

    # ===== (c) 활성 슬롯 요약 =====
    Head '활성 슬롯'
    $slotBad = @($results | Where-Object { $_.항목 -eq '활성 슬롯' -and $_.결과 -eq '문제' })
    if ($slotBad.Count -eq 0) {
        if ($slotTxt.Count -gt 0) { Add-Result '정상' '활성 슬롯' ($slotTxt -join ', ') }
        else { Add-Result '주의' '활성 슬롯' '백업·덤프에 슬롯 기록이 없습니다. 사전 점검 기록(C:\Y900\records\preflight_*.txt)의 Slot을 보세요.' }
    }

    # ===== 결과 =====
    Head '결과'
    $fails = @($results | Where-Object { $_.결과 -eq '문제' })
    if ($oemOk -and $locOk -and $fails.Count -eq 0) { Ok '국가: KR 선택 가능 (국가 칸 형식·위치가 lapiSwitch 검사와 맞고, [문제] 항목이 없음)' }
    else {
        Warn "국가: '유지' 권장. 위 [문제]/[주의] 때문에 KR이 안전하다고 확인하지 못했습니다. KR을 고르면 펌웨어 설치가 끝난 뒤 국가 단계에서 멈추고, [이어하기]도 같은 곳에서 다시 멈출 수 있어요."
        Say "  '유지'를 고르면 국가 코드는 CN 그대로입니다 (Wi-Fi·지역 설정이 조금 불편할 수 있지만 벽돌 위험은 아님)."
    }
    Say '참고: 추천 047 롬 + lapiSwitch aef3b81·d836a89(이 부분 코드 동일)에서는 펌웨어 설치가 oemowninfo를 쓰지 않습니다 (고르는 rawprogram_save_persist_unsparse0에서 파일 이름이 비어 있음). patch 파일과 다른 롬은 확인하지 않았습니다.'
    Say '백업 폴더는 지우거나 옮기지 마세요. USB나 클라우드에 한 부 더 복사해 두세요.'
    if ($fails.Count -gt 0) { Write-Host "[문제] $($fails.Count)개 항목을 확인하세요." -ForegroundColor Red; Wait-Exit 2 }
    if (!($oemOk -and $locOk)) { Warn 'KR 가능 여부를 확인하지 못해서 종료 코드 2로 끝냅니다 (국가 "유지"로 진행하면 됩니다).'; Wait-Exit 2 }
    Ok '백업 검사 통과'
    Wait-Exit 0
} catch {
    Write-Host ''
    Write-Host ('[STOP] ' + $_.Exception.Message) -ForegroundColor Red
    Say "기록 파일: $log"
    Wait-Exit 2
}
