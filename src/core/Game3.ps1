# Astra Cleaner Optimizations - v1.6: Discord/Steam, dispositivos sem uso, configs dentro dos jogos e "tudo pronto para jogar"

# ---------------- Discord e Steam ----------------
function Get-AstraDiscordSettingsFiles {
    return @('discord', 'discordptb', 'discordcanary' | ForEach-Object { Join-Path $env:APPDATA "$_\settings.json" } | Where-Object { Test-Path -LiteralPath $_ })
}

function Get-AstraLauncherInfo {
    $files = @(Get-AstraDiscordSettingsFiles)
    $hw = $null
    foreach ($f in $files) {
        try { $j = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json; $v = $j.enableHardwareAcceleration; $hw = if ($null -eq $v) { $true } else { [bool]$v }; break } catch { }
    }
    $steam = $null
    try { $steam = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamExe } catch { }
    return [pscustomobject]@{ Discord = ($files.Count -gt 0); DiscordHw = $hw; Steam = [bool]$steam }
}

function Set-AstraDiscordHw {
    param([bool]$Enabled)
    $procs = @(Get-Process -Name 'Discord', 'DiscordPTB', 'DiscordCanary' -ErrorAction SilentlyContinue)
    if ($procs.Count) { Write-AstraLog 'Fechando o Discord para mudar a configuração (ele salva por cima se estiver aberto)...'; $procs | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep -Seconds 2 }
    $n = 0
    foreach ($f in @(Get-AstraDiscordSettingsFiles)) {
        try {
            $bak = Join-Path (Get-AstraDataPath) ("discord-" + (Split-Path -Leaf (Split-Path -Parent $f)) + '-settings.bak.json')
            if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $f -Destination $bak -Force }
            $j = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($j.PSObject.Properties['enableHardwareAcceleration']) { $j.enableHardwareAcceleration = $Enabled } else { $j | Add-Member -NotePropertyName 'enableHardwareAcceleration' -NotePropertyValue $Enabled }
            [IO.File]::WriteAllText($f, ($j | ConvertTo-Json -Depth 30), (New-Object Text.UTF8Encoding($false)))
            $n++
        } catch { Write-AstraLog "  Discord ($f): $($_.Exception.Message)" 'ERRO' }
    }
    Write-AstraLog "Discord: aceleração de hardware $(if ($Enabled) { 'religada' } else { 'desligada' }) ($n instalação(ões)). Abra o Discord de novo." 'OK'
    return ($n -gt 0)
}

# ---------------- Dispositivos sem uso ----------------
function Get-AstraDisabledDevicesPath { return (Join-Path (Get-AstraDataPath) 'disabled-devices.json') }

function Get-AstraDisabledByAstra {
    $p = Get-AstraDisabledDevicesPath
    if (-not (Test-Path -LiteralPath $p)) { return @() }
    try { return @(Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json | Where-Object { $_ }) } catch { return @() }
}

function Get-AstraIdleDevices {
    $out = @()
    $upNet = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' } | ForEach-Object { [string]$_.PnPDeviceID })
    foreach ($d in @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'OK' })) {
        $n = [string]$d.FriendlyName; $c = [string]$d.Class; $id = [string]$d.InstanceId
        $why = $null; $rec = $false
        if ($c -eq 'MEDIA' -and $n -match 'NVIDIA High Definition Audio|AMD High Definition Audio|Intel\(R\) Display Audio|HD Audio Driver for Display') { $why = 'Som pela saída HDMI/DisplayPort da placa de vídeo. Só desligue se o som NÃO sai pelos alto-falantes do monitor ou da TV.' }
        elseif ($n -match 'NVIDIA Virtual Audio Device|Steam Streaming (Microphone|Speakers)') { $why = 'Áudio virtual do ShadowPlay/Steam Remote Play. Só é usado para gravar ou transmitir.'; $rec = $true }
        elseif ($c -eq 'Ports' -and $n -match '\(COM\d+\)|\(LPT\d+\)') { $why = 'Porta serial/paralela antiga. Quase nenhum PC atual usa.'; $rec = $true }
        elseif ($n -match 'Microsoft Kernel Debug Network Adapter|Wi-Fi Direct Virtual Adapter') { $why = 'Adaptador de rede virtual que fica parado.'; $rec = $true }
        elseif ($c -eq 'Net' -and $id -match '^(PCI|USB)\\' -and $upNet -notcontains $id -and $n -notmatch 'Bluetooth|Virtual|VPN|TAP|Hyper-V') { $why = 'Placa de rede que não está conectada agora (ex.: Wi-Fi quando você usa cabo). Desligue só se não usa.' }
        elseif ($n -match 'Remote Desktop Device Redirector') { $why = 'Usado só por Área de Trabalho Remota.' }
        if ($why) { $out += [pscustomobject]@{ InstanceId = $id; Name = $n; Class = $c; Why = $why; Rec = $rec } }
    }
    return $out
}

