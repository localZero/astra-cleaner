# Astra Cleaner Optimizations - v1.1: processos ao vivo, tempo de boot por programa, RAM em espera, relatório do PC e Modo Gamer Extremo

# ---------- Processos ao vivo (runspace próprio; só trabalha com a tela aberta) ----------
$Script:AstraProcScript = @'
param($Sync)
$cores = [Environment]::ProcessorCount
$info = @{}
$crit = 'System|Idle|Registry|smss|csrss|wininit|winlogon|services|lsass|lsaiso|svchost|fontdrvhost|dwm|Memory Compression|MsMpEng|audiodg|sihost|ctfmon|SecurityHealthService|spoolsv|explorer|conhost|dllhost|RuntimeBroker|StartMenuExperienceHost|ShellExperienceHost|SearchHost|TextInputHost|taskhostw|WmiPrvSE|NisSrv|MpDefenderCoreService'
while (-not $Sync.Stop) {
    if (-not $Sync.ProcOn) { Start-Sleep -Milliseconds 300; continue }
    try {
        $rows = @(Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -Property Name, IDProcess, PercentProcessorTime, WorkingSetPrivate, IODataBytesPersec -ErrorAction Stop)
        $g = @{}
        foreach ($r in $rows) {
            if ($r.IDProcess -eq 0 -or $r.Name -eq '_Total' -or $r.Name -eq 'Idle') { continue }
            $n = $r.Name -replace '#\d+$', ''
            if (-not $g.ContainsKey($n)) { $g[$n] = @{ Name = $n; Cpu = 0.0; Ram = [int64]0; Io = [int64]0; Count = 0; Pids = New-Object System.Collections.Generic.List[int] } }
            $x = $g[$n]
            $x.Cpu += [double]$r.PercentProcessorTime / $cores
            $x.Ram += [int64]$r.WorkingSetPrivate
            $x.Io += [int64]$r.IODataBytesPersec
            $x.Count++
            $x.Pids.Add([int]$r.IDProcess)
        }
        $list = New-Object System.Collections.Generic.List[object]
        foreach ($x in $g.Values) {
            if (-not $info.ContainsKey($x.Name)) {
                $d = @{ Desc = ''; Path = ''; Company = ''; System = ($x.Name -match "^($crit)$") }
                try {
                    $p = Get-Process -Id $x.Pids[0] -ErrorAction Stop
                    $d.Path = [string]$p.Path
                    $d.Desc = [string]$p.Description
                    $d.Company = [string]$p.Company
                    if ($d.Path -match '(?i)^[A-Z]:\\Windows\\' -and $d.Company -match 'Microsoft') { $d.System = $true }
                } catch { }
                $info[$x.Name] = $d
            }
            $i = $info[$x.Name]
            $list.Add(@{ Name = $x.Name; Desc = $i.Desc; Path = $i.Path; Company = $i.Company; System = $i.System; Cpu = [math]::Round($x.Cpu, 1); Ram = $x.Ram; Io = $x.Io; Count = $x.Count; Pids = $x.Pids.ToArray() })
        }
        $tm = 0; $fm = 0; $sb = 0
        try { $os = Get-CimInstance Win32_OperatingSystem -Property TotalVisibleMemorySize, FreePhysicalMemory -ErrorAction Stop; $tm = [int64]$os.TotalVisibleMemorySize * 1KB; $fm = [int64]$os.FreePhysicalMemory * 1KB } catch { }
        try { $mm = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory -Property StandbyCacheNormalPriorityBytes, StandbyCacheReserveBytes, StandbyCacheCoreBytes -ErrorAction Stop; $sb = [int64]$mm.StandbyCacheNormalPriorityBytes + [int64]$mm.StandbyCacheReserveBytes + [int64]$mm.StandbyCacheCoreBytes } catch { }
        $Sync.Procs = @{ At = [DateTime]::Now; List = $list.ToArray(); Total = $rows.Count; TotalMem = $tm; FreeMem = $fm; Standby = $sb }
    } catch { $Sync.Procs = @{ At = [DateTime]::Now; List = @(); Error = $_.Exception.Message } }
    for ($k = 0; $k -lt 15 -and -not $Sync.Stop -and $Sync.ProcOn; $k++) { Start-Sleep -Milliseconds 100 }
}
'@

