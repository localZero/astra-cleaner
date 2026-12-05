# Astra Cleaner Optimizations - v1.2: checagem para jogos (FPS e input lag)
# Foca no que muda FPS de verdade: RAM com XMP/EXPO e em dual channel, monitor na taxa certa,
# placa de vídeo no link PCIe certo, configurações de latência da NVIDIA e modo MSI.

# ---------- Monitores (taxa de atualização) ----------
function Initialize-AstraDisplayNative {
    if ('AstraDisplay' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class AstraDisplay {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DEVMODE {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
        public short dmSpecVersion; public short dmDriverVersion; public short dmSize; public short dmDriverExtra;
        public int dmFields;
        public int dmPositionX; public int dmPositionY; public int dmDisplayOrientation; public int dmDisplayFixedOutput;
        public short dmColor; public short dmDuplex; public short dmYResolution; public short dmTTOption; public short dmCollate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
        public short dmLogPixels; public int dmBitsPerPel; public int dmPelsWidth; public int dmPelsHeight;
        public int dmDisplayFlags; public int dmDisplayFrequency;
        public int dmICMMethod; public int dmICMIntent; public int dmMediaType; public int dmDitherType;
        public int dmReserved1; public int dmReserved2; public int dmPanningWidth; public int dmPanningHeight;
    }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DISPLAY_DEVICE {
        public int cb;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string DeviceName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceString;
        public int StateFlags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceID;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceKey;
    }
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool EnumDisplayDevices(string dev, uint num, ref DISPLAY_DEVICE dd, uint flags);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool EnumDisplaySettings(string dev, int mode, ref DEVMODE dm);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int ChangeDisplaySettingsEx(string dev, ref DEVMODE dm, IntPtr hwnd, uint flags, IntPtr lParam);

    public class Info { public string Device; public string Adapter; public string Monitor; public int Width; public int Height; public int Hz; public int MaxHz; }

    public static List<Info> List() {
        var res = new List<Info>();
        for (uint i = 0; i < 16; i++) {
            var dd = new DISPLAY_DEVICE(); dd.cb = Marshal.SizeOf(dd);
            if (!EnumDisplayDevices(null, i, ref dd, 0)) break;
            if ((dd.StateFlags & 1) == 0) continue; // não está ligado à área de trabalho
            var cur = new DEVMODE(); cur.dmSize = (short)Marshal.SizeOf(cur);
            if (!EnumDisplaySettings(dd.DeviceName, -1, ref cur)) continue;
            var info = new Info { Device = dd.DeviceName, Adapter = dd.DeviceString, Width = cur.dmPelsWidth, Height = cur.dmPelsHeight, Hz = cur.dmDisplayFrequency, MaxHz = cur.dmDisplayFrequency };
            var mon = new DISPLAY_DEVICE(); mon.cb = Marshal.SizeOf(mon);
            if (EnumDisplayDevices(dd.DeviceName, 0, ref mon, 0)) info.Monitor = mon.DeviceString;
            var m = new DEVMODE(); m.dmSize = (short)Marshal.SizeOf(m);
            for (int k = 0; EnumDisplaySettings(dd.DeviceName, k, ref m); k++) {
                if (m.dmPelsWidth == cur.dmPelsWidth && m.dmPelsHeight == cur.dmPelsHeight && m.dmBitsPerPel == cur.dmBitsPerPel && m.dmDisplayFrequency > info.MaxHz) info.MaxHz = m.dmDisplayFrequency;
            }
            res.Add(info);
        }
        return res;
    }

    public static int SetHz(string device, int hz) {
        var cur = new DEVMODE(); cur.dmSize = (short)Marshal.SizeOf(cur);
        if (!EnumDisplaySettings(device, -1, ref cur)) return -100;
        cur.dmDisplayFrequency = hz;
        cur.dmFields = 0x400000; // DM_DISPLAYFREQUENCY
        return ChangeDisplaySettingsEx(device, ref cur, IntPtr.Zero, 1, IntPtr.Zero); // CDS_UPDATEREGISTRY
    }
}
'@
}

function Get-AstraDisplays {
    Initialize-AstraDisplayNative
    $edidMax = @()
    try {
        foreach ($m in @(Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorListedSupportedSourceModes -ErrorAction Stop)) {
            $best = 0
            foreach ($s in @($m.MonitorSourceModes)) { if ($s.VerticalRefreshRateDenominator -gt 0) { $hz = [math]::Round($s.VerticalRefreshRateNumerator / $s.VerticalRefreshRateDenominator); if ($hz -gt $best) { $best = $hz } } }
            $edidMax += $best
        }
    } catch { }
    $list = @()
    $ds = @([AstraDisplay]::List())
    foreach ($d in $ds) {
        $edid = if ($ds.Count -eq 1 -and $edidMax.Count -ge 1) { ($edidMax | Measure-Object -Maximum).Maximum } else { 0 }
        $list += @{ Device = $d.Device; Adapter = $d.Adapter; Monitor = $d.Monitor; Width = $d.Width; Height = $d.Height; Hz = $d.Hz; MaxHz = $d.MaxHz; EdidHz = [int]$edid }
    }
    return $list
}

function Set-AstraDisplayHz {
    param([string]$Device, [int]$Hz)
    Initialize-AstraDisplayNative
    $rc = [AstraDisplay]::SetHz($Device, $Hz)
    if ($rc -ne 0) { throw "O Windows não aceitou $Hz Hz (código $rc)." }
    Write-AstraLog "Monitor $Device agora em $Hz Hz." 'OK'
}

# ---------- Memória RAM ----------
function Get-AstraRamRatedFromPart {
    param([string]$Part)
    $p = ([string]$Part).Trim().ToUpperInvariant()
    if (-not $p) { return 0 }
    $m = [regex]::Match($p, '(?<!\d)(2400|2666|2800|2933|3000|3200|3333|3466|3600|3733|3800|3866|4000|4133|4266|4400|4600|4800|5200|5600|6000|6200|6400|6600|6800|7200|7600|8000)(?!\d)')
    if ($m.Success) { return [int]$m.Groups[1].Value }
    $m = [regex]::Match($p, '(?:HX|KF|KVR)[45](\d{2})C')   # Kingston / HyperX: KF432C16 = 3200
    if ($m.Success) { return [int]$m.Groups[1].Value * 100 }
    return 0
}

function Get-AstraRamInfo {
    $mods = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue)
    if ($mods.Count -eq 0) { return $null }
    $cur = [int](($mods | Measure-Object -Property ConfiguredClockSpeed -Minimum).Minimum)
    $jedec = [int](($mods | Measure-Object -Property Speed -Maximum).Maximum)
    $type = switch ([int]$mods[0].SMBIOSMemoryType) { 26 { 'DDR4' } 34 { 'DDR5' } 24 { 'DDR3' } default { 'DDR' } }
    $rated = 0
    foreach ($m in $mods) { $r = Get-AstraRamRatedFromPart $m.PartNumber; if ($r -gt $rated) { $rated = $r } }
    $chans = @()
    foreach ($m in $mods) {
        $t = "$($m.BankLabel) $($m.DeviceLocator)".ToUpperInvariant()
        $c = $null
        if ($t -match 'CHANNEL\s*([A-H])') { $c = $Matches[1] }
        elseif ($t -match 'DIMM[_ ]?([A-H])\d') { $c = $Matches[1] }
        elseif ($t -match '(?<![A-Z])([A-H])[12](?!\d)') { $c = $Matches[1] }
        $chans += $c
    }
    $known = @($chans | Where-Object { $_ })
    $sameChannel = ($mods.Count -ge 2 -and $known.Count -eq $mods.Count -and @($known | Select-Object -Unique).Count -eq 1)
    $totalGb = [math]::Round((($mods | Measure-Object -Property Capacity -Sum).Sum) / 1GB)
    return @{
        Count = $mods.Count; TotalGb = $totalGb; Type = $type; Current = $cur; Jedec = $jedec; Rated = $rated
        Parts = @($mods | ForEach-Object { "$($_.Manufacturer) $([string]$_.PartNumber)".Trim() } | Select-Object -Unique)
        Slots = @($mods | ForEach-Object { "$($_.DeviceLocator)" })
        SameChannel = $sameChannel
    }
}

