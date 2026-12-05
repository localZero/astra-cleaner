# Astra Cleaner Optimizations - serviços, tarefas agendadas, energia, ponto de restauração

# GUIDs como funções para ficarem disponíveis também nos runspaces de trabalho
function Get-AstraPlanGuid { 'b7d1f1c4-6a3e-4c2a-9f5e-a57a0c1ea9e1' }      # plano criado pelo Astra
function Get-AstraUltimateGuid { 'e9a42b02-d5df-448d-aa00-03f14749eb61' }  # Ultimate Performance
function Get-AstraHighPerfGuid { '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c' }  # Alto desempenho

# ---------- Serviços ----------
# Lê o tipo de inicialização direto do registro (inclui "Automático (atraso)", que Get-Service não mostra no PS 5.1)
function Get-AstraServiceStartup {
    param([Parameter(Mandatory)][string]$Name)
    $k = "HKLM\SYSTEM\CurrentControlSet\Services\$Name"
    $start = Get-AstraRegValue -Path $k -Name 'Start'
    if (-not $start.Exists) { return $null }   # serviço não existe nesta máquina
    $delayed = Get-AstraRegValue -Path $k -Name 'DelayedAutostart'
    switch ([int]$start.Value) {
        0 { return 'Boot' }
        1 { return 'System' }
        2 { if ($delayed.Exists -and [int]$delayed.Value -eq 1) { return 'AutomaticDelayed' } return 'Automatic' }
        3 { return 'Manual' }
        4 { return 'Disabled' }
    }
    return $null
}

function Set-AstraServiceStartup {
    param([Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][string]$Startup)
    $map = @{ Automatic = 'auto'; AutomaticDelayed = 'delayed-auto'; Manual = 'demand'; Disabled = 'disabled' }
    if (-not $map.ContainsKey($Startup)) { throw "Tipo de inicialização não suportado: $Startup" }
    $out = & sc.exe config $Name start= $map[$Startup] 2>&1
    if ($LASTEXITCODE -ne 0) { throw "sc.exe config $Name falhou: $out" }
    if ($Startup -eq 'Disabled') { Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue }
}

# ---------- Tarefas agendadas ----------
function Get-AstraTaskState {
    param([Parameter(Mandatory)][string]$TaskPath, [Parameter(Mandatory)][string]$TaskName)
    $t = Get-ScheduledTask -TaskPath $TaskPath -TaskName $TaskName -ErrorAction SilentlyContinue
    if (-not $t) { return $null }
    return [string]$t.State
}

# ---------- Plano de energia ----------
function Get-AstraActivePowerPlan {
    $out = (& powercfg.exe /getactivescheme) -join ' '
    if ($out -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') { return $Matches[1].ToLowerInvariant() }
    return $null
}

function Test-AstraPowerPlanExists {
    param([Parameter(Mandatory)][string]$Guid)
    $list = (& powercfg.exe /list) -join "`n"
    return ($list -match [regex]::Escape($Guid))
}

function Enable-AstraPowerPlan {
    if (-not (Test-AstraPowerPlanExists (Get-AstraPlanGuid))) {
        & powercfg.exe -duplicatescheme (Get-AstraUltimateGuid) (Get-AstraPlanGuid) | Out-Null
        if (-not (Test-AstraPowerPlanExists (Get-AstraPlanGuid))) {
            # Algumas edições/notebooks não têm o Ultimate: usa Alto desempenho como base
            & powercfg.exe -duplicatescheme (Get-AstraHighPerfGuid) (Get-AstraPlanGuid) | Out-Null
        }
        if (-not (Test-AstraPowerPlanExists (Get-AstraPlanGuid))) {
            throw 'Não foi possível criar o plano de energia (o Windows pode estar usando Modern Standby).'
        }
        & powercfg.exe -changename (Get-AstraPlanGuid) 'Astra Desempenho Máximo' 'Criado pelo Astra Cleaner Optimizations' | Out-Null
    }
    & powercfg.exe -setactive (Get-AstraPlanGuid) | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'powercfg -setactive falhou.' }
}