function Disable-AstraDevices {
    param([string[]]$Ids)
    $saved = @(Get-AstraDisabledByAstra)
    $ok = 0
    foreach ($i in $Ids) {
        $d = Get-PnpDevice -InstanceId $i -ErrorAction SilentlyContinue
        if (-not $d) { continue }
        try { Disable-PnpDevice -InstanceId $i -Confirm:$false -ErrorAction Stop; $ok++; $saved += [pscustomobject]@{ InstanceId = $i; Name = [string]$d.FriendlyName }; Write-AstraLog "  Desligado: $($d.FriendlyName)" 'OK' } catch { Write-AstraLog "  $($d.FriendlyName): $($_.Exception.Message)" 'ERRO' }
    }
    $saved = @($saved | Sort-Object InstanceId -Unique)
    [IO.File]::WriteAllText((Get-AstraDisabledDevicesPath), (ConvertTo-Json -InputObject @($saved) -Depth 4), (New-Object Text.UTF8Encoding($false)))
    return @{ Ok = $ok }
}

function Enable-AstraDevices {
    $saved = @(Get-AstraDisabledByAstra)
    $ok = 0
    foreach ($s in $saved) { try { Enable-PnpDevice -InstanceId $s.InstanceId -Confirm:$false -ErrorAction Stop; $ok++; Write-AstraLog "  Religado: $($s.Name)" 'OK' } catch { Write-AstraLog "  $($s.Name): $($_.Exception.Message)" 'AVISO' } }
    Remove-Item -LiteralPath (Get-AstraDisabledDevicesPath) -Force -ErrorAction SilentlyContinue
    return @{ Ok = $ok }
}

# ---------------- Configurações dentro dos jogos ----------------
function Get-AstraFortniteIni { return (Join-Path $env:LOCALAPPDATA 'FortniteGame\Saved\Config\WindowsClient\GameUserSettings.ini') }

function Get-AstraInGameInfo {
    $steam = @(Get-AstraSteamCommon)
    $cs2 = $steam | ForEach-Object { Join-Path $_ 'Counter-Strike Global Offensive\game\bin\win64\cs2.exe' } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    $fn = Get-AstraFortniteIni
    $fnPerf = $false
    if (Test-Path -LiteralPath $fn) { $t = Get-Content -LiteralPath $fn -Raw -ErrorAction SilentlyContinue; $fnPerf = $t -match '(?m)^PreferredFeatureLevel=es31' }
    $riot = @('C:\Riot Games', 'D:\Riot Games', 'E:\Riot Games')
    return [pscustomobject]@{
        Cs2 = [bool]$cs2
        Fortnite = (Test-Path -LiteralPath $fn); FortnitePerf = $fnPerf; FortniteBackup = (Test-Path -LiteralPath (Join-Path (Get-AstraDataPath) 'fortnite-GameUserSettings.bak.ini'))
        Valorant = [bool](($riot | ForEach-Object { Join-Path $_ 'VALORANT' } | Where-Object { Test-Path -LiteralPath $_ }) -or (Test-Path -LiteralPath (Join-Path $env:LOCALAPPDATA 'VALORANT')))
        Lol = [bool]($riot | ForEach-Object { Join-Path $_ 'League of Legends' } | Where-Object { Test-Path -LiteralPath $_ })
    }
}

function Set-AstraIniValue {
    param([string[]]$Lines, [string]$Section, [string]$Key, [string]$Value)
    $list = New-Object System.Collections.Generic.List[string]
    $Lines | ForEach-Object { $list.Add($_) }
    $sec = -1
    for ($i = 0; $i -lt $list.Count; $i++) { if ($list[$i].Trim() -eq "[$Section]") { $sec = $i; break } }
    if ($sec -lt 0) { if ($list.Count -and $list[$list.Count - 1].Trim()) { $list.Add('') }; $list.Add("[$Section]"); $list.Add("$Key=$Value"); return $list.ToArray() }
    $end = $list.Count
    for ($i = $sec + 1; $i -lt $list.Count; $i++) { if ($list[$i].TrimStart().StartsWith('[')) { $end = $i; break } }
    for ($i = $sec + 1; $i -lt $end; $i++) { if ($list[$i] -match "^\s*$([regex]::Escape($Key))\s*=") { $list[$i] = "$Key=$Value"; return $list.ToArray() } }
    $list.Insert($end, "$Key=$Value")
    return $list.ToArray()
}