# ---------- Placa de vídeo: link PCIe ----------
function Get-AstraGpuLink {
    $list = @()
    foreach ($g in @(Get-PnpDevice -Class Display -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -like 'PCI\*' })) {
        $p = @{}
        try {
            foreach ($x in @(Get-PnpDeviceProperty -InstanceId $g.InstanceId -KeyName 'DEVPKEY_PciDevice_CurrentLinkWidth', 'DEVPKEY_PciDevice_MaxLinkWidth', 'DEVPKEY_PciDevice_CurrentLinkSpeed', 'DEVPKEY_PciDevice_MaxLinkSpeed' -ErrorAction Stop)) { $p[$x.KeyName] = $x.Data }
        } catch { }
        $gen = { param($v) switch ([int]$v) { 1 { '1.0' } 2 { '2.0' } 3 { '3.0' } 4 { '4.0' } 5 { '5.0' } default { '?' } } }
        $list += @{
            Name = $g.FriendlyName; InstanceId = $g.InstanceId
            CurWidth = [int]$p['DEVPKEY_PciDevice_CurrentLinkWidth']; MaxWidth = [int]$p['DEVPKEY_PciDevice_MaxLinkWidth']
            CurGen = (& $gen $p['DEVPKEY_PciDevice_CurrentLinkSpeed']); MaxGen = (& $gen $p['DEVPKEY_PciDevice_MaxLinkSpeed'])
        }
    }
    return $list
}