function Start-AstraProcMonitor {
    if ($Script:ProcMon) { return }
    try {
        $rs = [runspacefactory]::CreateRunspace()
        $rs.Open()
        $ps = [powershell]::Create()
        $ps.Runspace = $rs
        [void]$ps.AddScript($Script:AstraProcScript).AddArgument($Script:Sync)
        $Script:ProcMon = @{ PS = $ps; RS = $rs; Handle = $ps.BeginInvoke() }
    } catch { Write-AstraLog "Monitor de processos indisponível: $($_.Exception.Message)" 'AVISO' }
}

function Stop-AstraProcMonitor {
    if ($Script:ProcMon) {
        try { [void]$Script:ProcMon.Handle.AsyncWaitHandle.WaitOne(2500); $Script:ProcMon.PS.Dispose(); $Script:ProcMon.RS.Dispose() } catch { }
    }
}

function Stop-AstraProcessGroup {
    param([int[]]$Pids, [string]$Name)
    $ok = 0; $fail = 0
    foreach ($id in $Pids) {
        try { Stop-Process -Id $id -Force -ErrorAction Stop; $ok++ } catch { $fail++ }
    }
    Write-AstraLog "Fechado: $Name ($ok processo(s)$(if ($fail) { ", $fail não fecharam" }))." $(if ($fail) { 'AVISO' } else { 'OK' })
    return $ok
}

# ---------- Tempo de boot por programa (registro de desempenho do próprio Windows) ----------
function Get-AstraBootImpact {
    $map = @{}
    $boot = $null
    try {
        $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Diagnostics-Performance/Operational'; Id = 100, 101, 102, 103 } -MaxEvents 500 -ErrorAction Stop)
        foreach ($e in $ev) {
            $x = [xml]$e.ToXml()
            $d = @{}
            foreach ($n in @($x.Event.EventData.Data)) { $d[[string]$n.Name] = [string]$n.'#text' }
            if ($e.Id -eq 100) {
                if (-not $boot -and $d['BootTime']) { $boot = @{ Ms = [int]$d['BootTime']; Post = [int]$d['BootPostBootTime']; When = $e.TimeCreated.ToString('dd/MM/yyyy HH:mm') } }
                continue
            }
            $f = if ($d['FileName']) { $d['FileName'] } else { $d['Name'] }
            if (-not $f) { continue }
            $k = ([IO.Path]::GetFileName($f)).ToLowerInvariant()
            $deg = 0
            if ($d['DegradationTime']) { $deg = [int]$d['DegradationTime'] } elseif ($d['TotalTime']) { $deg = [int]$d['TotalTime'] }
            if (-not $map.ContainsKey($k)) { $map[$k] = @{ Name = $d['FriendlyName']; Total = 0; Count = 0; Max = 0 } }
            $m = $map[$k]
            $m.Total += $deg; $m.Count++
            if ($deg -gt $m.Max) { $m.Max = $deg }
        }
    } catch { }
    foreach ($m in $map.Values) { $m.Avg = [int]($m.Total / [math]::Max(1, $m.Count)) }
    return @{ Map = $map; Boot = $boot }
}

# ---------- Memória em espera (standby) ----------
function Initialize-AstraMemNative {
    if ('AstraMem' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class AstraMem {
    [DllImport("ntdll.dll")] static extern uint NtSetSystemInformation(int infoClass, ref int info, int length);
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool OpenProcessToken(IntPtr h, uint acc, out IntPtr tok);
    [DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)] static extern bool LookupPrivilegeValue(string sys, string name, out long luid);
    [StructLayout(LayoutKind.Sequential, Pack = 4)] struct TP { public int Count; public long Luid; public int Attr; }
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool AdjustTokenPrivileges(IntPtr tok, bool dis, ref TP n, int len, IntPtr p, IntPtr r);
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    static void Enable(string name) {
        IntPtr t;
        if (!OpenProcessToken(GetCurrentProcess(), 0x28, out t)) return;
        TP tp = new TP(); tp.Count = 1; tp.Attr = 2;
        LookupPrivilegeValue(null, name, out tp.Luid);
        AdjustTokenPrivileges(t, false, ref tp, 0, IntPtr.Zero, IntPtr.Zero);
        CloseHandle(t);
    }
    public static uint PurgeStandby() {
        Enable("SeProfileSingleProcessPrivilege");
        int cmd = 4;
        return NtSetSystemInformation(80, ref cmd, 4);
    }
}
'@
}