function Restore-AstraPowerPlan {
    param([string]$OriginalGuid)
    if ($OriginalGuid -and (Test-AstraPowerPlanExists $OriginalGuid)) { & powercfg.exe -setactive $OriginalGuid | Out-Null }
    else { & powercfg.exe -setactive '381b4222-f694-41f0-9685-ff5bb260df2e' | Out-Null }  # Equilibrado
    if (Test-AstraPowerPlanExists (Get-AstraPlanGuid)) { & powercfg.exe -delete (Get-AstraPlanGuid) | Out-Null }
}

# ---------- Hibernação ----------
function Get-AstraHibernateEnabled {
    $v = Get-AstraRegValue -Path 'HKLM\SYSTEM\CurrentControlSet\Control\Power' -Name 'HibernateEnabled'
    if (-not $v.Exists) { return $true }
    return ([int]$v.Value -ne 0)
}

function Set-AstraHibernate {
    param([bool]$Enabled)
    $arg = if ($Enabled) { 'on' } else { 'off' }
    & powercfg.exe /hibernate $arg | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "powercfg /hibernate $arg falhou." }
}

# ---------- Ponto de restauração ----------
function New-AstraRestorePoint {
    param([string]$Description = 'Astra Cleaner - antes das otimizações')
    if (-not (Get-Command Checkpoint-Computer -ErrorAction SilentlyContinue)) {
        Write-AstraLog 'Ponto de restauração indisponível nesta versão do PowerShell (use o Windows PowerShell 5.1).' 'AVISO'
        return $false
    }
    $freqPath = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    $old = Get-AstraRegValue -Path $freqPath -Name 'SystemRestorePointCreationFrequency'
    try {
        Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction Stop
        # O Windows só permite 1 ponto a cada 24h; liberamos temporariamente e restauramos depois
        Set-AstraRegValue -Path $freqPath -Name 'SystemRestorePointCreationFrequency' -Type DWord -Value 0
        Checkpoint-Computer -Description $Description -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
        Write-AstraLog 'Ponto de restauração criado.' 'OK'
        return $true
    } catch {
        Write-AstraLog "Não foi possível criar o ponto de restauração: $($_.Exception.Message)" 'AVISO'
        return $false
    } finally {
        if ($old.Exists) { Set-AstraRegValue -Path $freqPath -Name 'SystemRestorePointCreationFrequency' -Type $old.Type -Value $old.Value }
        else { Remove-AstraRegValue -Path $freqPath -Name 'SystemRestorePointCreationFrequency' }
    }
}

function Get-AstraSystemInfo {
    $info = @{ Os = '--'; Cpu = '--'; Gpu = '--'; RamGb = 0; Plan = '--' }
    try {
        $os = Get-CimInstance Win32_OperatingSystem
        $info.Os = '{0} (build {1})' -f ($os.Caption -replace '^Microsoft\s+', ''), $os.BuildNumber
        $info.RamGb = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    } catch { }
    try { $info.Cpu = ((Get-CimInstance Win32_Processor | Select-Object -First 1).Name -replace '\s+', ' ').Trim() } catch { }
    try {
        $gpus = @(Get-CimInstance Win32_VideoController | Where-Object { $_.Name -notmatch 'Basic Display|Remote|Virtual' } | ForEach-Object { $_.Name })
        if ($gpus.Count) { $info.Gpu = $gpus -join ' + ' }
    } catch { }
    try {
        $out = (& powercfg.exe /getactivescheme) -join ' '
        if ($out -match '\(([^)]+)\)\s*$') { $info.Plan = $Matches[1].Trim() }
    } catch { }
    return $info
}

# Estatísticas acumuladas (espaço liberado)
function Get-AstraStats {
    $path = Join-Path (Get-AstraDataPath) 'stats.json'
    if (Test-Path -LiteralPath $path) {
        try { $o = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json; return @{ TotalFreed = [int64]$o.totalFreed; LastClean = [string]$o.lastClean } } catch { }
    }
    return @{ TotalFreed = [int64]0; LastClean = '' }
}

