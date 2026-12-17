# 원클릭 안내 창 (v7). START.bat가 엽니다.
# 하는 일: 기존 스크립트(setup_pc, get_rom, preflight, check_backup, diagnose)를 차례로 실행하고, 결과와 다음 할 일을 한 창에서 보여 줌.
# 하지 않는 일: 태블릿에 쓰지 않음. lapiSwitch의 동의 체크와 [플래싱 시작]은 사람이 직접 누름. 플래싱이 시작되면 PC의 기록 파일만 읽고 USB와 adb는 건드리지 않음.
# -Demo: 아무것도 설치·실행하지 않고 화면만 보여 주는 미리보기. -Shots <폴더>: 미리보기를 자동으로 넘기며 화면을 저장(시험용).
param([switch]$Demo, [string]$Shots = '')
$global:KitAuto = $true
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms
trap { [void][System.Windows.MessageBox]::Show("창을 열지 못했어요.`n$($_.Exception.Message)`n`n키트 ZIP을 C:\Y900Kit 폴더에 풀고 그 안의 START.bat를 실행했는지 확인하세요.", 'Y900 글로벌롬'); exit 1 }
. (Join-Path $PSScriptRoot 'common.ps1')
if ($Shots) { $Demo = [switch]$true }

# 창은 하나만
$mutex = New-Object System.Threading.Mutex($false, 'Local\Y900Kit_OneClick')
$owned = $false
try { $owned = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $owned = $true }
if (!$owned) { [void][System.Windows.MessageBox]::Show('이미 열려 있습니다. 작업 표시줄에서 "Y900 글로벌롬" 창을 찾아보세요.', 'Y900 글로벌롬'); exit 0 }

$JobDir   = Join-Path $LogDir 'oneclick'
$RebootMark = Join-Path $RecDir 'driver_installed_at.txt'
$StateFile = Join-Path $LapiData 'state.json'
$Manual   = Join-Path $Kit 'START_HERE.html'
New-Item -ItemType Directory -Path $JobDir -Force | Out-Null
if (!$Demo) { New-Item -ItemType Directory -Path $RecDir -Force | Out-Null }

# ---------- 화면 ----------
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="Y900 글로벌롬" Width="980" Height="720" MinWidth="860" MinHeight="620" WindowStartupLocation="CenterScreen" Background="#F4F6F9" FontFamily="Malgun Gothic" FontSize="15" Foreground="#172235">
 <Window.Resources>
  <Style TargetType="Button"><Setter Property="Padding" Value="18,9"/><Setter Property="Margin" Value="8,0,0,0"/><Setter Property="Cursor" Value="Hand"/>
   <Setter Property="Background" Value="White"/><Setter Property="BorderBrush" Value="#CFD6DE"/><Setter Property="Foreground" Value="#172235"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
    <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.88"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#1D7DB5"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style TargetType="RadioButton"><Setter Property="Margin" Value="0,5"/><Setter Property="VerticalContentAlignment" Value="Center"/></Style>
  <Style TargetType="CheckBox"><Setter Property="Margin" Value="0,5"/><Setter Property="VerticalContentAlignment" Value="Center"/></Style>
 </Window.Resources>
 <Grid>
  <Grid.ColumnDefinitions><ColumnDefinition Width="230"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
  <Border Background="#13263B" Padding="22,26"><DockPanel>
   <StackPanel DockPanel.Dock="Top"><TextBlock Text="LEGION Y900 13" Foreground="#7FD8D1" FontSize="12" FontWeight="Bold"/><TextBlock Text="글로벌롬 설치" Foreground="White" FontSize="23" FontWeight="Bold" Margin="0,4,0,22"/></StackPanel>
   <TextBlock x:Name="Ver" DockPanel.Dock="Bottom" Foreground="#8FA3B8" FontSize="12" Text="키트 v7" TextWrapping="Wrap"/>
   <StackPanel x:Name="Steps"/></DockPanel></Border>
  <DockPanel Grid.Column="1" Margin="30,26,30,20">
   <StackPanel DockPanel.Dock="Top"><TextBlock x:Name="Head" FontSize="25" FontWeight="Bold" TextWrapping="Wrap"/><TextBlock x:Name="Desc" Margin="0,8,0,12" TextWrapping="Wrap" Foreground="#46566A" LineHeight="23"/>
    <StackPanel x:Name="BarBox" Margin="0,0,0,12"><ProgressBar x:Name="Bar" Height="10" Maximum="100" Foreground="#0F6E69" Background="#DDE3EA" BorderThickness="0"/><TextBlock x:Name="BarText" Margin="0,6,0,0" FontSize="13.5" Foreground="#5D6B7B" TextWrapping="Wrap"/></StackPanel></StackPanel>
   <DockPanel DockPanel.Dock="Bottom" Margin="0,14,0,0" LastChildFill="False">
    <Button x:Name="BtnManual" DockPanel.Dock="Left" Margin="0" Content="설명서 · 멈춰야 할 때"/><Button x:Name="BtnLogs" DockPanel.Dock="Left" Content="기록 폴더"/>
    <Button x:Name="BtnMain" DockPanel.Dock="Right" Background="#0F6E69" BorderBrush="#0F6E69" Foreground="White" FontWeight="Bold" MinWidth="150"/><Button x:Name="BtnAlt" DockPanel.Dock="Right"/></DockPanel>
   <ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel>
    <Border x:Name="Note" CornerRadius="10" Padding="16,12" Margin="0,0,0,12"><TextBlock x:Name="NoteText" TextWrapping="Wrap" LineHeight="23"/></Border>
    <StackPanel x:Name="Rows"/>
    <StackPanel x:Name="Ask">
     <TextBlock FontWeight="Bold" Text="1. 바꾸기 전 Play 무결성 결과 (설명서 6단계)"/>
     <RadioButton x:Name="IntPass" GroupName="i" Content="Basic과 Device가 둘 다 ✓ 였어요 (Strong은 상관없음)"/>
     <RadioButton x:Name="IntFail" GroupName="i" Content="Basic이나 Device가 ✗ 였어요"/>
     <RadioButton x:Name="IntSkip" GroupName="i" Content="확인을 못 했어요"/>
     <StackPanel x:Name="SkipBox" Margin="24,2,0,6"><TextBlock TextWrapping="Wrap" FontSize="13.5" Foreground="#B86E00" Text="나중에 무결성이 깨져도 원래 불량이었는지 알 수 없어요. 그래도 진행하려면 기준값 없이 진행 이라고 그대로 입력하세요."/><TextBox x:Name="SkipText" Margin="0,6,0,0" Padding="8,5" Width="260" HorizontalAlignment="Left"/></StackPanel>
     <TextBlock FontWeight="Bold" Margin="0,14,0,0" Text="2. 국가 코드"/>
     <RadioButton x:Name="CtyKR" GroupName="c" Content="한국 (KR) · 한국에서 쓸 때"/>
     <RadioButton x:Name="CtyKeep" GroupName="c" Content="변경 안 함 (CN 그대로) · 가장 단순"/>
     <TextBlock TextWrapping="Wrap" FontSize="13.5" Foreground="#5D6B7B" Text="KR은 롬을 다 설치한 뒤에야 국가 칸 형식을 검사해요. 형식이 다르면 부팅 전에 멈추고, 이어하기로도 풀리지 않을 수 있어요. 실제로 해 본 1대에서는 형식이 정상이라 성공했어요. 화면 언어 한국어는 어느 쪽이든 쓸 수 있어요."/>
     <TextBlock FontWeight="Bold" Margin="0,14,0,0" Text="3. 마지막 확인"/>
     <CheckBox x:Name="Ok1"><TextBlock TextWrapping="Wrap" Text="태블릿의 사진·앱·계정이 모두 지워지는 것을 알고, 필요한 파일을 옮겨 뒀어요."/></CheckBox>
     <CheckBox x:Name="Ok2"><TextBlock TextWrapping="Wrap" Text="태블릿에 업데이트 '다시 시작' 알림이 없고, 구글 계정을 지웠어요(남겨 뒀다면 아이디와 비밀번호를 알아요)."/></CheckBox>
     <CheckBox x:Name="Ok3"><TextBlock TextWrapping="Wrap" Text="펌웨어 설치가 시작되면 중국롬으로 되돌릴 수 없고, 부팅이 안 되거나 은행 앱이 안 될 위험이 있다는 것을 읽었어요."/></CheckBox>
    </StackPanel></StackPanel></ScrollViewer>
  </DockPanel>
 </Grid>
</Window>
'@
$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($n in 'Steps','Ver','Head','Desc','BarBox','Bar','BarText','Note','NoteText','Rows','Ask','IntPass','IntFail','IntSkip','SkipBox','SkipText','CtyKR','CtyKeep','Ok1','Ok2','Ok3','BtnManual','BtnLogs','BtnMain','BtnAlt') { $ui[$n] = $win.FindName($n) }
if ($Demo) { $win.Title = '[미리보기] Y900 글로벌롬'; $ui.Ver.Text = "키트 v7`n미리보기 · 실제로 아무것도 하지 않아요" }

