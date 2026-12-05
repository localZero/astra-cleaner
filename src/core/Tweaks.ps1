# Astra Cleaner Optimizations - motor de tweaks com snapshot do estado REAL anterior
#
# Diferente de ferramentas que "desfazem" voltando ao padrão do Windows, o Astra grava
# em %ProgramData%\AstraCleaner\state.json o valor que existia no SEU PC antes de aplicar
# (incluindo "o valor não existia" e "a chave não existia"), e o desfazer restaura isso.

function Get-AstraStatePath { Join-Path (Get-AstraDataPath) 'state.json' }

function Get-AstraState {
    $path = Get-AstraStatePath
    if (Test-Path -LiteralPath $path) {
        try {
            $raw = Get-Content -LiteralPath $path -Raw -Encoding UTF8
            $obj = $raw | ConvertFrom-Json
            return [pscustomobject]@{ version = 1; applied = @($obj.applied | Where-Object { $_ }) }
        } catch {
            $bak = "$path.corrompido-$(Get-Date -Format yyyyMMddHHmmss)"
            Copy-Item -LiteralPath $path -Destination $bak -Force
            Write-AstraLog "state.json ilegível; cópia salva em $bak" 'AVISO'
        }
    }
    return [pscustomobject]@{ version = 1; applied = @() }
}

function Save-AstraState {
    param([Parameter(Mandatory)]$State)
    $path = Get-AstraStatePath
    $tmp = "$path.tmp"
    $json = ConvertTo-Json -InputObject $State -Depth 12
    [System.IO.File]::WriteAllText($tmp, $json, (New-Object System.Text.UTF8Encoding($false)))
    [System.IO.File]::Copy($tmp, $path, $true)
    [System.IO.File]::Delete($tmp)
}

function Get-AstraTweakConfig {
    param([Parameter(Mandatory)][string]$Json)
    $cfg = $Json | ConvertFrom-Json
    return @($cfg.tweaks)
}

# Captura o estado atual de tudo o que o tweak vai mexer
function Get-AstraTweakSnapshot {
    param([Parameter(Mandatory)]$Tweak)
    $snap = [ordered]@{ registry = @(); services = @(); tasks = @(); powerplan = $null; hibernate = $null }

    foreach ($r in @($Tweak.registry | Where-Object { $_ })) {
        $cur = Get-AstraRegValue -Path $r.path -Name ([string]$r.name)
        $snap.registry += [pscustomobject]@{
            path        = $r.path
            name        = [string]$r.name
            exists      = $cur.Exists
            type        = $cur.Type
            value       = $cur.Value
            createdKeys = @(Get-AstraMissingRegKeys -Path $r.path)
        }
    }
    foreach ($s in @($Tweak.services | Where-Object { $_ })) {
        $snap.services += [pscustomobject]@{ name = $s.name; startup = (Get-AstraServiceStartup -Name $s.name) }
    }
    foreach ($t in @($Tweak.tasks | Where-Object { $_ })) {
        $snap.tasks += [pscustomobject]@{ path = $t.path; name = $t.name; state = (Get-AstraTaskState -TaskPath $t.path -TaskName $t.name) }
    }
    switch ($Tweak.special) {
        'powerplan'   { $snap.powerplan = Get-AstraActivePowerPlan }
        'hibernation' { $snap.hibernate = Get-AstraHibernateEnabled }
        'bcd-timers'  { $snap.bcd = [pscustomobject](Get-AstraBcdTimers) }
        'tcp-autotuning' { $snap.tcp = Get-AstraTcpAutoTuning }
        'memory-compression' { $snap.mmc = Get-AstraMemoryCompression }
        'reserved-storage' { $snap.reserved = Get-AstraReservedStorage }
        'defender-realtime' { $snap.defrt = Get-AstraDefenderRealtimeOff }
        'usb-power' { $snap.usbpower = Get-AstraUsbPowerState }
    }
    return [pscustomobject]$snap
}

