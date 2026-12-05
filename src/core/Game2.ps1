# Astra Cleaner Optimizations - v1.5: mais ajustes de jogo (rede, USB, áudio, BIOS, paginação, TRIM, drivers antigos)

# ---------------- Rede para jogos ----------------
function Get-AstraNetClassKey {
    param([string]$Guid)
    $root = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}'
    foreach ($k in @(Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
        if ($k.PSChildName -notmatch '^\d{4}$') { continue }
        try { if ((Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction Stop).NetCfgInstanceId -eq $Guid) { return "HKLM\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}\$($k.PSChildName)" } } catch { }
    }
    return $null
}

function Get-AstraNetGamingTweak {
    $reg = @(); $names = @()
    $off = '*InterruptModeration', '*EEE', 'EEELinkAdvertisement', 'AdvancedEEE', 'EnableGreenEthernet', 'GigaLite', 'PowerSavingMode', 'AutoPowerSaveModeEnabled', 'ULPMode', '*SelectiveSuspend', 'ReduceSpeedOnPowerDown', 'EnableConnectedPowerGating', 'EnablePME'
    foreach ($a in @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })) {
        $g = [string]$a.InterfaceGuid
        $names += [string]$a.InterfaceDescription
        $ip = "HKLM\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$g"
        $reg += [pscustomobject]@{ path = $ip; name = 'TcpAckFrequency'; type = 'DWord'; value = 1 }
        $reg += [pscustomobject]@{ path = $ip; name = 'TCPNoDelay'; type = 'DWord'; value = 1 }
        $reg += [pscustomobject]@{ path = $ip; name = 'TcpDelAckTicks'; type = 'DWord'; value = 0 }
        $ck = Get-AstraNetClassKey $g
        if ($ck) {
            $reg += [pscustomobject]@{ path = $ck; name = 'PnPCapabilities'; type = 'DWord'; value = 24 }
            $props = @()
            try { $props = @((Get-Item -LiteralPath ("Registry::HKEY_LOCAL_MACHINE" + $ck.Substring(4))).Property) } catch { }
            foreach ($n in $off) { if ($props -contains $n) { $reg += [pscustomobject]@{ path = $ck; name = $n; type = 'String'; value = '0' } } }
        }
    }
    return [pscustomobject]@{ id = 'net-gaming'; name = 'Rede para jogos (Nagle, economia de energia e moderação de interrupção)'; category = 'Rede'; reboot = $true; registry = $reg; Adapters = $names }
}

# ---------------- Economia de energia do USB e PCIe ----------------
function Get-AstraPowerIndex {
    param([string]$Sub, [string]$Setting)
    $out = (& powercfg.exe /q SCHEME_CURRENT $Sub $Setting 2>$null) -join "`n"
    $m = [regex]::Matches($out, '0x([0-9a-fA-F]{8})\s*$', 'Multiline')
    if ($m.Count -lt 2) { return $null }
    return @{ AC = [Convert]::ToInt32($m[$m.Count - 2].Groups[1].Value, 16); DC = [Convert]::ToInt32($m[$m.Count - 1].Groups[1].Value, 16) }
}

function Set-AstraPowerIndex {
    param([string]$Sub, [string]$Setting, [int]$AC, [int]$DC)
    & powercfg.exe /setacvalueindex SCHEME_CURRENT $Sub $Setting $AC | Out-Null
    & powercfg.exe /setdcvalueindex SCHEME_CURRENT $Sub $Setting $DC | Out-Null
    & powercfg.exe /setactive SCHEME_CURRENT | Out-Null
}


function Get-AstraUsbPowerState {
    $devs = @()
    try {
        foreach ($d in @(Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction Stop)) {
            if ([string]$d.InstanceName -match '^(USB|HID)\\') { $devs += [pscustomobject]@{ Instance = [string]$d.InstanceName; Enable = [bool]$d.Enable } }
        }
    } catch { }
    return [pscustomobject]@{
        Devices = $devs
        Usb = (Get-AstraPowerIndex '2a737441-1930-4402-8d77-b2bebba308a3' '48e6b7a6-50f5-4782-a5d4-53bb8f07e226')
        Pcie = (Get-AstraPowerIndex '501a4d13-42af-4429-9fd1-a8218c268e20' 'ee12f906-d277-404b-b6da-e5fa1a576df5')
    }
}