function Add-AstraFreed {
    param([int64]$Bytes)
    $st = Get-AstraStats
    $obj = [pscustomobject]@{ totalFreed = $st.TotalFreed + $Bytes; lastClean = (Get-Date).ToString('s') }
    $path = Join-Path (Get-AstraDataPath) 'stats.json'
    [System.IO.File]::WriteAllText($path, (ConvertTo-Json $obj), (New-Object System.Text.UTF8Encoding($false)))
}

# ---------- Timers de boot (bcdedit) ----------
function Get-AstraBcdTimers {
    $found = [ordered]@{}
    try {
        $out = & bcdedit.exe /enum '{current}' 2>$null
        foreach ($l in @($out)) {
            if ($l -match '^\s*(useplatformclock|disabledynamictick|useplatformtick|tscsyncpolicy)\s+(\S+)') { $found[$Matches[1].ToLowerInvariant()] = $Matches[2] }
        }
    } catch { }
    return $found
}

function Clear-AstraBcdTimers {
    foreach ($k in @((Get-AstraBcdTimers).Keys)) {
        & bcdedit.exe /deletevalue '{current}' $k | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "bcdedit /deletevalue $k falhou." }
    }
}

function Restore-AstraBcdTimers {
    param($Saved)
    if (-not $Saved) { return }
    foreach ($p in $Saved.PSObject.Properties) {
        $v = [string]$p.Value
        if ($p.Name -ne 'tscsyncpolicy') {
            $v = if ($v -match '^(Yes|Sim|On|True|1)$') { 'true' } else { 'false' }
        }
        & bcdedit.exe /set '{current}' $p.Name $v | Out-Null
    }
}

# ---------- TCP auto-tuning ----------
function Get-AstraTcpAutoTuning {
    try { return [string](Get-NetTCPSetting -SettingName Internet -ErrorAction Stop | Select-Object -First 1).AutoTuningLevelLocal } catch { return $null }
}

function Set-AstraTcpAutoTuning {
    param([Parameter(Mandatory)][string]$Level)
    & netsh.exe int tcp set global "autotuninglevel=$($Level.ToLowerInvariant())" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "netsh autotuninglevel=$Level falhou." }
}

# ---------- Compressão de memória ----------
function Get-AstraMemoryCompression {
    try { return [bool](Get-MMAgent -ErrorAction Stop).MemoryCompression } catch { return $null }
}

# ---------- Armazenamento reservado ----------
function Get-AstraReservedStorage {
    try { return [string](Get-WindowsReservedStorageState -ErrorAction Stop).ReservedStorageState } catch { return $null }
}

function Set-AstraReservedStorage {
    param([Parameter(Mandatory)][ValidateSet('Enabled', 'Disabled')][string]$State)
    try { Set-WindowsReservedStorageState -State $State -ErrorAction Stop | Out-Null }
    catch {
        $out = & dism.exe /Online /Set-ReservedStorageState /State:$State /NoRestart 2>&1
        if ($LASTEXITCODE -ne 0) { throw "Não foi possível alterar o armazenamento reservado (pode haver uma atualização em andamento): $out" }
    }
}

# ---------- Microsoft Defender ----------
function Get-AstraTamperProtection {
    try { return [bool](Get-MpComputerStatus -ErrorAction Stop).IsTamperProtected } catch { return $false }
}

function Get-AstraDefenderRealtimeOff {
    try { return [bool](Get-MpPreference -ErrorAction Stop).DisableRealtimeMonitoring } catch { return $null }
}

function Set-AstraDefenderRealtimeOff {
    param([bool]$Off)
    try { Set-MpPreference -DisableRealtimeMonitoring $Off -ErrorAction Stop }
    catch { Write-AstraLog "  Defender: $($_.Exception.Message)" 'AVISO' }
}