function Invoke-AstraTweak {
    param([Parameter(Mandatory)]$Tweak)
    if ($Tweak.precheck -eq 'tamper' -and (Get-AstraTamperProtection)) {
        Write-AstraLog "$($Tweak.name): a Proteção contra Adulteração está ligada e bloqueia essa mudança. Abrindo Segurança do Windows: desligue 'Proteção contra adulteração' e tente de novo." 'ERRO'
        try { Start-Process 'windowsdefender://threatsettings' } catch { }
        return $false
    }
    $state = Get-AstraState
    $existing = @($state.applied | Where-Object { $_.id -eq $Tweak.id })

    # Só tira snapshot na primeira aplicação: reaplicar não pode sobrescrever o estado original
    if ($existing.Count -eq 0) {
        $snapshot = Get-AstraTweakSnapshot -Tweak $Tweak
        $entry = [pscustomobject]@{ id = $Tweak.id; name = $Tweak.name; appliedAt = (Get-Date).ToString('s'); original = $snapshot }
        $state.applied = @($state.applied) + $entry
        Save-AstraState -State $state   # salva ANTES de mudar qualquer coisa
    }

    $errors = 0
    foreach ($r in @($Tweak.registry | Where-Object { $_ })) {
        try {
            if ($r.delete) { Remove-AstraRegValue -Path $r.path -Name ([string]$r.name) }
            else { Set-AstraRegValue -Path $r.path -Name ([string]$r.name) -Type $r.type -Value $r.value }
        } catch { $errors++; Write-AstraLog "  Registro $($r.path)\$($r.name): $($_.Exception.Message)" 'ERRO' }
    }
    foreach ($s in @($Tweak.services | Where-Object { $_ })) {
        $curStart = Get-AstraServiceStartup -Name $s.name
        if ($null -eq $curStart) { Write-AstraLog "  Serviço $($s.name) não existe neste PC, ignorado."; continue }
        if ($s.onlyIfDisabled -and $curStart -ne 'Disabled') { continue }
        try { Set-AstraServiceStartup -Name $s.name -Startup $s.startup }
        catch { $errors++; Write-AstraLog "  Serviço $($s.name): $($_.Exception.Message)" 'ERRO' }
    }
    foreach ($t in @($Tweak.tasks | Where-Object { $_ })) {
        if ($null -eq (Get-AstraTaskState -TaskPath $t.path -TaskName $t.name)) { continue }
        try { Disable-ScheduledTask -TaskPath $t.path -TaskName $t.name -ErrorAction Stop | Out-Null }
        catch { $errors++; Write-AstraLog "  Tarefa $($t.path)$($t.name): $($_.Exception.Message)" 'ERRO' }
    }
    try {
        switch ($Tweak.special) {
            'powerplan'   { Enable-AstraPowerPlan }
            'hibernation' { Set-AstraHibernate -Enabled $false }
            'bcd-timers'  { Clear-AstraBcdTimers }
            'tcp-autotuning' { Set-AstraTcpAutoTuning -Level 'Normal' }
            'memory-compression' { Enable-MMAgent -MemoryCompression -ErrorAction Stop }
            'reserved-storage' { Set-AstraReservedStorage -State Disabled }
            'defender-realtime' { Set-AstraDefenderRealtimeOff -Off $true }
            'usb-power' { Set-AstraUsbPower -Off $true }
        }
    } catch { $errors++; Write-AstraLog "  $($_.Exception.Message)" 'ERRO' }

    if ($errors -eq 0) { Write-AstraLog "Aplicado: $($Tweak.name)" 'OK' }
    else { Write-AstraLog "Aplicado com $errors erro(s): $($Tweak.name)" 'AVISO' }
    return ($errors -eq 0)
}

function Undo-AstraTweak {
    param([Parameter(Mandatory)][string]$Id)
    $state = Get-AstraState
    $entry = @($state.applied | Where-Object { $_.id -eq $Id }) | Select-Object -First 1
    if (-not $entry) { Write-AstraLog "Nada para desfazer em '$Id' (não foi aplicado pelo Astra)." 'AVISO'; return $false }
    $o = $entry.original
    $errors = 0

    $regs = @($o.registry | Where-Object { $_ })
    [array]::Reverse($regs)
    foreach ($r in $regs) {
        try {
            if ($r.exists) { Set-AstraRegValue -Path $r.path -Name ([string]$r.name) -Type $r.type -Value $r.value }
            else { Remove-AstraRegValue -Path $r.path -Name ([string]$r.name) }
        } catch { $errors++; Write-AstraLog "  Registro $($r.path)\$($r.name): $($_.Exception.Message)" 'ERRO' }
    }
    # Apaga só as chaves que o Astra criou, da mais profunda para a mais rasa, e só se estiverem vazias
    $created = @($regs | ForEach-Object { @($_.createdKeys) } | Where-Object { $_ } | Sort-Object -Unique | Sort-Object { $_.Length } -Descending)
    foreach ($k in $created) { try { Remove-AstraRegKeyIfEmpty -Path $k } catch { } }

    foreach ($s in @($o.services | Where-Object { $_ })) {
        if (-not $s.startup -or $s.startup -in @('Boot', 'System')) { continue }
        try { Set-AstraServiceStartup -Name $s.name -Startup $s.startup }
        catch { $errors++; Write-AstraLog "  Serviço $($s.name): $($_.Exception.Message)" 'ERRO' }
    }
    foreach ($t in @($o.tasks | Where-Object { $_ })) {
        if (-not $t.state -or $t.state -eq 'Disabled') { continue }
        try { Enable-ScheduledTask -TaskPath $t.path -TaskName $t.name -ErrorAction Stop | Out-Null }
        catch { $errors++; Write-AstraLog "  Tarefa $($t.path)$($t.name): $($_.Exception.Message)" 'ERRO' }
    }
    try {
        if ($o.PSObject.Properties['powerplan'] -and $null -ne $o.powerplan) { Restore-AstraPowerPlan -OriginalGuid $o.powerplan }
        if ($o.PSObject.Properties['hibernate'] -and $null -ne $o.hibernate -and [bool]$o.hibernate) { Set-AstraHibernate -Enabled $true }
        if ($o.PSObject.Properties['bcd'] -and $o.bcd) { Restore-AstraBcdTimers -Saved $o.bcd }
        if ($o.PSObject.Properties['tcp'] -and $o.tcp -and $o.tcp -ne 'Normal') { Set-AstraTcpAutoTuning -Level $o.tcp }
        if ($o.PSObject.Properties['mmc'] -and $o.mmc -eq $false) { Disable-MMAgent -MemoryCompression -ErrorAction Stop }
        if ($o.PSObject.Properties['reserved'] -and $o.reserved -eq 'Enabled') { Set-AstraReservedStorage -State Enabled }
        if ($o.PSObject.Properties['defrt'] -and $o.defrt -eq $false) { Set-AstraDefenderRealtimeOff -Off $false }
        if ($o.PSObject.Properties['usbpower'] -and $o.usbpower) { Set-AstraUsbPower -Off $false -Saved $o.usbpower }
    } catch { $errors++; Write-AstraLog "  $($_.Exception.Message)" 'ERRO' }

    $state.applied = @($state.applied | Where-Object { $_.id -ne $Id })
    Save-AstraState -State $state
    if ($errors -eq 0) { Write-AstraLog "Desfeito (estado anterior restaurado): $($entry.name)" 'OK' }
    else { Write-AstraLog "Desfeito com $errors erro(s): $($entry.name)" 'AVISO' }
    return ($errors -eq 0)
}