function Brush([string]$c) { return (New-Object System.Windows.Media.BrushConverter).ConvertFromString($c) }
$StepNames = @('PC 준비', '글로벌롬 받기', '태블릿 연결', '사전 점검', '마지막 확인', '설치', '마무리')
$stepText = @()
foreach ($s in $StepNames) { $t = New-Object System.Windows.Controls.TextBlock; $t.FontSize = 15.5; $t.Margin = '0,0,0,15'; [void]$ui.Steps.Children.Add($t); $stepText += $t }
# $at: 지금 단계(0부터). 앞 단계는 완료 표시
function Set-Step([int]$at) {
    for ($i = 0; $i -lt $StepNames.Count; $i++) {
        $mark = if ($i -lt $at) { '✓' } elseif ($i -eq $at) { '●' } else { '○' }
        $stepText[$i].Text = "$mark  $($StepNames[$i])"
        $stepText[$i].Foreground = Brush $(if ($i -lt $at) { '#7FD8D1' } elseif ($i -eq $at) { '#FFFFFF' } else { '#71869C' })
        $stepText[$i].FontWeight = if ($i -eq $at) { 'Bold' } else { 'Normal' }
    }
}
function Show-El($e, [bool]$on) { $e.Visibility = if ($on) { 'Visible' } else { 'Collapsed' } }
function Set-Note([string]$kind, [string]$text) {
    Show-El $ui.Note ([bool]$text)
    $c = @{ info = '#EDF5FC'; ok = '#E9F6EF'; warn = '#FFF6E5'; red = '#FDEEEE' }[$kind]
    if ($c) { $ui.Note.Background = Brush $c }
    if ($ui.NoteText.Text -cne $text) { $ui.NoteText.Text = $text }
}
function Set-Bar([double]$pct, [string]$text) { Show-El $ui.BarBox ($pct -ge 0); if ($pct -ge 0) { $ui.Bar.Value = [math]::Min(100, $pct) }; $ui.BarText.Text = $text }
$script:rowKey = ''
# $rows: @(상태, 글) 배열. 상태 ok / run / wait / warn / bad / num
function Set-Rows($rows) {
    $key = ($rows | ForEach-Object { $_ -join '|' }) -join "`n"
    if ($key -ceq $script:rowKey) { return }
    $script:rowKey = $key
    $ui.Rows.Children.Clear()
    $n = 0
    foreach ($r in $rows) {
        $n++
        $g = New-Object System.Windows.Controls.DockPanel; $g.Margin = '0,0,0,9'
        $m = New-Object System.Windows.Controls.TextBlock; $m.Width = 30; $m.FontWeight = 'Bold'
        $m.Text = switch ($r[0]) { ok { '✓' } run { '●' } wait { '○' } warn { '!' } bad { '✗' } default { "$n." } }
        $m.Foreground = Brush $(switch ($r[0]) { ok { '#1D7A4D' } run { '#0F6E69' } wait { '#9AA8B6' } warn { '#B86E00' } bad { '#B42323' } default { '#0F6E69' } })
        $x = New-Object System.Windows.Controls.TextBlock; $x.Text = $r[1]; $x.TextWrapping = 'Wrap'; $x.LineHeight = 22
        [void]$g.Children.Add($m); [void]$g.Children.Add($x); [void]$ui.Rows.Children.Add($g)
    }
}
function Set-Page([string]$page, [int]$step, [string]$head, [string]$desc, [string]$main = '', [string]$alt = '') {
    $script:page = $page; $script:pageAt = Get-Date; $script:sig = $null
    Set-Step $step
    $ui.Head.Text = $head; $ui.Desc.Text = $desc
    $ui.BtnMain.Content = $main; Show-El $ui.BtnMain ([bool]$main); $ui.BtnMain.IsEnabled = $true
    $ui.BtnAlt.Content = $alt; Show-El $ui.BtnAlt ([bool]$alt); $ui.BtnAlt.IsEnabled = $true
    Show-El $ui.Ask $false; Set-Bar -1 ''; Set-Note info ''; Set-Rows @()
}
function Open-Manual([string]$anchor = '') {
    if ($Demo) { return }
    try { Start-Process ((New-Object Uri $Manual).AbsoluteUri + $anchor) } catch { try { Invoke-Item -LiteralPath $Manual } catch { } }
}