function Get-AstraStandbyBytes {
    try {
        $m = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory -ErrorAction Stop
        return [int64]$m.StandbyCacheNormalPriorityBytes + [int64]$m.StandbyCacheReserveBytes + [int64]$m.StandbyCacheCoreBytes
    } catch { return [int64]-1 }
}

function Clear-AstraStandbyMemory {
    Initialize-AstraMemNative
    $before = Get-AstraStandbyBytes
    $rc = [AstraMem]::PurgeStandby()
    Start-Sleep -Milliseconds 600
    $after = Get-AstraStandbyBytes
    if ($rc -ne 0) { throw ('O Windows recusou (código 0x{0:X8}).' -f $rc) }
    $freed = if ($before -ge 0 -and $after -ge 0) { [math]::Max([int64]0, $before - $after) } else { [int64]0 }
    Write-AstraLog "RAM em espera liberada: $(Format-AstraSize $freed)." 'OK'
    return @{ Freed = $freed; Before = $before; After = $after }
}

# ---------- Relatório do PC ----------
function ConvertTo-AstraHtml { param([string]$T) return [Net.WebUtility]::HtmlEncode([string]$T) }

function New-AstraPcReport {
    param($Findings = @(), $Temps = $null, [string]$Dest = '')
    Write-AstraLog 'Relatório: juntando as informações do PC...'
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
    $cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $bb = Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue | Select-Object -First 1
    $bios = Get-CimInstance Win32_BIOS -ErrorAction SilentlyContinue | Select-Object -First 1
    $gpus = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch 'Basic Display|Remote' })
    $ram = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue)
    $build = ''
    try { $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop; $build = "$($cv.DisplayVersion) (build $($cv.CurrentBuild).$($cv.UBR))" } catch { }
    $sec = @()
    $sec += , @('Sistema', @(
            @('Windows', "$($os.Caption) $build"),
            @('Ligado desde', $(if ($os) { $os.LastBootUpTime.ToString('dd/MM/yyyy HH:mm') } else { '' })),
            @('Processador', "$($cpu.Name) ($($cpu.NumberOfCores) núcleos / $($cpu.NumberOfLogicalProcessors) threads)"),
            @('Placa-mãe', "$($bb.Manufacturer) $($bb.Product)"),
            @('BIOS', "$($bios.SMBIOSBIOSVersion) de $(if ($bios.ReleaseDate) { ([datetime]$bios.ReleaseDate).ToString('dd/MM/yyyy') })"),
            @('Memória RAM', ("{0} GB em {1} pente(s){2}" -f [math]::Round([double]$cs.TotalPhysicalMemory / 1GB), $ram.Count, $(if ($ram.Count -and $ram[0].ConfiguredClockSpeed) { " a $($ram[0].ConfiguredClockSpeed) MHz" } else { '' })))
        ))
    $g = @()
    foreach ($v in $gpus) { $g += , @('Placa de vídeo', "$($v.Name) · driver $($v.DriverVersion)$(if ($v.DriverDate) { " de $(([datetime]$v.DriverDate).ToString('dd/MM/yyyy'))" })") }
    if ($Temps) {
        if ($null -ne $Temps['Cpu']) { $g += , @('Temperatura CPU', "$($Temps['Cpu']) °C") }
        if ($null -ne $Temps['Gpu']) { $g += , @('Temperatura GPU', "$($Temps['Gpu']) °C (uso $($Temps['GpuLoad'])%)") }
    }
    $sec += , @('Vídeo e temperaturas', $g)
    $dk = @()
    try {
        $dh = Get-AstraDiskHealth
        foreach ($d in @($dh['Disks'])) {
            $st = if ($d.Level -eq 'ok') { 'saúde boa' } else { 'ATENÇÃO: ' + (@($d.Issues) -join '; ') }
            $extra = @()
            if ($null -ne $d.Temp) { $extra += "$($d.Temp) °C" }
            if ($null -ne $d.Wear) { $extra += "desgaste $($d.Wear)%" }
            $dk += , @($d.Name, "$($d.Media) $($d.SizeGb) GB $($d.Drives) · $st$(if ($extra.Count) { ' · ' + ($extra -join ', ') })")
        }
        foreach ($v in @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.Size -gt 0 } | Sort-Object DriveLetter)) {
            $dk += , @("Unidade $($v.DriveLetter):", "$(Format-AstraSize $v.SizeRemaining) livres de $(Format-AstraSize $v.Size)")
        }
    } catch { }
    $sec += , @('Discos', $dk)
    $dr = @()
    try {
        $rep = Get-AstraDriverReport
        foreach ($p in @($rep['Problems'])) { $dr += , @("PROBLEMA: $($p.Name)", $p.Why) }
        foreach ($d in @($rep['Main'])) { $dr += , @("$($d.Class): $($d.Name)", "$($d.Provider) $($d.Version) $($d.Date)") }
    } catch { }
    $sec += , @('Drivers', $dr)
    $fi = @()
    foreach ($f in @($Findings)) { if ($f) { $fi += , @("[$($f.Severity)] $($f.Title)", [string]$f.Reason) } }
    if ($fi.Count -eq 0) { $fi += , @('Diagnóstico', 'Nenhum problema encontrado (ou o diagnóstico ainda não rodou).') }
    $sec += , @('Diagnóstico do Astra', $fi)
    $ev = @()
    try {
        $sa = Get-AstraShutdownAnalysis
        if ($sa -and $sa['Summary']) { $ev += , @('Desligamentos inesperados', [string]$sa['Summary']) }
    } catch { }
    try { $bi = Get-AstraBootImpact; if ($bi['Boot']) { $ev += , @('Último boot medido', "$([math]::Round($bi['Boot'].Ms / 1000, 1)) s ($($bi['Boot'].When))") } } catch { }
    if ($ev.Count) { $sec += , @('Estabilidade', $ev) }
    $tw = @()
    try { foreach ($a in @((Get-AstraState).applied)) { $tw += , @([string]$a.name, "aplicado em $($a.appliedAt)") } } catch { }
    if ($tw.Count) { $sec += , @('Otimizações aplicadas pelo Astra', $tw) }

    # Texto simples (para colar em fórum) e HTML
    $txt = New-Object System.Text.StringBuilder
    [void]$txt.AppendLine("Relatório do PC - Astra Cleaner $AstraVersion - $((Get-Date).ToString('dd/MM/yyyy HH:mm'))")
    $html = New-Object System.Text.StringBuilder
    [void]$html.Append('<!DOCTYPE html><html lang="pt-BR"><head><meta charset="utf-8"><title>Relatório do PC</title><style>body{background:#0b0b0c;color:#ececee;font-family:Segoe UI,Arial,sans-serif;margin:0;padding:40px}h1{font-weight:600;margin:0 0 4px}p.s{color:#8a8a93;margin:0 0 28px}section{background:#131315;border:1px solid #202023;border-radius:16px;padding:18px 22px;margin-bottom:16px}h2{font-size:13px;letter-spacing:.08em;text-transform:uppercase;color:#6b7fa8;margin:0 0 10px}table{width:100%;border-collapse:collapse}td{padding:7px 0;border-top:1px solid #1d1d20;vertical-align:top;font-size:14px}td.k{color:#8a8a93;width:34%;padding-right:16px}tr:first-child td{border-top:0}.w{color:#facc15}</style></head><body>')
    [void]$html.Append("<h1>Relatório do PC</h1><p class=""s"">$(ConvertTo-AstraHtml $env:COMPUTERNAME) · gerado pelo Astra Cleaner $AstraVersion em $((Get-Date).ToString('dd/MM/yyyy HH:mm'))</p>")
    foreach ($s in $sec) {
        if (@($s[1]).Count -eq 0) { continue }
        [void]$txt.AppendLine(''); [void]$txt.AppendLine("== $($s[0]) ==")
        [void]$html.Append("<section><h2>$(ConvertTo-AstraHtml $s[0])</h2><table>")
        foreach ($r in @($s[1])) {
            [void]$txt.AppendLine("$($r[0]): $($r[1])")
            $cls = if ("$($r[0]) $($r[1])" -match 'PROBLEMA|ATENÇÃO|\[alta\]') { ' class="w"' } else { '' }
            [void]$html.Append("<tr><td class=""k"">$(ConvertTo-AstraHtml $r[0])</td><td$cls>$(ConvertTo-AstraHtml $r[1])</td></tr>")
        }
        [void]$html.Append('</table></section>')
    }
    [void]$html.Append('</body></html>')
    if (-not $Dest) { $Dest = [Environment]::GetFolderPath('Desktop') }
    $file = Join-Path $Dest ("Relatorio-PC-$env:COMPUTERNAME-$(Get-Date -Format 'yyyyMMdd-HHmm').html")
    [IO.File]::WriteAllText($file, $html.ToString(), (New-Object System.Text.UTF8Encoding($true)))
    Write-AstraLog "Relatório salvo em $file" 'OK'
    return @{ File = $file; Text = $txt.ToString() }
}