# ---------- Modo MSI (Message Signaled Interrupts) ----------
function Get-AstraMsiPath { param([string]$InstanceId) return "HKLM\SYSTEM\CurrentControlSet\Enum\$InstanceId\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties" }

function Get-AstraMsiDevices {
    $list = @()
    $devs = @(Get-PnpDevice -Class Display -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -like 'PCI\*' })
    $devs += @(Get-PnpDevice -Class Net -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -like 'PCI\*' -and $_.Status -eq 'OK' })
    foreach ($d in $devs) {
        $path = Get-AstraMsiPath $d.InstanceId
        $v = Get-AstraRegValue -Path $path -Name 'MSISupported'
        $hasKey = Test-AstraRegKey -Path "HKLM\SYSTEM\CurrentControlSet\Enum\$($d.InstanceId)\Device Parameters\Interrupt Management"
        $list += @{ Name = $d.FriendlyName; Class = $(if ($d.Class -eq 'Display') { 'Placa de vídeo' } else { 'Rede' }); InstanceId = $d.InstanceId; On = ($v.Exists -and [int]$v.Value -eq 1); CanSet = $hasKey }
    }
    return $list
}

function Get-AstraMsiTweak {
    param($Dev)
    $id = 'msi-' + (([BitConverter]::ToString(([Security.Cryptography.MD5]::Create()).ComputeHash([Text.Encoding]::UTF8.GetBytes($Dev.InstanceId)))) -replace '-', '').Substring(0, 10).ToLowerInvariant()
    return [pscustomobject]@{ id = $id; name = "Modo MSI: $($Dev.Name)"; category = 'Jogos'; reboot = $true; registry = @([pscustomobject]@{ path = (Get-AstraMsiPath $Dev.InstanceId); name = 'MSISupported'; type = 'DWord'; value = 1 }) }
}

function Enable-AstraMsi {
    param([object[]]$Devices)
    $ok = 0; $fail = 0
    foreach ($d in $Devices) {
        $t = Get-AstraMsiTweak $d
        Write-AstraLog "Ligando o modo MSI: $($d.Name)..."
        try { if (Invoke-AstraTweak -Tweak $t) { $ok++ } else { $fail++ } } catch { $fail++; Write-AstraLog "  $($d.Name): $($_.Exception.Message)" 'ERRO' }
    }
    return @{ Ok = $ok; Fail = $fail }
}