# ---------- 작업 실행 ----------
# 스크립트를 숨은 창에서 돌리고 출력은 파일로 받음 (UTF-8). 관리자 작업은 권한 창이 한 번 뜸.
function Start-KitJob([string]$name, [string]$script, [string]$extra = '', [bool]$admin = $false) {
    $out = Join-Path $JobDir ("{0}_{1}.txt" -f $name, (Get-Date -Format 'yyyyMMdd_HHmmss_fff'))
    $job = [pscustomobject]@{ Name = $name; Out = $out; Proc = $null; At = (Get-Date); DemoSec = 2; Pid0 = 0 }
    if ($Demo) { return $job }
    $path = Join-Path $PSScriptRoot $script
    $inner = "chcp 65001>nul & powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$path`" -Auto $extra > `"$out`" 2>&1"
    $a = @{ FilePath = (Join-Path $env:SystemRoot 'System32\cmd.exe'); ArgumentList = "/d /s /c `"$inner`""; WindowStyle = 'Hidden'; PassThru = $true }
    if ($admin) { $a.Verb = 'RunAs' }
    $job.Proc = Start-Process @a
    try { [void]$job.Proc.Handle } catch { }   # 끝난 뒤에도 종료 코드를 읽을 수 있게 잡아 둠
    if (@('setup_admin', 'setup_user', 'get_rom') -contains $name) { try { [IO.File]::WriteAllText((Join-Path $RecDir "job_$name.txt"), "$($job.Proc.Id)|$out") } catch { } }
    return $job
}
# 창을 닫았다가 다시 열었을 때, 뒤에서 아직 돌고 있는 준비 작업이 있으면 새로 시작하지 않고 이어서 지켜봄
function Find-RunningJob([string]$name) {
    if ($Demo) { return $null }
    $f = Join-Path $RecDir "job_$name.txt"
    if (!(Test-Path -LiteralPath $f)) { return $null }
    $a = (Read-Shared $f) -split '\|', 2
    if ($a.Count -ne 2 -or $a[0] -notmatch '^\d+$') { return $null }
    $w = Get-CimInstance Win32_Process -Filter "ProcessId=$($a[0])" -ErrorAction SilentlyContinue
    if (!$w -or $w.Name -ne 'cmd.exe' -or [math]::Abs(($w.CreationDate - (Get-Item -LiteralPath $f).LastWriteTime).TotalSeconds) -gt 120) { return $null }
    return [pscustomobject]@{ Name = $name; Out = $a[1]; Proc = $null; At = (Get-Date); DemoSec = 0; Pid0 = [int]$a[0] }
}
function Test-JobDone($job) { if ($Demo) { return (((Get-Date) - $job.At).TotalSeconds -ge $job.DemoSec) }; if ($job.Pid0) { return !(Get-CimInstance Win32_Process -Filter "ProcessId=$($job.Pid0)" -ErrorAction SilentlyContinue) }; return $job.Proc.HasExited }
function Get-JobCode($job) { if ($Demo) { return 0 }; try { return $job.Proc.ExitCode } catch { return $null } }
function Read-Shared([string]$p) {
    if (!(Test-Path -LiteralPath $p)) { return '' }
    try {
        $fs = [IO.File]::Open($p, 'Open', 'Read', 'ReadWrite,Delete')
        try { $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8); return $sr.ReadToEnd() } finally { $fs.Dispose() }
    } catch { return '' }
}
# 실패 이유: [STOP] 줄과 그 뒤 안내 몇 줄
function Get-JobReason($job) {
    $l = @((Read-Shared $job.Out) -split "`r?`n" | Where-Object { $_.Trim() })
    $i = -1; for ($k = 0; $k -lt $l.Count; $k++) { if ($l[$k] -match '\[STOP\]|\[주의\] 자동 다운로드|\[주의\] 받은 파일') { $i = $k } }
    if ($i -lt 0) { return (($l | Select-Object -Last 3) -join "`n") }
    return (($l[$i..([math]::Min($i + 4, $l.Count - 1))] -replace '^\[STOP\]\s*', '') -join "`n")
}
function Get-JobStage($job) { $m = [regex]::Matches((Read-Shared $job.Out), '(?m)^=== (.+?) ===\s*$'); if ($m.Count) { return $m[$m.Count - 1].Groups[1].Value }; return '' }

# PC 잠들기 방지 (이 창이 열려 있는 동안. 설치 중에는 화면도 켜 둠)
Add-Type -Namespace Y900Kit -Name Power -MemberDefinition '[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);'
function Set-Awake([string]$mode) { if ($Demo) { return }; $f = @{ off = [uint32]2147483648; pc = [uint32]2147483649; screen = [uint32]2147483651 }[$mode]; [void][Y900Kit.Power]::SetThreadExecutionState($f) }

# ---------- 상태 ----------
$script:page = ''; $script:busy = $false
$script:jobAdmin = $null; $script:jobUser = $null; $script:jobRom = $null; $script:job = $null
$script:romPath = ''; $script:romGB = 16.9; $script:checks = @(); $script:preAt = [datetime]::MinValue
$script:lapi = $null; $script:lapiAt = $null; $script:stage = ''; $script:logFile = ''; $script:logLen = -1; $script:logAt = Get-Date
$script:bkJob = $null; $script:bkText = ''; $script:failed = ''; $script:copy = $null; $script:poll = $null; $script:resume = $false; $script:demoAt = 0; $script:oldLog = ''; $script:oldLen = 0
$script:st = $null; $script:base = ''; $script:resumes = 0; $script:finalCopy = $false; $script:country = ''; $script:bkState = 'ok'; $script:started = $false; $script:troubleGroup = ''; $script:sig = $null; $script:hadState = $false

# lapiSwitch의 저장 상태. stage는 거칠어서(원본으로 되돌린 실패도 DONE) recovery.phase로 판정함.
#   pre  = 태블릿에 쓰기 전 / mid = 태블릿을 바꾸는 중(롬 설치 전) / late = 롬 설치가 시작됨
#   done = 작업 완료 / restored = 원본으로 되돌림 / unknown = 파일은 있는데 읽지 못함 / '' = 기록 없음
# 값: 묶음, 진행률, 설명, 새 기록이 없으면 알릴 시간(초)
$PhaseInfo = @{
    PREFLIGHT = @('pre', 5, '롬과 태블릿을 확인하고 원본을 PC에 백업해요 (태블릿 화면이 꺼져도 정상)', 180); BACKED_UP = @('pre', 14, '원본 백업이 끝났어요', 120)
    STAGING = @('mid', 18, '작업용 화면을 준비하고 있어요', 120); STAGED = @('mid', 22, '작업용 화면으로 재시작해요', 60)
    RECOVERY_REQUESTED = @('mid', 25, '작업용 화면(TWRP)으로 재시작해요', 60); RECOVERY_WAITING = @('mid', 26, '작업용 화면(TWRP) 연결을 기다려요. 최대 3분', 60)
    PLANNED = @('mid', 28, '리전을 바꾸고 있어요 (태블릿에 낯선 화면이 나와도 정상)', 90); WRITE_PENDING = @('mid', 29, '리전을 바꾸고 있어요', 90); REGION_VERIFIED = @('mid', 30, '리전이 바뀐 것을 확인했어요', 60)
    EDL_REQUESTED = @('mid', 31, '설치 모드로 재시작해요', 60); EDL_WAITING = @('mid', 32, '설치 모드(EDL) 연결을 기다려요. 최대 3분', 60)
    RESTORING = @('mid', 34, '임시로 바꾼 부분을 되돌리고 있어요', 120); ORIGINALS_RESTORED = @('mid', 36, '글로벌롬을 쓸 준비를 하고 있어요', 120)
    FIRMWARE_WRITING = @('late', 38, '글로벌롬을 설치하고 있어요. 이제 되돌릴 수 없으니 그대로 두세요', 300); FINAL_REBOOT = @('late', 97, '마무리하고 재시작해요', 120)
    DONE = @('done', 100, '작업이 끝났어요', 600); RESTORED = @('restored', 100, '원본으로 되돌렸어요', 600)
}
function Read-State {
    $o = [pscustomobject]@{ Group = ''; Phase = ''; Convert = $false; Warn = @(); Time = [datetime]::MinValue }
    $f = Get-Item -LiteralPath $StateFile -ErrorAction SilentlyContinue
    if (!$f) { return $o }
    $o.Time = $f.LastWriteTime; $o.Group = 'unknown'
    try {
        $j = Read-Shared $StateFile | ConvertFrom-Json
        $ph = "$($j.recovery.phase)"
        if ($PhaseInfo.ContainsKey($ph)) { $o.Phase = $ph; $o.Group = $PhaseInfo[$ph][0]; $o.Convert = ($null -ne $j.request.CONVERT); $o.Warn = @($j.warnings | Where-Object { $_ }) }
    } catch { }
    return $o
}
# 지금 열려 있는 lapiSwitch (이 창이 연 것이 아니어도)
function Get-LapiProc { if ($Demo) { return $null }; return (Get-Process -Name ([IO.Path]::GetFileNameWithoutExtension($LapiExe)) -ErrorAction SilentlyContinue | Select-Object -First 1) }
function Test-LapiOpen { return [bool]($script:lapi -and !$script:lapi.HasExited) }
# lapiSwitch에서 저장 위치를 바꿨으면 기록과 백업은 그 폴더에 있음
function Get-LapiRoot { try { $v = "$((Read-Shared (Join-Path $LapiData 'preferences.json') | ConvertFrom-Json).storage_root)"; if ($v -and (Test-Path -LiteralPath $v -PathType Container)) { return $v } } catch { }; return $LapiData }
# 새로 시작하기 전에 항상 거침: 열려 있는 lapiSwitch가 있으면 다시 붙고, 끝나지 않은 작업이 있으면 이어하기 화면으로. 처리했으면 $true
function Test-Busy {
    if ($Demo) { return $false }
    $p = Get-LapiProc
    if ($p) { Enter-Attach $p; return $true }
    $s = Read-State
    if (@('mid', 'late', 'unknown') -contains $s.Group) { Enter-Resume $s.Group; return $true }
    return $false
}

# 꼭 필요한 것 중 빠진 것의 이름. Google USB 드라이버는 비상용이라 한 번만 시도하고, 없어도 막지 않음
function Get-AdminMissing {
    $m = @()
    if (!(Test-7zOk)) { $m += '7-Zip' }
    if (!$UsePortable -and !(Find-VcTools)) { $m += 'Microsoft 빌드 도구' }
    if (!(Test-QcomDriver)) { $m += 'Qualcomm USB 드라이버' }
    return $m
}
function Test-AdminOk { return (@(Get-AdminMissing).Count -eq 0) }
function Test-UserOk { return [bool]((Test-LapiBuilt) -and (Test-Path -LiteralPath $Adb)) }
function Find-Rom { foreach ($d in @(Find-ImageDirs $RomDir)) { try { return (Test-RomImage $d) } catch { } }; return $null }
function Test-7zOk { $v = Get-7zVersion (Find-7z); return ($null -ne $v -and $v -ge $Min7zVersion) }
function Get-Need {
    if ($Demo) { return [pscustomobject]@{ Admin = $true; User = $true; Rom = $true; Sz = $true } }
    $rom = Find-Rom
    if ($rom) { $script:romPath = $rom.Path; $script:romGB = $rom.SizeGB }
    return [pscustomobject]@{
        Admin = !(Test-AdminOk) -or (!(Test-Path -LiteralPath (Join-Path $UsbDrvDir 'android_winusb.inf')) -and !(Test-Path -LiteralPath (Join-Path $RecDir 'usbdrv_tried.txt')))
        User  = !(Test-UserOk)
        Rom   = ($null -eq $rom)
    }
}
function Test-NeedReboot {
    if ($Demo -or !(Test-Path -LiteralPath $RebootMark)) { return $false }
    $t = [datetime]::MinValue
    if (![datetime]::TryParse((Get-Content -LiteralPath $RebootMark -TotalCount 1), [ref]$t)) { return $false }
    return ((Get-CimInstance Win32_OperatingSystem).LastBootUpTime -lt $t)
}
# ---------- 각 화면 ----------
function Enter-Welcome {
    Set-Page 'welcome' 0 '시작하기 전에' '시작을 누르면 필요한 프로그램과 글로벌롬을 알아서 준비해요. 태블릿은 아직 연결하지 않아도 돼요.' '시작하기'
    Set-Note warn "꼭 읽어 주세요`n· 태블릿의 데이터가 모두 지워져요.`n· 이 키트로 1대를 성공했지만, 커뮤니티에는 부팅이 안 된 사례도 3건 있어요(2건은 복구).`n· 바꾼 뒤 은행·결제 앱이 안 될 수 있어요. 자세한 내용은 설명서의 '위험과 보고 사례'에 있어요."
    $free = Get-FreeGB 'C'
    Set-Rows @(
        @('num', '사람이 하는 일: 관리자 권한 [예] 한 번, 태블릿에서 [허용] 두 번, 확인 질문, 마지막 [플래싱 시작].'),
        @('num', $(if ($UsePortable) { 'PC 준비: 대부분 롬(9.4GB) 받는 시간이에요. 이미 된 것은 건너뛰어요.' } else { 'PC 준비: 처음이면 30분~1시간. 이미 된 것은 건너뛰어요.' })),
        @('num', "C드라이브 여유 공간: ${free}GB (처음이면 $(if ($UsePortable) { 45 } else { 60 })GB 이상 권장)"),
        @('num', '그동안 태블릿은 시스템 업데이트를 하지 마세요.'))
}
function Start-Admin {
    if (!$Demo -and !(Test-QcomDriver)) { [IO.File]::WriteAllText($RebootMark, (Get-Date).ToString('yyyy-MM-ddTHH:mm:ss')) }   # 드라이버를 새로 까는 경우에만 재시작 안내
    Set-Note info '관리자 권한 창이 뜨면 [예]를 누르세요. 한 번만 물어봐요.'
    try { $script:jobAdmin = Start-KitJob 'setup_admin' 'setup_pc.ps1' '-Phase Admin' $true; $script:stAdmin = 'run'; if (!$Demo) { [IO.File]::WriteAllText((Join-Path $RecDir 'usbdrv_tried.txt'), '1') } }
    catch { $script:stAdmin = 'bad'; $script:adminWhy = '관리자 권한 창에서 [예]를 누르지 않았어요. [다시 시도]를 누르고 [예]를 눌러 주세요.' }
}
function Start-Prep {
    Set-Awake 'pc'
    Set-Page 'prep' 0 '준비하고 있어요' '끝날 때까지 이 창을 닫지 마세요. 다른 일을 해도 괜찮아요.'
    $n = Get-Need; $script:need = $n; $script:noSpace = $false
    $script:jobAdmin = Find-RunningJob 'setup_admin'; $script:jobUser = Find-RunningJob 'setup_user'; $script:jobRom = Find-RunningJob 'get_rom'
    $script:stAdmin = if ($script:jobAdmin) { 'run' } elseif ($n.Admin) { 'wait' } else { 'ok' }
    $script:stUser = if ($script:jobUser) { 'run' } elseif ($n.User) { 'wait' } else { 'ok' }
    $script:stRom = if ($script:jobRom) { 'run' } elseif ($n.Rom) { 'wait' } else { 'ok' }
    if ($script:stRom -eq 'wait' -and !$Demo -and !(Get-ChildItem -LiteralPath $RomDir -Filter '*.rar' -File -ErrorAction SilentlyContinue)) {
        $free = Get-FreeGB 'C'
        if ($free -ge 0 -and $free -lt 35) { $script:noSpace = $true; Set-Note red "C드라이브 여유 공간이 ${free}GB예요. 35GB 이상 비운 뒤 다시 시도하세요."; Show-El $ui.BtnMain $true; $ui.BtnMain.Content = '다시 시도'; return }
    }
    if ($script:stAdmin -eq 'wait') { Start-Admin }
}
# 실패한 것만 다시. 돌고 있는 것은 그대로 둠
function Restart-Prep {
    if ($script:noSpace) { Start-Prep; return }
    Show-El $ui.BtnMain $false; Show-El $ui.BtnAlt $false; Set-Note info '다시 시도하고 있어요.'
    if ($script:stUser -eq 'bad') { $script:stUser = 'wait' }
    if ($script:stRom -eq 'bad') { $script:stRom = 'wait' }
    if ($script:stAdmin -eq 'bad') { Start-Admin }
}
function Update-Prep {
    if ($script:noSpace) { return }
    # 종료 코드 대신 실제로 깔렸는지로 판정 (관리자 작업의 종료 코드는 읽지 못할 수 있음)
    if ($script:stAdmin -eq 'run' -and (Test-JobDone $script:jobAdmin)) {
        if ($Demo -or (Test-AdminOk)) { $script:stAdmin = 'ok' } else {
            $script:stAdmin = 'bad'; $script:adminWhy = "설치되지 않은 것: $(@(Get-AdminMissing) -join ', ')"
            $o = Read-Shared $script:jobAdmin.Out
            if ($o -match '\[STOP\]') { $script:adminWhy += "`n$(Get-JobReason $script:jobAdmin)" } else { $w = @([regex]::Matches($o, '(?m)^\[주의\] (.+?)\s*$') | ForEach-Object { $_.Groups[1].Value }); if ($w.Count) { $script:adminWhy += "`n$($w[-1])" } }
        }
    }
    if ($script:stUser -eq 'wait' -and $script:stAdmin -eq 'ok') { $script:jobUser = Start-KitJob 'setup_user' 'setup_pc.ps1' '-Phase User'; if ($Demo) { $script:jobUser.DemoSec = 3 }; $script:stUser = 'run' }
    if ($script:stUser -eq 'run' -and (Test-JobDone $script:jobUser)) {
        if ($Demo -or (Test-UserOk)) { $script:stUser = 'ok' } else { $script:stUser = 'bad' }
    }
    if ($script:stRom -eq 'wait' -and ($Demo -or (Test-7zOk))) { $script:jobRom = Start-KitJob 'get_rom' 'get_rom.ps1'; if ($Demo) { $script:jobRom.DemoSec = 5 }; $script:stRom = 'run' }
    if ($script:stRom -eq 'run' -and (Test-JobDone $script:jobRom)) {
        $r = if ($Demo) { [pscustomobject]@{ Path = 'C:\Y900\rom\demo\image'; SizeGB = 16.9 } } else { Find-Rom }
        if ($r) { $script:stRom = 'ok'; $script:romPath = $r.Path; $script:romGB = $r.SizeGB } else { $script:stRom = 'bad' }
    }
    # 표시
    $tA = '프로그램과 USB 드라이버 설치'; if ($script:stAdmin -eq 'run') { $s = Get-JobStage $script:jobAdmin; $tA += if ($s -match '^2/7') { ' · Microsoft 빌드 도구 (가장 오래 걸려요)' } elseif ($s -match '^\d/7 (.+)$') { " · $($Matches[1])" } else { ' · 관리자 권한 창에서 [예]를 누르세요' } }
    $tU = $(if ($UsePortable) { '설치 도구(lapiSwitch) 확인' } else { '설치 도구(lapiSwitch) 만들기' }); if ($script:stUser -eq 'run') { $s = Get-JobStage $script:jobUser; if ($s -match '^\d/7 (.+)$') { $tU += " · $($Matches[1])" } }
    $tR = '글로벌롬 받기와 검사'; $romPct = 0
    if ($script:stRom -eq 'run') {
        $part = Join-Path $RomDir "$RomName.rar.part"; $len = 0
        if ($Demo) { $len = $RomSize * [math]::Min(1, ((Get-Date) - $script:jobRom.At).TotalSeconds / 4) } elseif (Test-Path -LiteralPath $part) { $len = (Get-Item -LiteralPath $part).Length }
        $rar = !$Demo -and (Test-Path -LiteralPath (Join-Path $RomDir "$RomName.rar"))
        if ($rar -or $len -ge $RomSize) { $romPct = 85; $tR += ' · 파일 확인과 압축 풀기 (몇 분)' } else { $romPct = 80 * $len / $RomSize; $tR += (' · {0:N1} / {1:N1}GB' -f ($len / 1GB), ($RomSize / 1GB)) }
    } elseif ($script:stRom -eq 'ok') { $romPct = 100 }
    $rows = @(@($script:stAdmin, $tA), @($script:stUser, $tU), @($script:stRom, $tR))
    Set-Rows $rows
    $pA = if ($script:stAdmin -eq 'ok') { 100 } elseif ($script:stAdmin -eq 'run' -and (Get-JobStage $script:jobAdmin) -match '^(\d)/7') { [int]$Matches[1] * 12 } else { 0 }
    $pU = if ($script:stUser -eq 'ok') { 100 } elseif ($script:stUser -eq 'run') { 40 } else { 0 }
    Set-Bar (0.35 * $pA + 0.2 * $pU + 0.45 * $romPct) ''
    Set-Step $(if ($script:stAdmin -eq 'ok' -and $script:stUser -eq 'ok') { 1 } else { 0 })
    $why = @()
    if ($script:stAdmin -eq 'bad') { $why += "프로그램 설치: $($script:adminWhy)" }
    if ($script:stUser -eq 'bad') { $why += "설치 도구: $(Get-JobReason $script:jobUser)" }
    if ($script:stRom -eq 'bad') { $why += "글로벌롬: $(Get-JobReason $script:jobRom)" }
    if ($why.Count) {
        Set-Note red ("멈춘 것이 있어요. 끝난 부분은 다시 하지 않아요.`n" + ($why -join "`n"))
        $ui.BtnMain.Content = '다시 시도'; Show-El $ui.BtnMain $true
        $ui.BtnAlt.Content = '브라우저로 롬 받기'; Show-El $ui.BtnAlt ($script:stRom -eq 'bad')
        return
    }
    if ($script:stAdmin -eq 'ok') { Set-Note info '컴퓨터가 잠들지 않게 지키고 있어요. 준비가 끝나면 소리로 알려 줄게요.' }
    if ($script:stAdmin -eq 'ok' -and $script:stUser -eq 'ok' -and $script:stRom -eq 'ok') {
        if ($script:need.Admin -or $script:need.User -or $script:need.Rom) { [System.Media.SystemSounds]::Asterisk.Play() }
        if (Test-NeedReboot) { Enter-Reboot } else { Enter-Tablet }
    }
}
function Enter-Reboot {
    Set-Page 'reboot' 2 'PC를 한 번 재시작해 주세요' 'USB 드라이버를 새로 설치해서 재시작이 한 번 필요해요. 재시작한 뒤 로그인하면 이 창이 자동으로 다시 열려요.' '지금 재시작' '나중에 (창 닫기)'
    Set-Note warn '하던 작업을 먼저 저장하세요.'
}
# 이 키트의 adb가 아닌 다른 adb (Android Studio, 다른 기기용 도구 등)
function Get-OtherAdb { if ($Demo) { return @() }; return @(Get-Process -Name adb -ErrorAction SilentlyContinue | Where-Object { $_.Path -ne $Adb }) }
function Enter-Tablet([bool]$force = $false) {
    if (Test-Busy) { return }
    Set-Awake 'pc'
    if (!$force -and (Get-OtherAdb).Count -gt 0) {
        Set-Page 'adbbusy' 2 '다른 프로그램이 adb를 쓰고 있어요' '계속하면 그 adb를 끄기 때문에, 다른 안드로이드 기기 작업이 끊겨요.' '다시 확인' '끄고 계속'
        Set-Note warn '다른 기기 작업을 먼저 끝내고 그 프로그램을 닫은 뒤 [다시 확인]을 누르세요. 작업 중인 것이 없다면 [끄고 계속]을 눌러도 돼요.'
        return
    }
    Set-Page 'tablet' 2 '태블릿을 연결해 주세요' '아래 순서대로 하면 자동으로 다음으로 넘어가요.' '' ''
    Set-Rows @(
        @('num', 'PC: 설정 → Windows 업데이트에서 7일 일시 중지'),
        @('num', '태블릿: 빌드 번호 사진 찍기 · 시스템 업데이트의 자동 다운로드와 자동 설치 끄기 (설명서 4단계)'),
        @('num', '태블릿: 빌드 번호를 7번 눌러 개발자 옵션 켜기 → USB 디버깅 켜기 · 자동 시스템 업데이트가 보이면 끄기 (5단계)'),
        @('num', '위 두 가지를 끝낸 뒤에만 Wi-Fi 켜기 → Play 무결성과 DRM Info 화면 사진 → Wi-Fi 끄기, 구글 계정 지우기 (6단계)'),
        @('num', '배터리 70% 이상 · 태블릿 화면 켜기 · 데이터 케이블로 PC에 직접 연결'),
        @('num', '태블릿에 뜨는 창에서 [항상 허용]을 체크하고 [허용]'))
    Set-Note info '태블릿을 기다리고 있어요…'
    $script:pollAt = [datetime]::MinValue
}
function Update-Tablet {
    if ($script:poll) {
        if (!$script:poll.Async.IsCompleted) { return }
        $txt = ''; try { $txt = (@($script:poll.PS.EndInvoke($script:poll.Async)) -join "`n") } catch { }
        $script:poll.PS.Dispose(); $script:poll = $null
        $l = @($txt -split "`n" | Where-Object { $_ -match "`t" })
        if ($l.Count -gt 1) { Set-Note warn "안드로이드 기기가 $($l.Count)대 연결돼 있어요. 태블릿 한 대만 남기고 빼 주세요." }
        elseif ($l.Count -eq 1 -and $l[0] -match "`tdevice\s*$") { Enter-Preflight; return }
        elseif ($l.Count -eq 1 -and $l[0] -match 'unauthorized|authorizing') { Set-Note warn "태블릿이 보여요. 태블릿 화면을 켜고 [항상 허용]을 체크한 뒤 [허용]을 누르세요.`n창이 안 뜨면: 개발자 옵션의 'USB 디버깅 권한 승인 취소' → USB 디버깅 껐다 켜기 → 케이블 다시 꽂기" }
        elseif ($l.Count -eq 1) { Set-Note warn '태블릿이 보이지만 응답하지 않아요. 케이블을 뽑았다가 다시 꽂아 주세요.' }
        else { Set-Note info '태블릿을 기다리고 있어요… 케이블을 꽂아도 그대로면 충전 전용 케이블이 아닌지, USB 디버깅을 켰는지 확인하세요.' }
        return
    }
    if (((Get-Date) - $script:pollAt).TotalSeconds -lt 2) { return }
    $script:pollAt = Get-Date
    if (Test-Busy) { return }   # 그사이 다른 방법으로 설치를 시작했으면 adb를 쓰지 않음
    $ps = [powershell]::Create()
    if ($Demo) { [void]$ps.AddScript('param($n) Start-Sleep -Milliseconds 300; if ($n -lt 1) { "" } elseif ($n -lt 2) { "demo`tunauthorized" } else { "demo`tdevice" }').AddArgument($script:demoAt); $script:demoAt++ }
    else { [void]$ps.AddScript('param($adb) $ErrorActionPreference = "SilentlyContinue"; & $adb devices 2>$null').AddArgument($Adb) }
    $script:poll = [pscustomobject]@{ PS = $ps; Async = $ps.BeginInvoke() }
}
function Enter-Preflight([bool]$again = $false) {
    if (Test-Busy) { return }
    $script:backToAsk = $again
    Set-Page 'preflight' 3 '태블릿을 점검하고 있어요' '읽기만 해요. 태블릿에는 아무것도 쓰지 않아요.'
    Set-Bar 50 '1분쯤 걸려요. 태블릿에 허용 창이 뜨면 [허용]을 누르세요.'
    $script:job = Start-KitJob 'preflight' 'preflight.ps1'
}
function Update-Preflight {
    if (!$script:job -or !(Test-JobDone $script:job)) { return }
    $code = Get-JobCode $script:job
    $out = if ($Demo) { "[통과] 모델 - TB522FU / TB522FU`n[통과] 활성 슬롯 - _a`n[통과] 현재 롬 버전 - 15.026.260825C (허용 범위 261125 C 이하)`n[통과] 부트로더 - 잠김`n[통과] 태블릿 배터리 - 88%`n[참고] 보안 패치 날짜 - system 2026-08-05 / vendor 2025-06-05" } else { Read-Shared $script:job.Out }
    $script:job = $null
    $script:checks = @([regex]::Matches($out, '(?m)^\[(통과|주의|중단|참고)\] (.+?) - (.*?)\s*$') | ForEach-Object { [pscustomobject]@{ L = $_.Groups[1].Value; N = $_.Groups[2].Value; D = $_.Groups[3].Value } })
    $bad = @($script:checks | Where-Object { $_.L -eq '중단' })
    if ($code -eq 0 -and $bad.Count -eq 0 -and $script:checks.Count -gt 0) { $script:preAt = Get-Date; if ($script:backToAsk) { Start-Lapi } else { Enter-Ask }; return }
    if ($bad.Count -eq 1 -and $bad[0].D -match '이미 글로벌롬') {
        Set-Page 'already' 7 '이미 글로벌롬이에요' '이 태블릿에는 글로벌롬이 설치되어 있어요. 더 할 일이 없어요.' '닫기' '완료 후 확인 방법'
        Set-Note ok $bad[0].D; return
    }
    Set-Page 'prefail' 3 '아직 진행하면 안 돼요' '아래 빨간 항목을 해결한 뒤 다시 점검하세요. 태블릿은 그대로예요.' '다시 점검'
    if ($bad.Count -eq 0) { Set-Note red ("점검을 끝내지 못했어요.`n" + (($out -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -Last 4) -join "`n")) }
    else { Set-Rows @($bad | ForEach-Object { , @('bad', "$($_.N): $($_.D)") }) }
}
function Enter-Ask {
    [System.Media.SystemSounds]::Asterisk.Play()
    Set-Page 'ask' 4 '점검을 통과했어요' '세 가지만 답하면 설치 화면이 열려요. 사람이 직접 답해야 해요.' '설치 화면 열기'
    $w = @($script:checks | Where-Object { $_.L -eq '주의' })
    if ($w.Count) { Set-Note warn (($w | ForEach-Object { "$($_.N): $($_.D)" }) -join "`n") }
    else { $v = @($script:checks | Where-Object { $_.N -eq '현재 롬 버전' }); Set-Note ok ("중단·주의 항목 0개" + $(if ($v.Count) { " · 지금 롬 $($v[0].D)" })) }
    Show-El $ui.Ask $true; Update-Ask
}
function Get-Integrity { if ($ui.IntPass.IsChecked) { 'pass' } elseif ($ui.IntFail.IsChecked) { 'fail' } elseif ($ui.IntSkip.IsChecked) { 'skip' } else { '' } }
function Update-Ask {
    if ($script:page -ne 'ask') { return }
    $i = Get-Integrity
    Show-El $ui.SkipBox ($i -eq 'skip')
    if ($i -eq 'fail') { $ui.BtnMain.Content = '기록하고 멈추기'; $ui.BtnMain.IsEnabled = $true; return }
    $ui.BtnMain.Content = '설치 화면 열기'
    $okI = $i -eq 'pass' -or ($i -eq 'skip' -and [string]::Equals($ui.SkipText.Text, '기준값 없이 진행', [StringComparison]::Ordinal))
    $ui.BtnMain.IsEnabled = [bool]($okI -and ($ui.CtyKR.IsChecked -or $ui.CtyKeep.IsChecked) -and $ui.Ok1.IsChecked -and $ui.Ok2.IsChecked -and $ui.Ok3.IsChecked)
}
function Write-Integrity([string]$text) { if (!$Demo) { Add-Content -LiteralPath (Join-Path $RecDir 'integrity_history.txt') -Value "$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss')) 전환 전 무결성(사람이 답함): $text [원클릭 창]" -Encoding UTF8 } }
function Start-Lapi {
    if (Test-Busy) { return }
    $i = Get-Integrity
    Write-Integrity $(if ($i -eq 'pass') { '통과' } else { '못함 - 기준값 없이 진행' })
    $script:country = if ($ui.CtyKR.IsChecked) { 'KR' } else { 'keep' }
    Open-Lapi $false
}
function Reset-Watch([datetime]$since) {
    $script:st = $null; $script:stage = ''; $script:logLen = -1; $script:logAt = Get-Date; $script:bkJob = $null; $script:bkText = ''; $script:lapiAt = $since; $script:started = $false
}
function Open-Lapi([bool]$resume) {
    if (!$resume -and (Test-Busy)) { return }
    $script:resume = $resume
    $script:base = ''
    $script:hadState = !$Demo -and (Test-Path -LiteralPath $StateFile)
    if ($resume) { if (!$Demo) { $script:base = (Read-State).Group } } else { $script:resumes = 0 }
    Set-Awake 'screen'
    Reset-Watch (Get-Date)
    if ($resume) {
        Set-Page 'flash' 5 'lapiSwitch에서 이어서 하세요' '열린 lapiSwitch 창에서 앱이 안내하는 [이어하기] 또는 [원본 복구]를 고르세요. 이 창은 닫지 마세요.'
        Set-Note warn '케이블은 그대로 두세요. 앱의 안내를 읽고, 안내에 없는 것은 누르지 마세요.'
    } else {
        Set-Page 'flash' 5 '이제 세 번만 누르면 돼요' 'lapiSwitch 창이 열렸어요. 롬과 국가는 이미 채워져 있어요. 이 창은 닫지 마세요.'
        Set-Rows @(
            @('num', "태블릿: USB 디버깅 허용 창이 한 번 더 떠요. [항상 허용] → [허용]"),
            @('num', "lapiSwitch: 최종 확인 화면에서 목표 리전 ROW, 국가 코드 $(if ($script:country -eq 'KR') { 'KR' } else { '변경 안 함' }), 롤백 인덱스 초기화를 확인하고 아래 동의를 체크"),
            @('num', 'lapiSwitch: [플래싱 시작]. 누르는 즉시 시작돼요'),
            @('warn', '이러면 시작하지 마세요: 목표 리전이 ROW가 아님 · 모델이 TB522FU가 아님 · 드라이버 경고 · 순정롬을 확인할 수 없다는 질문 · 케이블을 건드리면 연결이 끊김'))
        Set-Note warn '시작한 뒤에는 케이블, 태블릿, PC를 건드리지 마세요. 다른 USB 장치도 꽂거나 빼지 마세요. 시작을 누른 뒤 롬을 다시 확인하느라 1~2분 조용할 수 있어요.'
    }
    # 앞 작업이 남긴 기록(중단 문구 포함)은 건너뛰고 새로 생긴 줄만 봄
    $script:oldLog = ''; $script:oldLen = 0
    if ($Demo) { return }
    $old = Get-ChildItem -LiteralPath (Join-Path (Get-LapiRoot) 'logs') -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($old) { $script:oldLog = $old.FullName; $script:oldLen = (Read-Shared $old.FullName).Length }
    if (!(Test-LapiOpen)) { $script:lapi = Get-LapiProc }   # 이미 열려 있으면 두 번째를 열지 않음
    if (Test-LapiOpen) { try { (New-Object -ComObject WScript.Shell).AppActivate($script:lapi.Id) | Out-Null } catch { }; return }
    $a = @{ FilePath = $LapiExe; WorkingDirectory = (Split-Path -Parent $LapiExe); PassThru = $true }
    if (!$resume) { $a.ArgumentList = @("`"--firmware=$($script:romPath)`"", "--country=$($script:country)") }
    $script:lapi = Start-Process @a
}
# 이미 열려 있는 lapiSwitch에 다시 붙어서 지켜보기만 함 (이 창을 닫았다가 다시 연 경우)
function Enter-Attach($proc) {
    Set-Awake 'screen'
    $script:lapi = $proc; $script:resume = $false; $script:base = (Read-State).Group; $script:oldLog = ''; $script:oldLen = 0
    $at = Get-Date; try { $at = $proc.StartTime } catch { }
    Reset-Watch $at
    $script:hadState = Test-Path -LiteralPath $StateFile
    if (@('mid', 'late', 'unknown') -contains $script:base) {
        # 멈춰 있는 작업일 수도, 지금 돌고 있는 작업일 수도 있음. 어느 쪽이든 새로 시작하라고 하지 않음
        $script:resume = $true
        Set-Page 'flash' 5 'lapiSwitch가 이미 열려 있어요' '끝나지 않은 작업이 있어요. 새로 시작하지 말고 그 창에서 계속하세요.'
        Set-Note red $(if ($script:base -eq 'late') { '케이블을 뽑거나 lapiSwitch 창을 닫지 마세요. 진행 중이면 기다리고, 멈춰 있으면 앱의 [이어하기]만 쓰세요. [원본 복구]는 이제 되지 않아요.' } else { '케이블을 뽑거나 lapiSwitch 창을 닫지 마세요. 진행 중이면 기다리고, 멈춰 있으면 앱이 안내하는 [이어하기] 또는 [원본 복구]를 읽고 고르세요.' })
    } else {
        Set-Page 'flash' 5 'lapiSwitch가 이미 열려 있어요' '새로 열지 않고 그 창의 진행 상황을 보여 줄게요. 하던 작업을 그 창에서 계속하세요.'
        Set-Note warn '작업 중이면 케이블, 태블릿, PC를 건드리지 마세요. 작업을 시작하지 않았다면 lapiSwitch 창을 닫고 처음부터 해도 돼요.'
    }
}
# 멈춤 화면이 떠 있는 동안 lapiSwitch에서 바로 이어하기·다시 시작을 누르면 (새 기록이나 새 상태가 생기면) 다시 지켜보기로 돌아감
function Get-Sig {
    $s = Read-State
    $f = Get-ChildItem -LiteralPath (Join-Path (Get-LapiRoot) 'logs') -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $n = ''; $len = 0; if ($f) { $n = $f.FullName; $len = (Read-Shared $n).Length }
    return [pscustomobject]@{ Key = "$($s.Time.Ticks)|$n|$len"; Group = $s.Group; Log = $n; Len = $len; Had = (Test-Path -LiteralPath $StateFile); At = (Get-Date) }
}
function Watch-Return {
    if ($Demo -or @('trouble', 'restored', 'resume') -notcontains $script:page) { return $false }
    $g = Get-Sig
    # 화면이 뜬 직후에는 멈춘 작업의 마지막 기록이 더 붙을 수 있어 잠깐 기준을 새로 잡음
    if (!$script:sig -or ((Get-Date) - $script:pageAt).TotalSeconds -lt 3) { $script:sig = $g; return $false }
    if ($g.Key -ceq $script:sig.Key) { return $false }
    $o = $script:sig
    if (!(Test-LapiOpen)) { $script:lapi = Get-LapiProc }
    $script:resume = $true; $script:base = $o.Group; $script:hadState = $o.Had
    Set-Awake 'screen'
    Reset-Watch $o.At
    $script:oldLog = $o.Log; $script:oldLen = $o.Len
    Set-Page 'flash' 5 '다시 지켜보고 있어요' 'lapiSwitch에서 작업이 이어지고 있어요. 케이블, 태블릿, PC를 건드리지 마세요.'
    return $true
}
# lapiSwitch가 남기는 '작업 중단'·'작업 완료' 문구 (언어별 파일에서 읽음)
$script:stopWords = @('작업 중단: ', 'Run stopped: ', '作業中断：', 'Операция остановлена: ', '任务中断：'); $script:doneWords = @('작업 완료', 'Run finished', '作業完了', 'Операция завершена', '任务完成'); $script:countryOk = @('바이트 재읽기 검증 완료.')
foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $LapiDir 'crates\lapiswitch-core\lang') -Filter '*.json' -File -ErrorAction SilentlyContinue)) {
    try { $lj = [IO.File]::ReadAllText($f.FullName) | ConvertFrom-Json; $script:stopWords += ($lj.run_stopped -replace '\{error\}.*$', ''); $script:doneWords += $lj.run_done; $script:countryOk += ($lj.core_country_verified -replace '^.*\}', '') } catch { }
}
$script:stopWords = @($script:stopWords | Where-Object { "$_".Trim() } | Select-Object -Unique)
$script:countryOk = @($script:countryOk | Where-Object { "$_".Trim().Length -ge 6 } | Select-Object -Unique)
$script:doneWords = @($script:doneWords | Where-Object { "$_".Trim() } | Select-Object -Unique)
function Test-DoneWord([string]$log) { foreach ($w in $script:doneWords) { if ($log.IndexOf($w, [StringComparison]::Ordinal) -ge 0) { return $true } }; return $false }
# 마지막 중단 문구 한 줄. 그 뒤에 '작업 완료'가 있으면 지난 일이므로 빈 값
function Get-StopLine([string]$log) {
    $at = -1; foreach ($w in $script:stopWords) { $at = [math]::Max($at, $log.LastIndexOf($w, [StringComparison]::Ordinal)) }
    if ($at -lt 0) { return '' }
    foreach ($w in $script:doneWords) { if ($log.IndexOf($w, $at, [StringComparison]::Ordinal) -ge 0) { return '' } }
    return ($log.Substring($at) -split "`r?`n")[0]
}
function Get-DemoPhase { $t = ((Get-Date) - $script:lapiAt).TotalSeconds; $k = @('', 'PREFLIGHT', 'BACKED_UP', 'RECOVERY_WAITING', 'FIRMWARE_WRITING', 'FIRMWARE_WRITING', 'DONE'); return $k[[math]::Min([int][math]::Floor($t / 2), $k.Count - 1)] }
function Update-Flash {
    # 여기서는 PC의 파일만 읽음 (USB·adb 사용 안 함)
    $log = ''; $root = if ($Demo) { '' } else { Get-LapiRoot }
    if ($Demo) { $ph = Get-DemoPhase; if ($ph) { $script:st = [pscustomobject]@{ Group = $PhaseInfo[$ph][0]; Phase = $ph; Convert = $true; Warn = @(); Time = (Get-Date) } } }
    else {
        $s = Read-State
        if ($s.Phase -and $s.Time -ge $script:lapiAt) { $script:st = $s }   # 쓰는 도중이라 못 읽으면 앞 상태를 유지
        $lf = Get-ChildItem -LiteralPath (Join-Path $root 'logs') -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $script:lapiAt } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($lf) {
            $log = Read-Shared $lf.FullName
            if ($lf.FullName -eq $script:oldLog -and $log.Length -ge $script:oldLen) { $log = $log.Substring($script:oldLen) }
            if ($log.Length -ne $script:logLen) { $script:logLen = $log.Length; $script:logAt = Get-Date }
        }
    }
    $phase = if ($script:st) { $script:st.Phase } else { '' }
    $group = if ($script:st) { $script:st.Group } else { $script:base }
    $stop = Get-StopLine $log
    $closed = !$Demo -and $script:lapi -and $script:lapi.HasExited
    if (($phase -or $log) -and !$script:started) {
        $script:started = $true
        if ($script:resume -and $script:base -eq 'late') { $script:resumes++ }   # 실제로 이어서 돌기 시작했을 때만 셈
        $ui.Head.Text = '설치 중이에요'; $ui.Desc.Text = '끝날 때까지 케이블, 태블릿, PC를 건드리지 마세요. 중간에 확인 창이 떠도 자동으로 넘어가요.'; Set-Rows @()
    }
    if ($phase -cne $script:stage) { $script:stage = $phase; $script:logAt = Get-Date }
    $quiet = ((Get-Date) - $script:logAt).TotalSeconds

    # lapiSwitch의 [원본 복구]가 성공하면 state.json을 history로 옮김
    if (!$Demo -and $script:hadState -and !$script:st -and !$stop -and !(Test-Path -LiteralPath $StateFile) -and (Test-DoneWord $log)) { Enter-Restored ''; return }
    # 끝난 경우: 이번 작업이 저장한 정밀 상태로만 판정
    if ($phase -eq 'RESTORED') { if (!$stop -and $quiet -lt 3) { return }; Enter-Restored $stop; return }   # 이유가 기록될 때까지 잠깐 기다림
    if ($phase -eq 'DONE' -and !$stop) { if ($script:st.Convert) { Enter-Done } else { Enter-Other }; return }
    if ($stop) { Enter-Trouble $stop $group (Test-CountryStep $stop $log); return }
    if ($closed) {
        if (@('mid', 'late', 'unknown') -contains $group) { Enter-Trouble 'lapiSwitch가 작업을 끝내지 않고 닫혔어요.' $group (Test-CountryStep '' $log) }
        elseif ($script:started) { Enter-Trouble 'lapiSwitch가 작업을 끝내지 않고 닫혔어요.' 'pre' }
        else { Set-Page 'closed' 5 'lapiSwitch가 닫혔어요' '설치를 시작한 기록이 없어요.' '다시 점검하고 열기' '닫기' }
        return
    }
    if (!$script:started) { return }

    $info = if ($phase) { $PhaseInfo[$phase] } else { @('', 3, '롬을 다시 확인하고 있어요', 240) }
    $pct = $info[1]
    if ($phase -eq 'FIRMWARE_WRITING' -and $log) {
        $gb = 0.0; foreach ($m in [regex]::Matches($log, '100% \([\d.]+ [MG]B / ([\d.]+) ([MG])B\)')) { $v = [double]::Parse($m.Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture); $gb += $(if ($m.Groups[2].Value -eq 'G') { $v } else { $v / 1000 }) }
        $pct = 38 + 57 * [math]::Min(1, $gb / [math]::Max(1, $script:romGB))
    }
    Set-Bar $pct $info[2]
    if ($script:bkText) { Set-Rows @(, @($script:bkState, $script:bkText)) }
    # 원본 백업이 생기면 국가 칸 검사 (PC 파일만 읽음)
    if (!$Demo -and !$script:bkJob -and !$script:resume) {
        $mf = Get-ChildItem -LiteralPath (Join-Path $root 'backup\firmware_flashing') -Directory -ErrorAction SilentlyContinue | Where-Object { $_.CreationTime -ge $script:lapiAt } | Select-Object -First 1
        if ($mf -and (Test-Path -LiteralPath (Join-Path $mf.FullName 'manifest.json'))) { $script:bkJob = Start-KitJob 'check_backup' 'check_backup.ps1' $(if ($root -ne $LapiData) { "-Path `"$root`"" } else { '' }) }
    } elseif ($script:bkJob -and !$script:bkText -and (Test-JobDone $script:bkJob)) {
        if ((Get-JobCode $script:bkJob) -eq 0) { $script:bkState = 'ok'; $script:bkText = '원본 백업 검사 통과 · 국가 칸 형식 정상' } else { $script:bkState = 'warn'; $script:bkText = '원본 백업 검사에서 확인할 점이 있어요. 설치는 그대로 두고, 끝난 뒤 6_CHECK_BACKUP.bat로 확인하세요' }
    }
    if ($quiet -ge $info[3]) {
        Set-Note red ("{0}초째 새 기록이 없어요. 케이블은 그대로 두세요.`n· lapiSwitch 창을 보세요. 진행 막대가 움직이면 정상이니 기다리세요.`n· 질문이 떠 있으면 읽고 답하세요. [작업 중지]는 누르지 마세요.`n· 막대도 멈춰 있으면 [상태 진단]으로 태블릿 모드를 볼 수 있어요(읽기만 해요)." -f [int]$quiet)
        $ui.BtnAlt.Content = '상태 진단'; Show-El $ui.BtnAlt $true
    } else { Set-Note warn '케이블, 태블릿, PC를 건드리지 마세요. 태블릿 화면이 꺼져 있어도 전원 버튼을 누르지 마세요.'; Show-El $ui.BtnAlt $false }
}
# 롬을 다 쓴 뒤 국가 칸 단계에서 멈췄는지 (중단 문구, 또는 마지막 super 쓰기 뒤에 oemowninfo를 다루기 시작했는지)
function Test-CountryStep([string]$stop, [string]$log) {
    if ($stop -match 'oemowninfo|국가 코드|country') { return $true }
    $k = $log.LastIndexOf(' super', [StringComparison]::Ordinal)
    if ($k -ge 0) { foreach ($w in $script:countryOk) { if ($log.IndexOf($w, $k, [StringComparison]::Ordinal) -ge 0) { return $false } } }   # 국가 검증까지 끝난 뒤의 오류
    return ($k -ge 0 -and $log.IndexOf('oemowninfo', $k, [StringComparison]::Ordinal) -ge 0)
}
# $group: pre / mid / late / boot / unknown
function Enter-Trouble([string]$why, [string]$group, [bool]$country = $false) {
    [System.Media.SystemSounds]::Hand.Play()
    if ($group -eq 'done') { $group = 'boot' }   # 완료를 기록한 뒤에 난 오류
    $script:troubleGroup = $group
    $keep = @('num', '케이블을 뽑거나 전원 버튼을 길게 누르지 마세요. 다른 프로그램(QFIL, fastboot, edl)도 쓰지 마세요.')
    $help = @('num', '잘 모르겠으면 그대로 두고 도움을 요청하세요. 설명서의 비상 카드와 [기록 폴더]가 도움이 돼요(시리얼은 가리고 보내세요).')
    $diag = @('num', '[상태 진단]으로 태블릿이 어떤 모드인지 확인하세요. 읽기만 해요.')
    if ($group -eq 'pre' -or !$group) {
        Set-Page 'trouble' 5 '시작하자마자 멈췄어요' 'lapiSwitch 기록으로는 태블릿을 바꾸기 전이에요.' '다시 점검하기' '상태 진단'
        $script:troubleGroup = 'pre'
        Set-Rows @(@('num', 'lapiSwitch 창에 나온 이유를 읽고 사진으로 남기세요.'), @('num', '태블릿이 평소처럼 켜져 있으면: lapiSwitch 창을 닫고 [다시 점검하기]를 누르세요.'), @('num', '태블릿 화면이 검으면 설치 모드(EDL)에 남아 있을 수 있어요. [상태 진단]으로 확인하고, EDL이면 케이블을 그대로 둔 채 도움을 요청하세요.'), $help)
    } elseif ($group -eq 'boot') {
        Set-Page 'trouble' 6 '아직 안 켜지나요?' '롬 설치는 끝까지 기록됐어요. 첫 부팅은 10분까지 걸릴 수 있어요.' '첫 화면이 나왔어요' '상태 진단'
        Set-Rows @(@('num', '로고가 보이면 10분까지 기다리세요. 그동안 케이블과 전원 버튼을 건드리지 마세요.'), $diag, @('num', '10분이 지나도 안 켜지거나 로고가 반복되면 화면을 찍고 도움을 요청하세요. 원본 복구는 이제 되지 않아요. 중국롬이나 다른 도구를 쓰지 마세요.'))
    } elseif ($group -eq 'late' -and $country) {
        Set-Page 'trouble' 5 '국가 코드 단계에서 멈췄어요' '글로벌롬은 다 썼지만 마지막 부팅 설정이 남았어요.' 'lapiSwitch 보기' '상태 진단'
        Set-Rows @($keep, @('num', '[이어하기]를 반복하지 마세요. 롬을 처음부터 다시 쓰고 같은 곳에서 또 멈출 수 있어요.'), @('num', 'lapiSwitch의 중단 문구를 사진으로 남기고 [기록 폴더]의 파일과 함께 도움을 요청하세요(시리얼은 가리고).'))
    } elseif ($group -eq 'late') {
        Set-Page 'trouble' 5 '멈췄어요. 케이블은 그대로 두세요' '글로벌롬을 쓰는 중에 멈췄어요. 태블릿이 켜지지 않아도 놀라지 마세요.' 'lapiSwitch 보기' '상태 진단'
        $again = if ($script:resumes -ge 1) { '이어하기를 했는데 또 멈췄어요. 더 반복하지 말고 중단 문구를 찍어 도움을 요청하세요.' } else { '태블릿이 EDL(9008)로 보이면 lapiSwitch의 [이어하기]를 한 번 쓰세요. 같은 단계에서 끊겼다가 이렇게 성공한 사례가 1건 있어요.' }
        Set-Rows @($keep, $diag, @('num', $again), @('num', '[원본 복구]는 이제 되지 않아요. 중국롬으로 되돌릴 수 없어요.'), $help)
    } else {
        Set-Page 'trouble' 5 '멈췄어요. 케이블은 그대로 두세요' '태블릿을 바꾸는 중에 멈췄어요. 서두르지 않아도 돼요. 화면을 사진으로 찍으세요.' 'lapiSwitch 보기' '상태 진단'
        Set-Rows @($keep, $diag, @('num', '무작정 다시 시도하지 말고, lapiSwitch가 안내하는 [이어하기] 또는 [원본 복구]를 읽으세요.'), $help)
    }
    Set-Note red $why
    Start-Backup
}
function Enter-Restored([string]$why) {
    [System.Media.SystemSounds]::Hand.Play()
    Set-Page 'restored' 5 '설치하지 못했고, 원본으로 되돌렸어요' '글로벌롬은 설치되지 않았어요. lapiSwitch가 바꾸던 부분을 원래대로 되돌렸다고 기록했어요.' '다시 점검하기' '상태 진단'
    Set-Note warn $(if ($why) { $why } else { 'lapiSwitch에서 원본 복구를 마쳤어요.' })
    Set-Rows @(@('num', '태블릿이 원래 중국롬으로 정상 부팅되는지 먼저 확인하세요.'), @('num', '화면이 검으면 설치 모드(EDL)에 남아 있을 수 있어요. [상태 진단]으로 확인하고, EDL이면 케이블을 그대로 둔 채 도움을 요청하세요.'), @('num', '멈춘 이유를 사진으로 남기세요. 같은 이유로 다시 멈출 수 있으니 바로 반복하지 마세요.'), @('num', '다시 하려면 lapiSwitch 창을 닫고 [다시 점검하기]를 누르세요.'))
    Start-Backup
}
function Enter-Other {
    Set-Page 'restored' 5 '다른 작업이 끝났어요' 'lapiSwitch가 글로벌롬 설치가 아닌 다른 작업을 마쳤어요. 글로벌롬은 설치되지 않았어요.' '다시 점검하기' '상태 진단'
    Set-Rows @(, @('num', '글로벌롬을 설치하려면 lapiSwitch 창을 닫고 [다시 점검하기]를 누르세요.'))
}
function Enter-Done {
    [System.Media.SystemSounds]::Exclamation.Play()
    $script:finalCopy = $false
    $w = @($script:st.Warn)
    Set-Page 'done' 6 '설치가 끝났어요!' '태블릿이 처음 켜지는 중이에요. 보통 1분, 길면 10분까지 걸려요. 첫 설정 화면이 나올 때까지 케이블은 그대로 두세요.' '첫 화면이 나왔어요' '안 나와요'
    if ($w.Count) { Set-Note warn ("lapiSwitch가 남긴 경고가 있어요. 사진으로 남겨 두세요.`n" + ($w -join "`n")) }
    else { Set-Note ok ("lapiSwitch가 중단과 경고 없이 완료했다고 기록했어요 · 걸린 시간 {0}분" -f [math]::Max(1, [int][math]::Round(((Get-Date) - $script:lapiAt).TotalMinutes))) }
}
# 백업 복사 (별도 실행 공간에서. 원본은 그대로 둠)
function Start-Backup {
    if ($Demo -or !(Test-Path -LiteralPath $LapiData) -or ($script:copy -and !$script:copy.Text)) { return }
    $dest = Join-Path $RecDir "lapiSwitch_data_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    $ps = [powershell]::Create()
    [void]$ps.AddScript('param($s,$d) Copy-Item -LiteralPath $s -Destination $d -Recurse -Force -ErrorAction Stop; $bad = 0; $b = Join-Path $s "backup"; if (Test-Path -LiteralPath $b) { foreach ($f in (Get-ChildItem -LiteralPath $b -Recurse -File -Force)) { $t = $d + $f.FullName.Substring($s.Length); if (!(Test-Path -LiteralPath $t) -or (Get-FileHash -LiteralPath $t).Hash -ne (Get-FileHash -LiteralPath $f.FullName).Hash) { $bad++ } } }; $bad').AddArgument($LapiData).AddArgument($dest)
    $script:copy = [pscustomobject]@{ PS = $ps; Async = $ps.BeginInvoke(); Dest = $dest; Text = ''; Other = $(if ((Get-LapiRoot) -ne $LapiData) { Get-LapiRoot } else { '' }) }
}
function Update-Copy {
    if (!$script:copy -or $script:copy.Text -or !$script:copy.Async.IsCompleted) { return }
    try { $bad = @($script:copy.PS.EndInvoke($script:copy.Async))[-1]; if ($script:copy.PS.HadErrors -or $bad -ne 0) { throw "다른 파일 $($bad)개" }; $script:copy.Text = "백업을 복사하고 원본과 같은지 확인했어요: $($script:copy.Dest)"; if ($script:copy.Other) { $script:copy.Text = "작업 기록은 복사했지만, 원본 백업은 lapiSwitch에서 바꾼 폴더에 있어 복사하지 못했어요. 직접 복사해 두세요: $($script:copy.Other)" } }
    catch { $script:copy.Text = "백업 복사를 확인하지 못했어요. 이 폴더를 직접 복사해 두세요: $(Get-LapiRoot)" }
    $script:copy.PS.Dispose()
}
function Enter-Finish {
    Set-Page 'finish' 6 '축하해요! 이제 확인만 남았어요' '아래를 확인하고 사진을 남겨 두세요. 케이블은 빼도 돼요.' '다 했어요 (닫기)' '자세한 확인 방법'
    if ($Demo) { $script:copy = [pscustomobject]@{ Text = '백업을 복사하고 원본과 같은지 확인했어요 (미리보기)' } }
    else {
        if ($script:lapi -and !$script:lapi.HasExited) { [void]$script:lapi.CloseMainWindow() }
    }
    if (!$Demo) { try { Add-Content -LiteralPath (Join-Path $RecDir 'run_history.txt') -Value "lapiSwitch 실행(원클릭) $($script:lapiAt.ToString('s')) ~ $((Get-Date).ToString('s'))" -Encoding UTF8 } catch { } }
    Set-Rows @(
        @('num', '설정 → 태블릿 정보: Yoga Tab Plus Gen 2 / TB522FU, 빌드 번호에 ROW'),
        @('num', 'Play 스토어에서 Play Integrity API Checker: Basic ✓ · Device ✓ (Strong ✗는 정상). ✗로 바뀌었으면 하루 뒤 한 번 더 확인'),
        @('num', 'Play 스토어에서 DRM Info: Widevine L1, System ID가 바꾸기 전 사진과 같은지'),
        @('num', 'Wi-Fi, 소리, 카메라, 펜과 키보드'),
        @('num', '설정 검색창에 ####6020# 이나 ####6030# 은 입력하지 마세요. 초기화될 수 있어요'))
    Set-Note info '백업을 복사하고 있어요…'
}
function Enter-Resume([string]$group) {
    $script:troubleGroup = $group
    $d = @{ mid = '지난번 작업이 태블릿을 바꾸는 중에 멈춰 있어요.'; late = '지난번 작업이 글로벌롬을 쓰는 중에 멈춰 있어요.'; unknown = '지난번 작업의 기록을 읽지 못했어요. 어디까지 했는지 알 수 없어요.' }[$group]
    Set-Page 'resume' 5 '끝나지 않은 작업이 있어요' "$d 새로 시작하지 말고 lapiSwitch에서 이어서 해야 해요." 'lapiSwitch 열기' '상태 진단'
    Set-Note red '케이블을 연결한 채로 두고, 다른 프로그램(QFIL, fastboot, edl)은 쓰지 마세요.'
    $how = if ($group -eq 'late') { 'lapiSwitch의 [이어하기]만 돼요. [원본 복구]는 이제 되지 않아요. 이어하기를 했는데도 같은 곳에서 멈췄거나 국가 코드 단계에서 멈췄다면 반복하지 말고 도움을 요청하세요.' } else { 'lapiSwitch가 안내하는 [이어하기] 또는 [원본 복구]를 읽고 고르세요.' }
    Set-Rows @(@('num', $how), @('num', '잘 모르겠으면 그대로 두고 설명서의 비상 카드를 보세요.'))
}
function Start-Diagnose { if ($script:job) { return }; $script:job = Start-KitJob 'diagnose' 'diagnose.ps1'; $ui.BtnAlt.IsEnabled = $false; $script:diag = $true }
function Update-Diagnose {
    if (!$script:diag -or !$script:job -or !(Test-JobDone $script:job)) { return }
    $o = if ($Demo) { '▶ 미리보기' } else { Read-Shared $script:job.Out }
    $script:job = $null; $script:diag = $false; $ui.BtnAlt.IsEnabled = $true
    $t = @($o -split "`r?`n" | Where-Object { $_.Trim() -and $_ -notmatch '^===|^먼저:' }) -join "`n"
    [void][System.Windows.MessageBox]::Show($win, $t, '상태 진단 (읽기만 했어요)')
}

# ---------- 버튼 ----------
$ui.BtnManual.Add_Click({ Open-Manual $(if (@('trouble', 'resume') -contains $script:page) { '#sos' } elseif (@('ask', 'flash', 'welcome') -contains $script:page) { '#stop' } elseif ($script:page -eq 'tablet') { '#s4' } elseif (@('finish', 'already', 'done') -contains $script:page) { '#s9' } else { '' }) })
$ui.BtnLogs.Add_Click({ if (!$Demo) { $d = if ($script:lapiAt -and (Test-Path -LiteralPath (Join-Path $LapiData 'logs'))) { Join-Path $LapiData 'logs' } else { $LogDir }; Start-Process explorer.exe "`"$d`"" } })
function Invoke-Main {
    switch ($script:page) {
        'welcome'   { if (!(Test-Busy)) { Start-Prep } }
        'prep'      { Restart-Prep }
        'reboot'    {
            $cmd = "`"$(Join-Path $Kit 'START.bat')`""
            if (!$Demo) { New-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce' -Name 'Y900Kit' -Value $cmd -PropertyType String -Force | Out-Null; $script:allowClose = $true; & (Join-Path $env:SystemRoot 'System32\shutdown.exe') /r /t 0; $win.Close() }   # 시간을 0으로 해야 다른 프로그램을 강제로 닫지 않음
        }
        'prefail'   { Enter-Tablet }
        'adbbusy'   { Enter-Tablet }
        'already'   { $win.Close() }
        'ask'       {
            if ((Get-Integrity) -eq 'fail') {
                Write-Integrity '실패'
                Set-Page 'stopped' 4 '설치하지 않았어요' '무결성이 깨진 기기는 바꾸지 않는 것이 안전해요. 태블릿은 그대로예요.' '닫기' '결과별 할 일 보기'
                Set-Rows @(@('num', 'Basic이 ✗: 결과 화면과 빌드 번호 사진을 보관하고 판매자에게 교환·환불을 문의하세요.'), @('num', 'Basic ✓ · Device ✗: 같은 기종의 정상 내수롬이 Device ✓인지 커뮤니티에서 먼저 확인하고 판매자에게 문의하세요.'))
            } elseif (((Get-Date) - $script:preAt).TotalMinutes -gt 5) { Enter-Preflight $true } else { Start-Lapi }
        }
        'stopped'   { $win.Close() }
        'closed'    { Enter-Tablet }
        'trouble'   {
            switch ($script:troubleGroup) {
                'boot'  { Enter-Finish }
                'pre'   { if (Watch-Return) { return }; if (Get-LapiProc) { Set-Note warn 'lapiSwitch에서 아무 작업도 돌고 있지 않은지 보고, 그 창을 닫은 뒤 [다시 점검하기]를 누르세요.' } else { Enter-Tablet } }
                default { Open-Lapi $true }
            }
        }
        'restored'  { if (Watch-Return) { return }; if (Get-LapiProc) { Set-Note warn 'lapiSwitch에서 아무 작업도 돌고 있지 않은지 보고, 그 창을 닫은 뒤 [다시 점검하기]를 누르세요.' } else { Enter-Tablet } }
        'resume'    { Open-Lapi $true }
        'done'      { Enter-Finish }
        'finish'    { $win.Close() }
    }
}
$ui.BtnMain.Add_Click({ try { Invoke-Main } catch { Set-Note red "예상 못 한 오류: $($_.Exception.Message)" } })
$ui.BtnAlt.Add_Click({
    try {
        switch ($script:page) {
            'prep'    { if (!$Demo) { Start-Process $RomPage }; Set-Note info "브라우저에서 [다운로드] → [무시하고 다운로드]로 받으세요. 받은 파일을 다운로드 폴더에 그대로 두고 [다시 시도]를 누르면 돼요." }
            'reboot'  { $win.Close() }
            'adbbusy' { Enter-Tablet $true }
            'already' { Open-Manual '#s9' }
            'stopped' { Open-Manual '#s6' }
            'closed'  { $win.Close() }
            'finish'  { Open-Manual '#s9' }
            'done'    { Enter-Trouble 'lapiSwitch는 설치를 끝냈다고 기록했지만 첫 화면이 아직 안 나온 상태예요.' 'boot' }
            default   { Start-Diagnose }
        }
    } catch { Set-Note red "예상 못 한 오류: $($_.Exception.Message)" }
})
foreach ($n in 'IntPass','IntFail','IntSkip','CtyKR','CtyKeep','Ok1','Ok2','Ok3') { $ui[$n].Add_Checked({ Update-Ask }); $ui[$n].Add_Unchecked({ Update-Ask }) }
$ui.SkipText.Add_TextChanged({ Update-Ask })

# ---------- 반복 ----------
function Step-Page {
    Update-Diagnose
    Update-Copy
    if (Watch-Return) { return }
    # 설치가 끝나면 바로 복사. 멈췄을 때 만든 복사본이 있어도 끝난 뒤의 상태로 새로 복사함
    if (!$Demo -and !$script:finalCopy -and @('done', 'finish') -contains $script:page -and (!$script:copy -or $script:copy.Text)) { Start-Backup; $script:finalCopy = $true }
    switch ($script:page) {
        'prep'      { Update-Prep }
        'tablet'    { Update-Tablet }
        'preflight' { Update-Preflight }
        'flash'     { Update-Flash }
        'finish'    {
            if ($script:copy -and $script:copy.Text -and ($Demo -or $script:finalCopy)) { Set-Note $(if ($script:copy.Text -match '못했') { 'red' } else { 'ok' }) "$($script:copy.Text)`nUSB나 개인 클라우드에도 한 부 더 보관하세요. 이 태블릿만의 원본이라 다시 만들 수 없어요." }
        }
    }
}
function Save-Shot([string]$name) {
    $win.UpdateLayout()
    $c = $win.Content; $w = [int]$c.ActualWidth; $h = [int]$c.ActualHeight
    $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap ($w, $h, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
    $bg = New-Object System.Windows.Media.DrawingVisual; $dc = $bg.RenderOpen(); $dc.DrawRectangle((Brush '#F4F6F9'), $null, (New-Object System.Windows.Rect 0, 0, $w, $h)); $dc.Close()
    $bmp.Render($bg); $bmp.Render($c)
    $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $fs = [IO.File]::Create((Join-Path $Shots "$name.png")); try { $enc.Save($fs) } finally { $fs.Dispose() }
}
# 미리보기를 자동으로 넘기며 화면 저장 (시험용)
$script:shotStep = ''; $script:shotN = 0
function Step-Shots {
    $age = ((Get-Date) - $script:pageAt).TotalSeconds
    $k = "$($script:page)/$($script:stage)"
    if ($age -lt 1.2) { return }
    if ($k -cne $script:shotStep) {
        if (@('prep', 'preflight') -contains $script:page -and $age -lt 1.5) { return }
        $script:shotStep = $k; $script:shotN++; Save-Shot ('{0:00}_{1}' -f $script:shotN, ($k -replace '/$', '' -replace '/', '_'))
        switch ($script:page) {
            'welcome' { Invoke-Main }
            'ask'     { if ($script:shotN -lt 90) { $ui.IntPass.IsChecked = $true; $ui.CtyKR.IsChecked = $true; foreach ($n in 'Ok1','Ok2','Ok3') { $ui[$n].IsChecked = $true }; Update-Ask; Save-Shot ('{0:00}_ask_filled' -f $script:shotN); Invoke-Main } }
            'done'    { Invoke-Main }
            'finish'  { Enter-Trouble '작업 중단: 시험용 문구' 'pre'; $script:stage = 'pre' }
            'trouble' { switch ($script:stage) { 'pre' { Enter-Trouble '작업 중단: 시험용 문구' 'mid'; $script:stage = 'mid' } 'mid' { Enter-Trouble '작업 중단: 시험용 문구' 'late'; $script:stage = 'late' } 'late' { Enter-Trouble '작업 중단: 시험용 문구' 'late' $true; $script:stage = 'country' } 'country' { Enter-Trouble '시험용 문구' 'boot'; $script:stage = 'boot' } default { Enter-Restored '작업 중단: 시험용 문구' } } }
            'restored' { Enter-Resume 'late' }
            'resume'  { Enter-Reboot }
            'reboot'  { $script:allowClose = $true; $win.Close() }
        }
    }
}
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(700)
$timer.Add_Tick({
    if ($script:busy) { return }
    $script:busy = $true
    try { Step-Page; if ($Shots) { Step-Shots } }
    catch { try { [IO.File]::AppendAllText((Join-Path $JobDir 'errors.txt'), "$(Get-Date -Format s) [$($script:page)] $($_.Exception.Message) @ $($_.InvocationInfo.ScriptLineNumber)`r`n") } catch { } }
    finally { $script:busy = $false }
})

$script:allowClose = $false
$win.Add_Closing({
    param($s, $e)
    if ($script:allowClose -or $Demo) { return }
    $msg = ''
    if (@('done', 'finish', 'already') -notcontains $script:page -and !($script:page -eq 'trouble' -and $script:troubleGroup -eq 'boot') -and (Get-LapiProc)) { $msg = "lapiSwitch가 열려 있어요. 설치 중에 이 창을 닫으면 컴퓨터가 잠들 수 있고 진행 상황을 볼 수 없어요. lapiSwitch는 계속 돌아가요.`n그래도 닫을까요?" }
    elseif ($script:page -eq 'prep' -and @($script:stAdmin, $script:stUser, $script:stRom) -contains 'run') { $msg = "아직 준비 중이에요. 닫으면 이 창은 사라지지만 돌고 있던 설치는 뒤에서 끝까지 진행돼요.`n닫을까요?" }
    elseif ($script:copy -and !$script:copy.Text) { $msg = "백업을 복사하는 중이에요. 그래도 닫을까요?" }
    if ($msg -and [System.Windows.MessageBox]::Show($win, $msg, 'Y900 글로벌롬', 'YesNo', 'Warning') -ne 'Yes') { $e.Cancel = $true }
})
$win.Add_Closed({ $timer.Stop(); Set-Awake 'off'; if (!$Demo -and @('tablet', 'prefail') -contains $script:page) { try { Stop-AdbServer } catch { } } })

Enter-Welcome
$timer.Start()
[void]$win.ShowDialog()
try { $mutex.ReleaseMutex() } catch { }
exit 0