function Set-AstraFortnitePerf {
    param([switch]$Restore)
    if (Get-Process -Name 'FortniteClient-Win64-Shipping' -ErrorAction SilentlyContinue) { throw 'Feche o Fortnite antes.' }
    $ini = Get-AstraFortniteIni
    $bak = Join-Path (Get-AstraDataPath) 'fortnite-GameUserSettings.bak.ini'
    if ($Restore) {
        if (-not (Test-Path -LiteralPath $bak)) { throw 'Não há backup do Fortnite.' }
        Copy-Item -LiteralPath $bak -Destination $ini -Force; Remove-Item -LiteralPath $bak -Force
        Write-AstraLog 'Fortnite: configurações originais restauradas.' 'OK'; return $true
    }
    if (-not (Test-Path -LiteralPath $ini)) { throw 'Abra o Fortnite uma vez antes, para ele criar o arquivo de configuração.' }
    if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $ini -Destination $bak -Force }
    $lines = @(Get-Content -LiteralPath $ini -Encoding UTF8)
    $lines = Set-AstraIniValue $lines 'D3DRHIPreference' 'PreferredRHI' 'dx11'
    $lines = Set-AstraIniValue $lines 'D3DRHIPreference' 'PreferredFeatureLevel' 'es31'
    $lines = Set-AstraIniValue $lines '/Script/FortniteGame.FortGameUserSettings' 'bUseVSync' 'False'
    $lines = Set-AstraIniValue $lines '/Script/FortniteGame.FortGameUserSettings' 'bMotionBlur' 'False'
    $lines = Set-AstraIniValue $lines '/Script/FortniteGame.FortGameUserSettings' 'bShowGrass' 'False'
    [IO.File]::WriteAllLines($ini, $lines, (New-Object Text.UTF8Encoding($false)))
    Write-AstraLog 'Fortnite: modo Desempenho ligado, V-Sync, desfoque de movimento e grama desligados. Backup salvo.' 'OK'
    return $true
}

# ---------------- Deixar tudo pronto para jogar ----------------
function Invoke-AstraGameAll {
    param([string[]]$Ids, [bool]$Net, [bool]$Audio, [bool]$Disk, [string]$Pagefile, [bool]$Nvidia, [object[]]$Msi, [object[]]$Hz)
    $done = New-Object System.Collections.Generic.List[string]
    Write-AstraLog 'Tudo pronto para jogar: criando ponto de restauração...'
    [void](New-AstraRestorePoint -Description 'Astra Cleaner - antes do Tudo pronto para jogar')
    foreach ($h in @($Hz | Where-Object { $_ })) { try { [void](Set-AstraDisplayHz -Device $h.Device -Hz ([int]$h.MaxHz)); $done.Add("Monitor em $($h.MaxHz) Hz") } catch { } }
    $n = 0
    foreach ($id in @($Ids | Where-Object { $_ })) {
        $t = $AstraTweaks | Where-Object { $_.id -eq $id } | Select-Object -First 1
        if ($t) { try { if (Invoke-AstraTweak -Tweak $t) { $n++ } } catch { Write-AstraLog "$($t.name): $($_.Exception.Message)" 'ERRO' } }
    }
    if ($n) { $done.Add("$n ajuste(s) do Windows para jogos") }
    if ($Net) { try { if (Invoke-AstraTweak -Tweak (Get-AstraNetGamingTweak)) { $done.Add('Rede para jogos') } } catch { } }
    if ($Audio) { try { if (Invoke-AstraAudioTweak) { $done.Add('Áudio em 48 kHz e sem aprimoramentos') } } catch { } }
    if ($Disk) { try { [void](Repair-AstraOptimize); $done.Add('TRIM e otimização de discos') } catch { } }
    if ($Pagefile) { try { if (Invoke-AstraTweak -Tweak (Get-AstraPagefileTweak -Drive $Pagefile)) { $done.Add("Arquivo de paginação no $Pagefile") } } catch { } }
    if ($Nvidia) { try { [void](Set-AstraNvidiaLatency); $done.Add('Perfil NVIDIA de baixa latência') } catch { Write-AstraLog "NVIDIA: $($_.Exception.Message)" 'ERRO' } }
    if (@($Msi | Where-Object { $_ }).Count) { $m = Enable-AstraMsi -Devices @($Msi | Where-Object { $_ }); if ($m.Ok) { $done.Add("Modo MSI em $($m.Ok) dispositivo(s)") } }
    # Faxina final: temporários (programas e Windows) e RAM em espera
    $freed = [int64]0
    foreach ($c in @(Get-AstraCleanupTargets | Where-Object { $_.Id -in 'user-temp', 'win-temp' })) {
        try { $freed += [int64](Invoke-AstraCleanupTarget -Target $c) } catch { }
    }
    if ($freed -gt 0) { Add-AstraFreed -Bytes $freed; $done.Add("Temporários limpos ($(Format-AstraSize $freed))") }
    try { $r = Clear-AstraStandbyMemory; $done.Add("RAM em espera liberada ($(Format-AstraSize $r.Freed))") } catch { }
    Write-AstraLog "Tudo pronto para jogar: $($done.Count) grupo(s) aplicado(s)." 'OK'
    return @{ Done = $done.ToArray(); Check = (Get-AstraGameCheck) }
}