# Verifica se o PC já está no estado que o tweak define
function Test-AstraTweak {
    param([Parameter(Mandatory)]$Tweak)
    if ($Tweak.fix) { return (-not (Test-AstraFixProblem -Tweak $Tweak)) }
    $checked = 0
    foreach ($r in @($Tweak.registry | Where-Object { $_ })) {
        $cur = Get-AstraRegValue -Path $r.path -Name ([string]$r.name)
        if (-not (Test-AstraRegValueEquals -Current $cur -Type $r.type -Expected $r.value)) { return $false }
        $checked++
    }
    foreach ($s in @($Tweak.services | Where-Object { $_ })) {
        $cur = Get-AstraServiceStartup -Name $s.name
        if ($null -eq $cur) { continue }
        if ($cur -ne $s.startup) { return $false }
        $checked++
    }
    foreach ($t in @($Tweak.tasks | Where-Object { $_ })) {
        $cur = Get-AstraTaskState -TaskPath $t.path -TaskName $t.name
        if ($null -eq $cur) { continue }
        if ($cur -ne 'Disabled') { return $false }
        $checked++
    }
    switch ($Tweak.special) {
        'powerplan'   { if ((Get-AstraActivePowerPlan) -ne (Get-AstraPlanGuid)) { return $false }; $checked++ }
        'hibernation' { if (Get-AstraHibernateEnabled) { return $false }; $checked++ }
        'reserved-storage' { if ((Get-AstraReservedStorage) -ne 'Disabled') { return $false }; $checked++ }
        'usb-power' { if (-not (Test-AstraUsbPowerOff)) { return $false }; $checked++ }
    }
    return ($checked -gt 0)
}

# Para correções: verdadeiro se o problema descrito em fix.detect está presente no PC
function Test-AstraFixProblem {
    param([Parameter(Mandatory)]$Tweak)
    foreach ($d in @($Tweak.fix.detect | Where-Object { $_ })) {
        switch ($d.type) {
            'reg' {
                $v = Get-AstraRegValue -Path $d.path -Name ([string]$d.name)
                if ($v.Exists -and ([string]$v.Value -eq [string]$d.equals)) { return $true }
            }
            'regEmpty' {
                $v = Get-AstraRegValue -Path $d.path -Name ([string]$d.name)
                if ($v.Exists -and ((@($v.Value) -join '').Trim() -eq '')) { return $true }
            }
            'service' {
                if ((Get-AstraServiceStartup -Name $d.name) -eq $d.startup) { return $true }
            }
            'special' {
                switch ($d.id) {
                    'bcd-timers' { if (@((Get-AstraBcdTimers).Keys).Count -gt 0) { return $true } }
                    'tcp-autotuning' { if ((Get-AstraTcpAutoTuning) -in @('Disabled', 'HighlyRestricted', 'Restricted')) { return $true } }
                    'memory-compression' { if ((Get-AstraMemoryCompression) -eq $false) { return $true } }
                }
            }
        }
    }
    return $false
}