function Set-AstraUsbPower {
    param([bool]$Off, $Saved = $null)
    $want = @{}
    if ($Saved) { foreach ($d in @($Saved.Devices)) { $want[[string]$d.Instance] = [bool]$d.Enable } }
    try {
        foreach ($d in @(Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction Stop)) {
            $n = [string]$d.InstanceName
            if ($n -notmatch '^(USB|HID)\\') { continue }
            $target = if ($Off) { $false } elseif ($want.ContainsKey($n)) { $want[$n] } else { continue }
            if ([bool]$d.Enable -ne $target) { try { Set-CimInstance -InputObject $d -Property @{ Enable = $target } -ErrorAction Stop } catch { } }
        }
    } catch { Write-AstraLog "  Energia dos dispositivos USB: $($_.Exception.Message)" 'AVISO' }
    if ($Off) {
        Set-AstraPowerIndex '2a737441-1930-4402-8d77-b2bebba308a3' '48e6b7a6-50f5-4782-a5d4-53bb8f07e226' 0 0
        Set-AstraPowerIndex '501a4d13-42af-4429-9fd1-a8218c268e20' 'ee12f906-d277-404b-b6da-e5fa1a576df5' 0 0
    } elseif ($Saved) {
        if ($Saved.Usb) { Set-AstraPowerIndex '2a737441-1930-4402-8d77-b2bebba308a3' '48e6b7a6-50f5-4782-a5d4-53bb8f07e226' ([int]$Saved.Usb.AC) ([int]$Saved.Usb.DC) }
        if ($Saved.Pcie) { Set-AstraPowerIndex '501a4d13-42af-4429-9fd1-a8218c268e20' 'ee12f906-d277-404b-b6da-e5fa1a576df5' ([int]$Saved.Pcie.AC) ([int]$Saved.Pcie.DC) }
    }
}

function Test-AstraUsbPowerOff {
    $s = Get-AstraUsbPowerState
    if ($s.Usb -and $s.Usb.AC -ne 0) { return $false }
    if ($s.Pcie -and $s.Pcie.AC -ne 0) { return $false }
    return $true
}