# ---------- Modo Gamer Extremo ----------
# Serviços que continuam iniciando sozinhos no "mínimo absoluto"
function Get-AstraEssentialServices {
    return @('AudioEndpointBuilder', 'Audiosrv', 'BFE', 'BrokerInfrastructure', 'CoreMessagingRegistrar', 'CryptSvc', 'DcomLaunch', 'Dhcp', 'Dnscache', 'EventLog', 'EventSystem',
        'FontCache', 'gpsvc', 'KeyIso', 'LanmanWorkstation', 'LSM', 'mpssvc', 'NlaSvc', 'nsi', 'netprofm', 'Power', 'ProfSvc', 'RpcEptMapper', 'RpcSs', 'SamSs', 'Schedule',
        'SecurityHealthService', 'SENS', 'ShellHWDetection', 'sppsvc', 'StateRepository', 'SystemEventsBroker', 'Themes', 'TimeBrokerSvc', 'UserManager', 'Wcmsvc', 'WinDefend',
        'WinHttpAutoProxySvc', 'Winmgmt', 'WlanSvc', 'WpnService', 'wscsvc', 'NcbService', 'tiledatamodelsvc', 'camsvc', 'Appinfo', 'DispBrokerDesktopSvc', 'DisplayEnhancementService',
        'Spooler', 'TokenBroker', 'AppIDSvc', 'mpsdrv', 'WdNisSvc', 'Sense', 'iphlpsvc', 'TrustedInstaller', 'msiserver', 'DeviceInstall', 'DsmSvc', 'PlugPlay', 'VaultSvc', 'SgrmBroker', 'LxpSvc')
}

