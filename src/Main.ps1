# ---------------- Início ----------------
$Script:AstraScriptPath = $PSCommandPath
# Modo manutenção: chamado pela tarefa agendada, sem janela
if ($Maintenance) {
    try { Invoke-AstraMaintenance } catch { Write-AstraLog "Manutenção agendada: $($_.Exception.Message)" 'ERRO' }
    return
}

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    if ($PSCommandPath) {
        Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -File `"$PSCommandPath`""
    } else {
        Write-Host 'O Astra Cleaner precisa ser executado como Administrador. Abra o PowerShell como Administrador e tente de novo.' -ForegroundColor Red
    }
    return
}

$needsRelaunch = ($PSVersionTable.PSEdition -eq 'Core') -or ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA')
if ($needsRelaunch) {
    if ($PSCommandPath) {
        # Interface WPF e ponto de restauração exigem o Windows PowerShell 5.1 em modo STA
        Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -File `"$PSCommandPath`""
        return
    }
    Write-Host 'Recomendado executar no Windows PowerShell 5.1 (powershell.exe). Tentando continuar...' -ForegroundColor Yellow
}

# Segurança: tranca a pasta de dados e atualiza a cópia protegida da manutenção agendada
Protect-AstraDataPath
try {
    if (Get-ScheduledTask -TaskName 'Astra Cleaner - Manutenção' -ErrorAction SilentlyContinue) {
        [void](Update-AstraMaintCopy -Source $PSCommandPath -Force)
        $t = Get-ScheduledTask -TaskName 'Astra Cleaner - Manutenção'
        if (@($t.Actions)[0].Arguments -notmatch [regex]::Escape((Get-AstraMaintCopyPath))) {
            $cfg = Get-AstraMaintConfig
            Set-AstraMaintSchedule -Enabled $true -Day $cfg.Day -Hour $cfg.Hour -ScriptPath $PSCommandPath
        }
    }
} catch { }

$AstraSync = [hashtable]::Synchronized(@{ LogQueue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]' })
$Script:Sync = $AstraSync

$astraConfig = $AstraTweaksJson | ConvertFrom-Json
$Script:Categories = @($astraConfig.categories)
$Script:AllTweaks = @($astraConfig.tweaks)
# Correções ficam fora da lista de otimizações: aparecem só no Diagnóstico
$Script:Tweaks = @($Script:AllTweaks | Where-Object { -not $_.fix -and $_.category -ne 'Extremo' })
$Script:ExtremeTweaks = @($Script:AllTweaks | Where-Object { $_.category -eq 'Extremo' })
$Script:Categories = @($Script:Categories | Where-Object { $_ -notin 'Correções', 'Cuidado', 'Extremo' })
$Script:RiskTweaks = @($Script:Tweaks | Where-Object { $_.category -eq 'Cuidado' })

Start-AstraGui