# ---------------- Modo compatível com anti-cheat ----------------
# Vanguard (Valorant/LoL) e FACEIT podem exigir TPM 2.0, Secure Boot, VBS/Integridade de memória e IOMMU.
function Get-AstraAntiCheatMode {
    $p = Join-Path (Get-AstraDataPath) 'anticheat.json'
    if (-not (Test-Path -LiteralPath $p)) { return $false }
    try { return [bool](Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json).on } catch { return $false }
}

function Set-AstraAntiCheatMode {
    param([bool]$On)
    (@{ on = $On } | ConvertTo-Json) | Set-Content -LiteralPath (Join-Path (Get-AstraDataPath) 'anticheat.json') -Encoding UTF8
}

function Get-AstraAntiCheatState {
    $tpm = $null
    try { $t = Get-Tpm -ErrorAction Stop; $tpm = [bool]($t.TpmPresent -and $t.TpmReady) } catch {
        try { $w = Get-CimInstance -Namespace 'root\cimv2\Security\MicrosoftTpm' -ClassName Win32_Tpm -ErrorAction Stop; $tpm = [bool]$w.IsEnabled_InitialValue } catch { }
    }
    $tpmVer = ''
    try { $w = Get-CimInstance -Namespace 'root\cimv2\Security\MicrosoftTpm' -ClassName Win32_Tpm -ErrorAction Stop; $tpmVer = ([string]$w.SpecVersion -split ',')[0].Trim() } catch { }
    $sb = $null
    try { $sb = [bool](Confirm-SecureBootUEFI -ErrorAction Stop) } catch { $sb = $null }
    $vbs = $false; $hvci = $false; $dma = $false
    try {
        $g = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction Stop
        $vbs = ([int]$g.VirtualizationBasedSecurityStatus -eq 2)
        $hvci = (@($g.SecurityServicesRunning) -contains 2)
        $dma = (@($g.AvailableSecurityProperties) -contains 3)
    } catch { }
    $virt = $null
    try {
        $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
        if ($cs.HypervisorPresent) { $virt = $true } else { $virt = [bool](Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).VirtualizationFirmwareEnabled }
    } catch { }
    $applied = @((Get-AstraState).applied | Where-Object { $_.id -in @($AstraTweaks | Where-Object { $_.anticheat } | ForEach-Object { $_.id }) } | ForEach-Object { $_.id })
    $os = [Environment]::OSVersion.Version
    return [pscustomobject]@{ On = (Get-AstraAntiCheatMode); Tpm = $tpm; TpmVer = $tpmVer; SecureBoot = $sb; Virt = $virt; Vbs = $vbs; Hvci = $hvci; Iommu = $dma; Conflicts = $applied; Win11 = ($os.Build -ge 22000) }
}

# Ligar a Integridade de Memória (HVCI) pelo Astra, com desfazer no histórico
function Get-AstraHvciTweak {
    return [pscustomobject]@{ id = 'compat-hvci'; name = 'Ligar a Integridade de Memória (VBS/HVCI) para anti-cheat'; category = 'Cuidado'; reboot = $true; registry = @(
            [pscustomobject]@{ path = 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard'; name = 'EnableVirtualizationBasedSecurity'; type = 'DWord'; value = 1 }
            [pscustomobject]@{ path = 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard'; name = 'RequirePlatformSecurityFeatures'; type = 'DWord'; value = 1 }
            [pscustomobject]@{ path = 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'; name = 'Enabled'; type = 'DWord'; value = 1 }
        ) }
}

function Set-AstraHvci {
    param([bool]$On)
    $applied = @((Get-AstraState).applied | ForEach-Object { $_.id })
    if ($On) {
        if ($applied -contains 'vbs-off') { Write-AstraLog 'Desfazendo o "Desativar Integridade de Memória" aplicado antes...'; [void](Undo-AstraTweak -Id 'vbs-off') }
        else { [void](Invoke-AstraTweak -Tweak (Get-AstraHvciTweak)) }
        Write-AstraLog 'Integridade de Memória vai ligar depois de reiniciar o PC.' 'OK'
    } else {
        if ($applied -contains 'compat-hvci') { [void](Undo-AstraTweak -Id 'compat-hvci') }
        else { $t = $AstraTweaks | Where-Object { $_.id -eq 'vbs-off' } | Select-Object -First 1; if ($t) { [void](Invoke-AstraTweak -Tweak $t) } }
        Write-AstraLog 'Integridade de Memória vai desligar depois de reiniciar o PC.' 'OK'
    }
    return (Get-AstraAntiCheatState)
}