# ---------- NVIDIA: configurações de latência pelo NVIDIA Profile Inspector ----------
function Get-AstraNpiDir { return (Join-Path (Get-AstraDataPath) 'tools\nvidiaProfileInspector') }

function Install-AstraNpi {
    $dir = Get-AstraNpiDir
    $exe = Join-Path $dir 'nvidiaProfileInspector.exe'
    if (Test-Path -LiteralPath $exe) { return $exe }
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $tmp = Get-AstraSecureDir -Name 'npi'
    $zip = Join-Path $tmp 'nvidiaProfileInspector.zip'
    Write-AstraLog 'NVIDIA: baixando o NVIDIA Profile Inspector 3.0.2.1 do GitHub oficial do autor (Orbmu2k)...'
    # Versão fixa + SHA-256 conferido: se o arquivo for trocado no caminho, o Astra recusa
    Get-AstraFileFromWeb -Url 'https://github.com/Orbmu2k/nvidiaProfileInspector/releases/download/v3.0.2.1/nvidiaProfileInspector.zip' -OutFile $zip
    $hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
    if ($hash -ne '88DCF3514111E8DE630688467C03C36D8C2A8AD9EBC8073F27C069F82B75BB40') {
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
        throw "O arquivo baixado do Profile Inspector não confere (SHA-256 $hash). Por segurança não foi usado."
    }
    Expand-Archive -LiteralPath $zip -DestinationPath $dir -Force
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    if (-not (Test-Path -LiteralPath $exe)) { throw 'O pacote baixado não tem o nvidiaProfileInspector.exe.' }
    return $exe
}

function Get-AstraNvidiaSettings {
    param([switch]$Default)
    # IDs conferidos na lista do próprio Profile Inspector
    if ($Default) {
        return @(
            @{ Name = 'Power Management - Mode'; Id = 0x1057EB71; Value = 5 }
            @{ Name = 'Ultra Low Latency - CPL State'; Id = 0x0005F543; Value = 0 }
            @{ Name = 'Ultra Low Latency - Enabled'; Id = 0x10835000; Value = 0 }
            @{ Name = 'Maximum Pre-Rendered Frames'; Id = 0x007BA09E; Value = 0 }
            @{ Name = 'Texture Filtering - Quality'; Id = 0x00CE2691; Value = 0 }
            @{ Name = 'Shader Cache - Cache Size'; Id = 0x00AC8497; Value = 0x1000 }
        )
    }
    return @(
        @{ Name = 'Power Management - Mode'; Id = 0x1057EB71; Value = 1 }        # Preferir desempenho máximo
        @{ Name = 'Ultra Low Latency - CPL State'; Id = 0x0005F543; Value = 2 }  # Modo de baixa latência: Ultra
        @{ Name = 'Ultra Low Latency - Enabled'; Id = 0x10835000; Value = 1 }
        @{ Name = 'Maximum Pre-Rendered Frames'; Id = 0x007BA09E; Value = 1 }
        @{ Name = 'Texture Filtering - Quality'; Id = 0x00CE2691; Value = 20 }   # Alto desempenho
        @{ Name = 'Shader Cache - Cache Size'; Id = 0x00AC8497; Value = 0xFFFFFFFF }  # Cache de shaders ilimitado
    )
}