# ---------------- Áudio ----------------
function Get-AstraAudioDevices {
    $root = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render'
    $out = @()
    foreach ($k in @(Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
        $st = $null
        try { $st = (Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction Stop).DeviceState } catch { }
        if ($st -ne 1) { continue }
        $id = $k.PSChildName
        $pp = "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render\$id\Properties"
        $fx = "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render\$id\FxProperties"
        $name = ''
        try { $p = Get-ItemProperty -LiteralPath "$($k.PSPath)\Properties" -ErrorAction Stop; $name = "$($p.'{a45c254e-df1c-4efd-8020-67d146a850e0},2') ($($p.'{b3f8fa53-0004-438e-9003-51a46e139bfc},6'))" } catch { }
        $fmt = Get-AstraRegValue -Path $pp -Name '{f19f064d-082c-4e27-bc73-6882a1bb8e4c},0'
        $rate = 0; $bytes = $null
        if ($fmt.Exists -and $fmt.Value) {
            $bytes = [Convert]::FromBase64String([string]$fmt.Value)
            if ($bytes.Length -ge 24 -and $bytes[0] -eq 0x41) { $rate = [BitConverter]::ToInt32($bytes, 12) }
        }
        $enh = Get-AstraRegValue -Path $fx -Name '{1da5d803-d492-4edd-8c23-e0c0ffee7f0e},5'
        $hasFx = Test-Path -LiteralPath ("Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render\$id\FxProperties")
        $out += [pscustomobject]@{ Id = $id; Name = $name.Trim(' ()'); Rate = $rate; FormatB64 = $(if ($bytes) { [string]$fmt.Value } else { $null }); PropsPath = $pp; FxPath = $fx; HasFx = $hasFx; EnhOff = ($enh.Exists -and [int]$enh.Value -eq 1) }
    }
    return $out
}

function Get-AstraAudioTweak {
    $reg = @()
    foreach ($d in @(Get-AstraAudioDevices)) {
        if ($d.HasFx) { $reg += [pscustomobject]@{ path = $d.FxPath; name = '{1da5d803-d492-4edd-8c23-e0c0ffee7f0e},5'; type = 'DWord'; value = 1 } }
        if ($d.FormatB64 -and $d.Rate -gt 0 -and $d.Rate -ne 48000) {
            $b = [Convert]::FromBase64String($d.FormatB64)
            $align = [BitConverter]::ToInt16($b, 20)
            [BitConverter]::GetBytes([int32]48000).CopyTo($b, 12)
            [BitConverter]::GetBytes([int32](48000 * $align)).CopyTo($b, 16)
            $reg += [pscustomobject]@{ path = $d.PropsPath; name = '{f19f064d-082c-4e27-bc73-6882a1bb8e4c},0'; type = 'Binary'; value = [Convert]::ToBase64String($b) }
        }
    }
    return [pscustomobject]@{ id = 'audio-latency'; name = 'Áudio: sem aprimoramentos e em 48 kHz'; category = 'Jogos'; reboot = $false; registry = $reg }
}

function Invoke-AstraAudioTweak {
    $t = Get-AstraAudioTweak
    if (@($t.registry).Count -eq 0) { Write-AstraLog 'Áudio: nada para mudar.' 'OK'; return $true }
    $ok = Invoke-AstraTweak -Tweak $t
    Write-AstraLog 'Reiniciando o serviço de áudio para aplicar...'
    try { Restart-Service -Name Audiosrv -Force -ErrorAction Stop } catch { Write-AstraLog "  Não reiniciou o áudio: $($_.Exception.Message). Reinicie o PC." 'AVISO' }
    return $ok
}

# ---------------- BIOS ----------------
function Get-AstraBiosInfo {
    $b = Get-CimInstance Win32_BIOS -ErrorAction SilentlyContinue | Select-Object -First 1
    $m = Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue | Select-Object -First 1
    $date = $null
    try { $date = [datetime]$b.ReleaseDate } catch { }
    $man = [string]$m.Manufacturer; $prod = ([string]$m.Product).Trim()
    $q = [uri]::EscapeDataString("$prod BIOS download")
    $url = "https://www.google.com/search?q=$q"
    $slug = ($prod -replace '\s*\(.*?\)', '' -replace '\s+', '-').Trim('-')
    if ($man -match 'ASUS') { $url = "https://www.asus.com/supportonly/$([uri]::EscapeDataString(($prod -replace '\s*\(.*?\)', '')))/helpdesk_bios/" }
    elseif ($man -match 'Micro-Star|MSI') { $url = "https://www.msi.com/Motherboard/$slug/support#bios" }
    elseif ($man -match 'Gigabyte') { $url = "https://www.gigabyte.com/Motherboard/$slug/support#support-dl-bios" }
    elseif ($man -match 'ASRock') { $url = "https://www.asrock.com/mb/$(if ((Get-CimInstance Win32_Processor | Select-Object -First 1).Manufacturer -match 'AMD') { 'AMD' } else { 'Intel' })/$([uri]::EscapeDataString($prod))/index.asp#BIOS" }
    $age = if ($date) { [int](((Get-Date) - $date).TotalDays / 30.4) } else { -1 }
    return [pscustomobject]@{ Version = [string]$b.SMBIOSBIOSVersion; Date = $date; AgeMonths = $age; Board = "$man $prod".Trim(); Url = $url }
}

# ---------------- Arquivo de paginação ----------------
function Get-AstraDriveMedia {
    $out = @{}
    foreach ($v in @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' })) {
        $l = "$($v.DriveLetter):"
        $media = 'Desconhecido'; $rank = 1
        try {
            $disk = Get-Partition -DriveLetter $v.DriveLetter -ErrorAction Stop | Get-Disk -ErrorAction Stop
            $pd = Get-PhysicalDisk -ErrorAction Stop | Where-Object { [string]$_.DeviceId -eq [string]$disk.Number } | Select-Object -First 1
            if ($pd) {
                if ([string]$pd.BusType -eq 'NVMe') { $media = 'SSD NVMe'; $rank = 4 }
                elseif ([string]$pd.MediaType -eq 'SSD') { $media = 'SSD'; $rank = 3 }
                elseif ([string]$pd.MediaType -eq 'HDD') { $media = 'HD'; $rank = 0 }
            }
        } catch { }
        $out[$l] = [pscustomobject]@{ Drive = $l; Media = $media; Rank = $rank; FreeGb = [math]::Round($v.SizeRemaining / 1GB, 1) }
    }
    return $out
}

function Get-AstraPagefileInfo {
    $mm = 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'
    $pf = @((Get-AstraRegValue -Path $mm -Name 'PagingFiles').Value | Where-Object { $_ })
    $media = Get-AstraDriveMedia
    $auto = ($pf -join ' ') -match '^\?:'
    $drives = @()
    foreach ($e in $pf) { if ($e -match '^([A-Za-z]:)') { $drives += $Matches[1].ToUpper() } }
    if ($auto) { $drives = @($env:SystemDrive.ToUpper()) }
    $best = $media.Values | Where-Object { $_.FreeGb -ge 20 } | Sort-Object @{ e = { $_.Rank }; Descending = $true }, @{ e = { if ($_.Drive -eq $env:SystemDrive.ToUpper()) { 0 } else { 1 } } } | Select-Object -First 1
    $curRank = ($drives | ForEach-Object { if ($media.ContainsKey($_)) { $media[$_].Rank } else { 1 } } | Measure-Object -Maximum).Maximum
    $status = if ($pf.Count -eq 0) { 'off' } elseif ($best -and $curRank -lt $best.Rank) { 'slow' } else { 'ok' }
    return [pscustomobject]@{ Entries = $pf; Auto = $auto; Drives = $drives; Media = @($drives | ForEach-Object { if ($media.ContainsKey($_)) { "$_ $($media[$_].Media)" } else { $_ } }); Best = $(if ($best) { $best.Drive } else { $env:SystemDrive }); BestMedia = $(if ($best) { $best.Media } else { '' }); Status = $status }
}

function Get-AstraPagefileTweak {
    param([string]$Drive)
    return [pscustomobject]@{ id = 'pagefile-ssd'; name = "Arquivo de paginação no $Drive (tamanho gerenciado pelo Windows)"; category = 'Desempenho'; reboot = $true
        registry = @([pscustomobject]@{ path = 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'; name = 'PagingFiles'; type = 'MultiString'; value = @("$Drive\pagefile.sys 0 0") }) }
}

# ---------------- TRIM e otimização de discos ----------------
function Get-AstraOptimizeInfo {
    $trim = $null
    try { $o = (& fsutil.exe behavior query DisableDeleteNotify 2>$null) -join ' '; if ($o -match 'NTFS\s+DisableDeleteNotify\s*=\s*(\d)') { $trim = ($Matches[1] -eq '0') } } catch { }
    $task = Get-AstraTaskState -TaskPath '\Microsoft\Windows\Defrag\' -TaskName 'ScheduledDefrag'
    $media = Get-AstraDriveMedia
    $unknown = @($media.Values | Where-Object { $_.Media -eq 'Desconhecido' } | ForEach-Object { $_.Drive })
    return [pscustomobject]@{ Trim = $trim; Task = $task; TaskOn = ($task -and $task -ne 'Disabled'); Drives = @($media.Values | Sort-Object Drive | ForEach-Object { "$($_.Drive) $($_.Media)" }); Unknown = $unknown; Ssd = @($media.Values | Where-Object { $_.Rank -ge 3 } | ForEach-Object { $_.Drive }) }
}

function Repair-AstraOptimize {
    $i = Get-AstraOptimizeInfo
    if ($i.Trim -ne $true) { Enable-AstraTrim }
    if (-not $i.TaskOn) { try { Enable-ScheduledTask -TaskPath '\Microsoft\Windows\Defrag\' -TaskName 'ScheduledDefrag' -ErrorAction Stop | Out-Null; Write-AstraLog 'Otimização semanal de discos religada (o Windows faz TRIM no SSD e desfragmenta só o HD).' 'OK' } catch { Write-AstraLog "Agendamento de otimização: $($_.Exception.Message)" 'ERRO' } }
    foreach ($d in @($i.Ssd)) {
        Write-AstraLog "Enviando TRIM para o SSD $d..."
        try { Optimize-Volume -DriveLetter $d.TrimEnd(':') -ReTrim -ErrorAction Stop; Write-AstraLog "TRIM concluído em $d." 'OK' } catch { Write-AstraLog "  $d`: $($_.Exception.Message)" 'AVISO' }
    }
    return $true
}

# ---------------- Drivers antigos ----------------
function Get-AstraOldDrivers {
    Write-AstraLog 'Drivers: listando os drivers guardados no Windows (pode levar até 1 minuto)...'
    $all = @(Get-WindowsDriver -Online -ErrorAction Stop)
    $groups = $all | Group-Object { "$([IO.Path]::GetFileName([string]$_.OriginalFileName).ToLower())|$([string]$_.ProviderName)" }
    $old = @()
    foreach ($g in $groups) {
        if ($g.Count -lt 2) { continue }
        $sorted = @($g.Group | Sort-Object @{ e = { try { [version]$_.Version } catch { [version]'0.0' } }; Descending = $true }, @{ e = { $_.Date }; Descending = $true })
        foreach ($d in $sorted[1..($sorted.Count - 1)]) {
            $folder = Split-Path -Parent ([string]$d.OriginalFileName)
            $size = 0
            try { $size = (Get-ChildItem -LiteralPath $folder -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum } catch { }
            $old += [pscustomobject]@{ Inf = [string]$d.Driver; Original = [IO.Path]::GetFileName([string]$d.OriginalFileName); Provider = [string]$d.ProviderName; Class = [string]$d.ClassName; Version = [string]$d.Version; Date = $(try { ([datetime]$d.Date).ToString('dd/MM/yyyy') } catch { '' }); Newest = [string]$sorted[0].Version; Bytes = [int64]$size }
        }
    }
    Write-AstraLog "Drivers: $($old.Count) versão(ões) antiga(s) encontrada(s)." 'OK'
    return @($old | Sort-Object Bytes -Descending)
}

function Remove-AstraOldDrivers {
    param([string[]]$Infs)
    $ok = 0; $busy = 0
    foreach ($i in $Infs) {
        if ($i -notmatch '^oem\d+\.inf$') { continue }
        $out = (& pnputil.exe /delete-driver $i 2>&1) -join ' '
        if ($LASTEXITCODE -eq 0) { $ok++; Write-AstraLog "  Removido: $i" 'OK' } else { $busy++; Write-AstraLog "  $i não foi removido (em uso por algum dispositivo): $out" 'AVISO' }
    }
    Write-AstraLog "Drivers antigos: $ok removido(s), $busy em uso (mantidos)." 'OK'
    return @{ Ok = $ok; Busy = $busy }
}

# ---------------- Segurança x desempenho (VBS) ----------------
function Get-AstraVbsState {
    try {
        $g = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction Stop
        return [pscustomobject]@{ Vbs = ([int]$g.VirtualizationBasedSecurityStatus -eq 2); Hvci = (@($g.SecurityServicesRunning) -contains 2) }
    } catch { return [pscustomobject]@{ Vbs = $false; Hvci = $false } }
}

# ---------------- Ações da página de jogos ----------------
function Invoke-AstraGameAction {
    param([string]$Kind, [string]$Arg = '')
    switch ($Kind) {
        'net' { $t = Get-AstraNetGamingTweak; if (@($t.registry).Count) { [void](Invoke-AstraTweak -Tweak $t) } else { Write-AstraLog 'Nenhuma placa de rede conectada encontrada.' 'AVISO' } }
        'audio' { [void](Invoke-AstraAudioTweak) }
        'pagefile' { [void](Invoke-AstraTweak -Tweak (Get-AstraPagefileTweak -Drive $Arg)) }
        'disk' { [void](Repair-AstraOptimize) }
        'shaders' { $t = Get-AstraCleanupTargets | Where-Object { $_.Id -eq 'shaders' } | Select-Object -First 1; if ($t) { $f = Invoke-AstraCleanupTarget -Target $t; Write-AstraLog "Cache de shaders limpo: $(Format-AstraSize ([int64]$f)) liberados." 'OK' } }
    }
    return (Get-AstraGameCheck)
}