function Get-AstraMinimalServiceTweak {
    $keep = @{}
    foreach ($n in (Get-AstraEssentialServices)) { $keep[$n.ToLowerInvariant()] = $true }
    $list = @()
    foreach ($s in @(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue)) {
        if ($s.StartMode -ne 'Auto') { continue }
        if ($s.Name -match '_[0-9a-f]{4,}$') { continue }                    # serviços por usuário
        if ([string]$s.PathName -notmatch '(?i)\\Windows\\system32\\svchost\.exe') { continue }  # só serviços do próprio Windows
        if ($keep.ContainsKey($s.Name.ToLowerInvariant())) { continue }
        $list += [pscustomobject]@{ name = $s.Name; startup = 'Manual' }
    }
    $t = $AstraTweaks | Where-Object { $_.id -eq 'ext-minimo' } | Select-Object -First 1
    Write-AstraLog "Mínimo absoluto: $($list.Count) serviço(s) do Windows vão para Manual."
    return [pscustomobject]@{ id = 'ext-minimo'; name = $t.name; category = 'Extremo'; reboot = $true; services = $list }
}

function Get-AstraRunningServiceCount { return @(Get-CimInstance Win32_Service -Filter "State='Running'" -ErrorAction SilentlyContinue).Count }

function Get-AstraExtremeOneDrive {
    $paths = @("$env:SystemRoot\SysWOW64\OneDriveSetup.exe", "$env:SystemRoot\System32\OneDriveSetup.exe")
    $paths += @(Get-ChildItem -Path "$env:LOCALAPPDATA\Microsoft\OneDrive\*\OneDriveSetup.exe" -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    $paths += @(Get-ChildItem -Path "$env:ProgramFiles\Microsoft OneDrive\*\OneDriveSetup.exe" -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    return @($paths | Where-Object { Test-Path -LiteralPath $_ })
}

function Remove-AstraOneDrive {
    Write-AstraLog 'Removendo o OneDrive (seus arquivos na nuvem continuam salvos online)...'
    Get-Process OneDrive -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    $setup = Get-AstraExtremeOneDrive | Select-Object -First 1
    if ($setup) {
        $p = Start-Process -FilePath $setup -ArgumentList '/uninstall' -Wait -PassThru -WindowStyle Hidden
        Write-AstraLog "OneDrive removido (código $($p.ExitCode)). Para voltar: Baixar programas > busque OneDrive, ou winget install Microsoft.OneDrive." 'OK'
        return $true
    }
    try { $r = Invoke-AstraWinget @('uninstall', '--id', 'Microsoft.OneDrive', '-e', '--silent', '--accept-source-agreements', '--disable-interactivity'); if ($r.Code -eq 0) { Write-AstraLog 'OneDrive removido pelo winget.' 'OK'; return $true } } catch { }
    Write-AstraLog 'OneDrive não encontrado ou não pôde ser removido.' 'AVISO'
    return $false
}

# ---------------- Remover o Edge (mantém o WebView2) ----------------
# Método baseado no script UninstallEdge.ps1 de ave9858 (CC0-1.0): usa o desinstalador oficial do Edge.

function Get-AstraEdgeInfo {
    $edgeGuid = '{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}'; $wvGuid = '{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}'
    $uninst = $null; $ver = $null; $wv = $null
    try {
        $hk = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, [Microsoft.Win32.RegistryView]::Registry32)
        $k = $hk.OpenSubKey('SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Microsoft Edge')
        if ($k) { $uninst = [string]$k.GetValue('UninstallString'); $ver = [string]$k.GetValue('DisplayVersion'); $k.Close() }
        $c = $hk.OpenSubKey("SOFTWARE\Microsoft\EdgeUpdate\Clients\$wvGuid")
        if ($c) { $v = [string]$c.GetValue('pv'); if ($v -and $v -ne '0.0.0.0') { $wv = $v }; $c.Close() }
        $hk.Close()
    } catch { }
    if (-not $wv) {
        $d = Get-ChildItem -Path "${env:ProgramFiles(x86)}\Microsoft\EdgeWebView\Application\*\msedgewebview2.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($d) { $wv = $d.Directory.Name }
    }
    $exe = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    $blocked = $false
    try { $blocked = ((Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate' -ErrorAction Stop)."Install$edgeGuid" -eq 0) } catch { }
    return [pscustomobject]@{ Installed = [bool]($uninst -or $exe); Version = $ver; UninstallString = $uninst; WebView2 = $wv; Blocked = $blocked }
}

function Set-AstraEdgeBlock {
    param([bool]$On)
    $p = 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate'
    if ($On) {
        if (-not (Test-Path $p)) { [void](New-Item -Path $p -Force) }
        # 0 = não instalar o Edge; 1 = WebView2 continua podendo instalar e atualizar
        Set-ItemProperty -Path $p -Name "Install{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}" -Value 0 -Type DWord
        Set-ItemProperty -Path $p -Name "Install{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" -Value 1 -Type DWord
        Set-ItemProperty -Path $p -Name "Update{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" -Value 1 -Type DWord
        Set-ItemProperty -Path $p -Name 'CreateDesktopShortcutDefault' -Value 0 -Type DWord
        $e = 'HKLM:\SOFTWARE\Microsoft\EdgeUpdate'
        if (-not (Test-Path $e)) { [void](New-Item -Path $e -Force) }
        Set-ItemProperty -Path $e -Name 'DoNotUpdateToEdgeWithChromium' -Value 1 -Type DWord
    } else {
        foreach ($n in "Install{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}", 'CreateDesktopShortcutDefault') { Remove-ItemProperty -Path $p -Name $n -ErrorAction SilentlyContinue }
        Remove-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\EdgeUpdate' -Name 'DoNotUpdateToEdgeWithChromium' -ErrorAction SilentlyContinue
    }
}

function Invoke-AstraEdgeUninstaller {
    param([string]$Command)
    # O desinstalador do Edge só aceita rodar em certas condições; isto reproduz essas condições (método CC0 de ave9858)
    $hk = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, [Microsoft.Win32.RegistryView]::Registry32)
    $ms = $hk.OpenSubKey('SOFTWARE\Microsoft', $true)
    try {
        $cs = $ms.OpenSubKey('EdgeUpdate\ClientState\{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}', $true)
        if ($cs) { if ($null -ne $cs.GetValue('experiment_control_labels')) { $cs.DeleteValue('experiment_control_labels') }; $cs.Close() }
        $dev = $ms.CreateSubKey('EdgeUpdateDev'); $dev.SetValue('AllowUninstall', ''); $dev.Close()
    } catch { Write-AstraLog "Registro do Edge: $($_.Exception.Message)" 'AVISO' }
    $tmp = "$env:SystemRoot\SystemTemp"
    if (-not (Test-Path -LiteralPath $tmp)) { $tmp = (New-Item -Path "$env:SystemRoot\Temp\$([Guid]::NewGuid().Guid)" -ItemType Directory).FullName }
    $fake = Join-Path $tmp 'dllhost.exe'
    $uwp = "$env:SystemRoot\SystemApps\Microsoft.MicrosoftEdge_8wekyb3d8bbwe"
    $made = $false
    try {
        Copy-Item -LiteralPath "$env:SystemRoot\System32\cmd.exe" -Destination $fake -Force
        if (-not (Test-Path -LiteralPath $uwp)) { [void](New-Item -Path $uwp -ItemType Directory -ErrorAction SilentlyContinue); $made = $true }
        if (-not (Test-Path -LiteralPath "$uwp\MicrosoftEdge.exe")) { [void](New-Item -Path "$uwp\MicrosoftEdge.exe" -ItemType File -ErrorAction SilentlyContinue) }
        Start-Process -FilePath $fake -ArgumentList "/c $Command --force-uninstall" -WindowStyle Hidden -Wait
    } finally {
        Remove-Item -LiteralPath "$uwp\MicrosoftEdge.exe" -Force -ErrorAction SilentlyContinue
        if ($made) { Remove-Item -LiteralPath $uwp -Force -ErrorAction SilentlyContinue }
        Remove-Item -LiteralPath $fake -Force -ErrorAction SilentlyContinue
        try { $ms.Close(); $hk.Close() } catch { }
    }
    Start-Sleep -Seconds 2
}

function Get-AstraWebViewUninstall {
    try {
        $hk = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, [Microsoft.Win32.RegistryView]::Registry32)
        $k = $hk.OpenSubKey('SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Microsoft EdgeWebView')
        $u = if ($k) { [string]$k.GetValue('UninstallString') } else { $null }
        if ($k) { $k.Close() }; $hk.Close()
        return $u
    } catch { return $null }
}

function Remove-AstraEdge {
    param([bool]$RemoveWebView = $false)
    $info = Get-AstraEdgeInfo
    $edgeOk = $true; $wvOk = $null
    if ($info.Installed) {
        if (-not $info.WebView2 -and -not $RemoveWebView) {
            Write-AstraLog 'WebView2 não encontrado separado do Edge. Instalando antes, para nenhum programa parar de funcionar...'
            try { [void](Invoke-AstraWinget @('install', '--id', 'Microsoft.EdgeWebView2Runtime', '-e', '--silent', '--accept-source-agreements', '--accept-package-agreements', '--disable-interactivity')) } catch { }
            $info = Get-AstraEdgeInfo
            if (-not $info.WebView2) { Write-AstraLog 'Não consegui instalar o WebView2 sozinho. Cancelado para não quebrar programas que dependem dele.' 'ERRO'; return @{ Ok = $false; Reason = 'webview' } }
        }
        if (-not $info.UninstallString) { Write-AstraLog 'Não achei o desinstalador do Edge no registro.' 'ERRO'; return @{ Ok = $false; Reason = 'nouninst' } }
        Write-AstraLog "Removendo o Microsoft Edge $($info.Version)$(if (-not $RemoveWebView) { " (o WebView2 $($info.WebView2) fica)" })..."
        Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Invoke-AstraEdgeUninstaller -Command $info.UninstallString
        $edgeOk = -not (Get-AstraEdgeInfo).UninstallString
    } else { Write-AstraLog 'O Microsoft Edge já não está instalado.' 'OK' }
    if ($RemoveWebView) {
        $wu = Get-AstraWebViewUninstall
        if ($wu) {
            Write-AstraLog 'Removendo também o WebView2 (programas que precisam dele podem pedir para instalar de novo)...'
            Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
            Invoke-AstraEdgeUninstaller -Command $wu
            $wvOk = -not (Get-AstraWebViewUninstall)
            if ($wvOk) { Write-AstraLog 'WebView2 removido. Se algum app parar de abrir, instale de novo em Baixar programas > Componentes.' 'OK' } else { Write-AstraLog 'O desinstalador do WebView2 não concluiu.' 'AVISO' }
        } else { $wvOk = $true }
    }
    Set-AstraEdgeBlock $true
    foreach ($l in @("$env:PUBLIC\Desktop\Microsoft Edge.lnk", "$env:USERPROFILE\Desktop\Microsoft Edge.lnk", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Microsoft Edge.lnk", "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar\Microsoft Edge.lnk")) {
        Remove-Item -LiteralPath $l -Force -ErrorAction SilentlyContinue
    }
    $after = Get-AstraEdgeInfo
    if (-not $edgeOk) {
        Write-AstraLog 'O desinstalador do Edge não terminou a remoção. Reinicie o PC e tente de novo.' 'ERRO'
        return @{ Ok = $false; Reason = 'failed'; WebView2 = $after.WebView2; WebViewRemoved = $wvOk }
    }
    Write-AstraLog "Microsoft Edge removido. $(if ($after.WebView2) { "WebView2 continua instalado ($($after.WebView2))." } else { 'WebView2 não está instalado.' }) Reinstalação automática do Edge bloqueada." 'OK'
    return @{ Ok = $true; WebView2 = $after.WebView2; WebViewRemoved = $wvOk }
}

function Install-AstraEdge {
    Write-AstraLog 'Liberando e reinstalando o Microsoft Edge...'
    Set-AstraEdgeBlock $false
    $r = $null
    try { $r = Invoke-AstraWinget @('install', '--id', 'Microsoft.Edge', '-e', '--silent', '--force', '--accept-source-agreements', '--accept-package-agreements', '--disable-interactivity') } catch { Write-AstraLog $_.Exception.Message 'ERRO' }
    $ok = (Get-AstraEdgeInfo).Installed
    if ($ok) { Write-AstraLog 'Microsoft Edge reinstalado.' 'OK' } else { Write-AstraLog "Não consegui reinstalar pelo winget (código $(if ($r) { $r.Code })). Baixe em microsoft.com/edge." 'ERRO' }
    return @{ Ok = $ok }
}

function Invoke-AstraExtreme {
    param([string[]]$TweakIds, [string[]]$Pkgs, [bool]$OneDrive, [bool]$Edge, [bool]$EdgeWebView)
    Write-AstraLog 'Modo Gamer Extremo: criando ponto de restauração (obrigatório neste modo)...'
    [void](New-AstraRestorePoint -Description 'Astra Cleaner - antes do Modo Gamer Extremo')
    $ok = 0; $fail = 0
    foreach ($id in @($TweakIds)) {
        if (-not $id) { continue }
        $t = $AstraTweaks | Where-Object { $_.id -eq $id } | Select-Object -First 1
        if (-not $t) { continue }
        if ($t.special -eq 'svc-minimal') { $t = Get-AstraMinimalServiceTweak }
        Write-AstraLog "Aplicando: $($t.name)..."
        try { if (Invoke-AstraTweak -Tweak $t) { $ok++ } else { $fail++ } } catch { $fail++; Write-AstraLog "$($t.name): $($_.Exception.Message)" 'ERRO' }
    }
    $apps = @{ Ok = 0; Fail = 0 }
    if (@($Pkgs).Count -gt 0) { $apps = Remove-AstraBloat -Packages $Pkgs }
    $od = $false
    if ($OneDrive) { $od = Remove-AstraOneDrive }
    $ed = $null
    if ($Edge) { $ed = Remove-AstraEdge -RemoveWebView $EdgeWebView }
    Write-AstraLog "Modo Gamer Extremo concluído: $ok ajuste(s) aplicado(s), $fail com problema, $($apps.Ok) app(s) removido(s)." 'OK'
    return @{ Ok = $ok; Fail = $fail; Apps = $apps.Ok; OneDrive = $od; Edge = $ed; Running = (Get-AstraRunningServiceCount) }
}