function Set-AstraNvidiaLatency {
    param([switch]$Restore)
    $exe = Install-AstraNpi
    $dir = Split-Path -Parent $exe
    if (-not $Restore) {
        Write-AstraLog 'NVIDIA: salvando um backup das suas configurações personalizadas...'
        try { Start-Process -FilePath $exe -ArgumentList '-exportCustomized' -WorkingDirectory $dir -Wait -WindowStyle Hidden } catch { }
    }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('<?xml version="1.0" encoding="utf-16"?><ArrayOfProfile><Profile><ProfileName>Base Profile</ProfileName><Executeables /><Settings>')
    foreach ($s in (Get-AstraNvidiaSettings -Default:$Restore)) {
        [void]$sb.Append("<ProfileSetting><SettingNameInfo>$($s.Name)</SettingNameInfo><SettingID>$([uint32]$s.Id)</SettingID><SettingValue>$([uint32]$s.Value)</SettingValue><ValueType>Dword</ValueType></ProfileSetting>")
    }
    [void]$sb.Append('</Settings></Profile></ArrayOfProfile>')
    $nip = Join-Path $dir $(if ($Restore) { 'astra-padrao.nip' } else { 'astra-baixa-latencia.nip' })
    [IO.File]::WriteAllText($nip, $sb.ToString(), [Text.Encoding]::Unicode)
    Write-AstraLog "NVIDIA: aplicando $(if ($Restore) { 'os valores padrão' } else { 'o perfil de baixa latência' }) no perfil global..."
    $p = Start-Process -FilePath $exe -ArgumentList "-silentImport `"$nip`"" -WorkingDirectory $dir -Wait -PassThru -WindowStyle Hidden
    $state = Join-Path (Get-AstraDataPath) 'nvidia-latency.json'
    if ($Restore) { Remove-Item -LiteralPath $state -Force -ErrorAction SilentlyContinue }
    else { (@{ Applied = (Get-Date).ToString('dd/MM/yyyy HH:mm') } | ConvertTo-Json) | Set-Content -LiteralPath $state -Encoding UTF8 }
    Write-AstraLog "NVIDIA: concluído (código $($p.ExitCode))." 'OK'
    return $true
}

function Test-AstraNvidiaLatency { return (Test-Path -LiteralPath (Join-Path (Get-AstraDataPath) 'nvidia-latency.json')) }

# ---------- Checagem completa ----------
function Get-AstraGameCheck {
    Write-AstraLog 'Checagem para jogos: lendo memória, monitores, placa de vídeo e latência...'
    $cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $gpuNames = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) $($_.AdapterCompatibility)" })
    $r = @{
        Ram = (Get-AstraRamInfo)
        Displays = @(Get-AstraDisplays)
        Gpu = @(Get-AstraGpuLink)
        Msi = @(Get-AstraMsiDevices)
        Nvidia = [bool](@($gpuNames | Where-Object { $_ -match 'NVIDIA' }).Count)
        NvidiaApplied = (Test-AstraNvidiaLatency)
        Cpu = [string]$cpu.Name
        Bios = (Get-AstraBiosInfo)
        Pagefile = (Get-AstraPagefileInfo)
        Disk = (Get-AstraOptimizeInfo)
        Vbs = (Get-AstraVbsState)
        Net = $(try { $nt = Get-AstraNetGamingTweak; @{ Count = @($nt.registry).Count; On = ((@($nt.registry).Count -gt 0) -and (Test-AstraTweak -Tweak $nt)); Adapters = @($nt.Adapters) } } catch { $null })
        Audio = $(try { $at = Get-AstraAudioTweak; @{ Devices = @(Get-AstraAudioDevices); Pending = @($at.registry).Count } } catch { $null })
        GpuCount = @($gpuNames).Count
        Launchers = $(try { Get-AstraLauncherInfo } catch { $null })
        AntiCheat = $(try { Get-AstraAntiCheatState } catch { $null })
        InGame = $(try { Get-AstraInGameInfo } catch { $null })
        Board = $(try { $b = Get-CimInstance Win32_BaseBoard -ErrorAction Stop | Select-Object -First 1; "$($b.Manufacturer) $($b.Product)".Trim() } catch { '' })
    }
    Write-AstraLog 'Checagem para jogos concluída.' 'OK'
    return $r
}

# ---------------- Prioridade fixa por jogo (Image File Execution Options) ----------------
# O próprio Windows aplica a prioridade sempre que o .exe abre; o Astra não precisa ficar aberto.
function Get-AstraIfeoRoot { return 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options' }

function Get-AstraPriorityNames { return @{ 3 = 'Alta'; 6 = 'Acima do normal'; 2 = 'Normal'; 5 = 'Abaixo do normal'; 1 = 'Baixa' } }

function Get-AstraGamePriorities {
    $root = Get-AstraIfeoRoot
    $names = Get-AstraPriorityNames
    $out = @()
    $state = @{}
    $sp = Join-Path (Get-AstraDataPath) 'game-priority.json'
    if (Test-Path -LiteralPath $sp) { try { (Get-Content -LiteralPath $sp -Raw -Encoding UTF8 | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $state[$_.Name.ToLower()] = $_.Value } } catch { } }
    foreach ($k in @(Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
        $po = Join-Path $k.PSPath 'PerfOptions'
        $v = $null
        try { $v = (Get-ItemProperty -LiteralPath $po -ErrorAction Stop).CpuPriorityClass } catch { continue }
        if ($null -eq $v) { continue }
        $exe = $k.PSChildName
        $s = $state[$exe.ToLower()]
        $out += [pscustomobject]@{ Exe = $exe; Level = [int]$v; LevelName = $(if ($names.ContainsKey([int]$v)) { $names[[int]$v] } else { "Valor $v" }); Path = $(if ($s) { [string]$s.path } else { '' }); ByAstra = [bool]$s; Extras = [bool]($s -and $s.extras) }
    }
    return @($out | Sort-Object Exe)
}

function Save-AstraGamePriorityState {
    param([hashtable]$State)
    $sp = Join-Path (Get-AstraDataPath) 'game-priority.json'
    $State | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $sp -Encoding UTF8
}

function Get-AstraGamePriorityState {
    $h = @{}
    $sp = Join-Path (Get-AstraDataPath) 'game-priority.json'
    if (Test-Path -LiteralPath $sp) { try { (Get-Content -LiteralPath $sp -Raw -Encoding UTF8 | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $h[$_.Name] = @{ path = [string]$_.Value.path; hadKey = [bool]$_.Value.hadKey; hadPerf = [bool]$_.Value.hadPerf; prev = $_.Value.prev; extras = [bool]$_.Value.extras; gpuPrev = $_.Value.gpuPrev; fsoPrev = $_.Value.fsoPrev } } } catch { } }
    return $h
}

function Set-AstraGamePriority {
    param([string]$ExePath, [int]$Level = 3)
    $exe = [System.IO.Path]::GetFileName($ExePath)
    if (-not $exe -or $exe -notmatch '\.exe$') { throw 'Escolha um arquivo .exe.' }
    $protected = 'explorer.exe', 'svchost.exe', 'csrss.exe', 'winlogon.exe', 'lsass.exe', 'services.exe', 'dwm.exe', 'smss.exe', 'wininit.exe', 'powershell.exe', 'cmd.exe', 'conhost.exe', 'audiodg.exe'
    if ($protected -contains $exe.ToLower()) { throw "$exe é um programa do Windows e não deve ter a prioridade mudada." }
    $key = Join-Path (Get-AstraIfeoRoot) $exe
    $po = Join-Path $key 'PerfOptions'
    $st = Get-AstraGamePriorityState
    $id = $exe.ToLower()
    if (-not $st.ContainsKey($id)) {
        $prev = $null
        try { $prev = (Get-ItemProperty -LiteralPath $po -ErrorAction Stop).CpuPriorityClass } catch { }
        $st[$id] = @{ path = $ExePath; hadKey = (Test-Path -LiteralPath $key); hadPerf = (Test-Path -LiteralPath $po); prev = $prev }
    } else { $st[$id].path = $ExePath }
    if (-not (Test-Path -LiteralPath $po)) { [void](New-Item -Path $po -Force) }
    Set-ItemProperty -LiteralPath $po -Name 'CpuPriorityClass' -Value $Level -Type DWord
    # GPU de alto desempenho e sem "otimizações de tela cheia" para este .exe (só quando há caminho completo)
    if ($ExePath -match '^[A-Za-z]:\\' -and -not $st[$id].extras) {
        $gp = Get-AstraRegValue -Path 'HKCU\Software\Microsoft\DirectX\UserGpuPreferences' -Name $ExePath
        $fo = Get-AstraRegValue -Path 'HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers' -Name $ExePath
        $st[$id].gpuPrev = $(if ($gp.Exists) { [string]$gp.Value } else { $null })
        $st[$id].fsoPrev = $(if ($fo.Exists) { [string]$fo.Value } else { $null })
        Set-AstraRegValue -Path 'HKCU\Software\Microsoft\DirectX\UserGpuPreferences' -Name $ExePath -Type String -Value 'GpuPreference=2;'
        $flags = if ($fo.Exists -and [string]$fo.Value) { [string]$fo.Value } else { '~' }
        if ($flags -notmatch 'DISABLEDXMAXIMIZEDWINDOWEDMODE') { $flags = ($flags.Trim() + ' DISABLEDXMAXIMIZEDWINDOWEDMODE').Trim() }
        if (-not $flags.StartsWith('~')) { $flags = '~ ' + $flags }
        Set-AstraRegValue -Path 'HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers' -Name $ExePath -Type String -Value $flags
        $st[$id].extras = $true
    }
    Save-AstraGamePriorityState $st
    Write-AstraLog "Prioridade $((Get-AstraPriorityNames)[$Level]) fixada para $exe. Vale a partir da próxima vez que o jogo abrir." 'OK'
}

function Remove-AstraGamePriority {
    param([string]$Exe)
    $key = Join-Path (Get-AstraIfeoRoot) $Exe
    $po = Join-Path $key 'PerfOptions'
    $st = Get-AstraGamePriorityState
    $id = $Exe.ToLower()
    $s = $st[$id]
    if ($s -and $null -ne $s.prev) {
        Set-ItemProperty -LiteralPath $po -Name 'CpuPriorityClass' -Value ([int]$s.prev) -Type DWord
    } else {
        Remove-ItemProperty -LiteralPath $po -Name 'CpuPriorityClass' -ErrorAction SilentlyContinue
        if ($s -and -not $s.hadPerf) {
            $left = @((Get-Item -LiteralPath $po -ErrorAction SilentlyContinue).Property)
            if ($left.Count -eq 0) { Remove-Item -LiteralPath $po -Force -ErrorAction SilentlyContinue }
        }
        if ($s -and -not $s.hadKey) {
            $k = Get-Item -LiteralPath $key -ErrorAction SilentlyContinue
            if ($k -and $k.SubKeyCount -eq 0 -and @($k.Property).Count -eq 0) { Remove-Item -LiteralPath $key -Force -ErrorAction SilentlyContinue }
        }
    }
    if ($s -and $s.extras -and $s.path) {
        foreach ($x in @(@('HKCU\Software\Microsoft\DirectX\UserGpuPreferences', $s.gpuPrev), @('HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers', $s.fsoPrev))) {
            if ($null -ne $x[1]) { Set-AstraRegValue -Path $x[0] -Name $s.path -Type String -Value ([string]$x[1]) } else { Remove-AstraRegValue -Path $x[0] -Name $s.path }
        }
    }
    if ($st.ContainsKey($id)) { $st.Remove($id); Save-AstraGamePriorityState $st }
    Write-AstraLog "Prioridade fixa removida de $Exe." 'OK'
}

function Get-AstraSteamCommon {
    $dirs = @()
    try {
        $sp = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath
        if ($sp) {
            $sp = $sp -replace '/', '\'
            $dirs += Join-Path $sp 'steamapps\common'
            $vdf = Join-Path $sp 'steamapps\libraryfolders.vdf'
            if (Test-Path -LiteralPath $vdf) {
                foreach ($m in [regex]::Matches((Get-Content -LiteralPath $vdf -Raw), '"path"\s+"([^"]+)"')) { $dirs += Join-Path ($m.Groups[1].Value -replace '\\\\', '\') 'steamapps\common' }
            }
        }
    } catch { }
    $dirs += 'C:\Program Files\Epic Games', 'C:\Riot Games', 'C:\Program Files (x86)\Steam\steamapps\common'
    return @($dirs | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -Unique)
}
