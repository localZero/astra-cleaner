# Astra Cleaner Optimizations - ferramentas de reparo

function Invoke-AstraProcess {
    param([string]$File, [string[]]$Arguments)
    $p = Start-Process -FilePath $File -ArgumentList $Arguments -WindowStyle Hidden -Wait -PassThru
    return $p.ExitCode
}

function Invoke-AstraTool {
    param([Parameter(Mandatory)][string]$Id)
    switch ($Id) {
        'repair' {
            Write-AstraLog 'DISM: verificando e reparando a imagem do Windows (10 a 20 minutos)...'
            $c = Invoke-AstraProcess "$env:windir\System32\dism.exe" @('/Online', '/Cleanup-Image', '/RestoreHealth')
            if ($c -eq 0) { Write-AstraLog 'DISM concluído sem erros.' 'OK' } else { Write-AstraLog "DISM terminou com código $c." 'AVISO' }
            Write-AstraLog 'SFC: verificando arquivos do sistema (5 a 15 minutos)...'
            $c = Invoke-AstraProcess "$env:windir\System32\sfc.exe" @('/scannow')
            if ($c -eq 0) { Write-AstraLog 'SFC concluído. Detalhes em C:\Windows\Logs\CBS\CBS.log.' 'OK' } else { Write-AstraLog "SFC terminou com código $c. Detalhes em C:\Windows\Logs\CBS\CBS.log." 'AVISO' }
            return 'Reparo concluído. Reinicie o computador para terminar de aplicar as correções.'
        }
        'network' {
            Write-AstraLog 'Resetando Winsock, TCP/IP e cache de DNS...'
            [void](Invoke-AstraProcess "$env:windir\System32\netsh.exe" @('winsock', 'reset'))
            [void](Invoke-AstraProcess "$env:windir\System32\netsh.exe" @('int', 'ip', 'reset'))
            [void](Invoke-AstraProcess "$env:windir\System32\ipconfig.exe" @('/flushdns'))
            Write-AstraLog 'Rede resetada.' 'OK'
            return 'Rede resetada. Reinicie o computador para concluir.'
        }
        'dns' {
            [void](Invoke-AstraProcess "$env:windir\System32\ipconfig.exe" @('/flushdns'))
            Write-AstraLog 'Cache de DNS limpo.' 'OK'
            return 'Cache de DNS limpo.'
        }
        'explorer' {
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 2
            if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
            Write-AstraLog 'Explorer reiniciado.' 'OK'
            return 'Explorer reiniciado (barra de tarefas e área de trabalho recarregadas).'
        }
        'restorepoint' {
            Write-AstraLog 'Criando ponto de restauração...'
            if (New-AstraRestorePoint -Description 'Astra Cleaner - ponto manual') { return 'Ponto de restauração criado.' }
            return 'Não foi possível criar o ponto de restauração. Veja a Atividade para detalhes.'
        }
        'winupdate' {
            return (Enable-AstraWindowsUpdate)
        }
    }
}

# Reativa o Windows Update por completo, de uma vez: serviços, políticas, pausas e tarefas.
# Pensado para desfazer "desligadores" (Windows Update Blocker, scripts de debloat) que travam
# o WU por vários lados ao mesmo tempo. Usa Set-AstraBedrockService, que destrava até serviços
# bloqueados por ACL (take ownership + remover regras "negar" como SYSTEM).
function Enable-AstraWindowsUpdate {
    $changes = New-Object System.Collections.Generic.List[string]
    $fails = New-Object System.Collections.Generic.List[string]
    Write-AstraLog 'Windows Update: reativando tudo (serviços, políticas, pausas e tarefas)...'

    # 1) Serviços na configuração de fábrica
    $svcs = @(
        @{ Name = 'wuauserv'; Want = 'Manual'; Title = 'Windows Update' }
        @{ Name = 'UsoSvc'; Want = 'AutomaticDelayed'; Title = 'Orquestrador de Atualizações' }
        @{ Name = 'WaaSMedicSvc'; Want = 'Manual'; Title = 'Reparo do Windows Update (Medic)' }
        @{ Name = 'BITS'; Want = 'Manual'; Title = 'Transferência em segundo plano (BITS)' }
        @{ Name = 'DoSvc'; Want = 'Manual'; Title = 'Otimização de Entrega' }
        @{ Name = 'cryptsvc'; Want = 'Automatic'; Title = 'Serviços de Criptografia' }
        @{ Name = 'TrustedInstaller'; Want = 'Manual'; Title = 'Instalador de Módulos do Windows' }
    )
    foreach ($s in $svcs) {
        if (-not (Get-AstraServiceStartup -Name $s.Name)) { continue }  # não existe nesta máquina
        try { Set-AstraBedrockService -Name $s.Name -Want $s.Want; $changes.Add("$($s.Title) ligado") }
        catch { Write-AstraLog "  $($s.Title): $($_.Exception.Message)" 'AVISO'; $fails.Add($s.Title) }
    }

    # 2) Políticas que bloqueiam ou escondem o Windows Update
    $pol = @(
        @{ Path = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Names = @('NoAutoUpdate', 'AUOptions', 'UseWUServer', 'NoAutoRebootWithLoggedOnUsers') }
        @{ Path = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Names = @('DisableWindowsUpdateAccess', 'DoNotConnectToWindowsUpdateInternetLocations', 'SetDisableUXWUAccess', 'DisableDualScan', 'WUServer', 'WUStatusServer', 'TargetReleaseVersion', 'TargetReleaseVersionInfo', 'ProductVersion') }
        @{ Path = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update'; Names = @('NoAutoUpdate', 'AUOptions') }
        @{ Path = 'HKLM\SOFTWARE\Microsoft\PolicyManager\default\Update\ActivateUpdate'; Names = @('value') }
    )
    $polN = 0
    foreach ($p in $pol) {
        foreach ($n in $p.Names) {
            $v = Get-AstraRegValue -Path $p.Path -Name $n
            if ($v.Exists) { try { Remove-AstraRegValue -Path $p.Path -Name $n; $polN++; Write-AstraLog "  política removida: $n" } catch { } }
        }
    }
    if ($polN) { $changes.Add("$polN política(s) de bloqueio removida(s)") }

    # 3) Pausas de atualização ("adiar por N dias")
    $ux = 'HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
    $pauseN = 0
    foreach ($n in 'PauseUpdatesExpiryTime', 'PauseFeatureUpdatesStartTime', 'PauseFeatureUpdatesEndTime', 'PauseQualityUpdatesStartTime', 'PauseQualityUpdatesEndTime', 'PauseUpdatesStartTime', 'FlightSettingsMaxPauseDays') {
        $v = Get-AstraRegValue -Path $ux -Name $n
        if ($v.Exists) { try { Remove-AstraRegValue -Path $ux -Name $n; $pauseN++ } catch { } }
    }
    if ($pauseN) { $changes.Add('pausa de atualizações removida') }

    # 4) Tarefas agendadas do Windows Update que tenham sido desativadas
    $taskN = 0
    foreach ($base in '\Microsoft\Windows\WindowsUpdate\', '\Microsoft\Windows\UpdateOrchestrator\', '\Microsoft\Windows\InstallService\', '\Microsoft\Windows\WaaSMedic\') {
        foreach ($t in @(Get-ScheduledTask -TaskPath $base -ErrorAction SilentlyContinue | Where-Object { $_.State -eq 'Disabled' })) {
            try { Enable-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction Stop | Out-Null; $taskN++ } catch { }
        }
    }
    if ($taskN) { $changes.Add("$taskN tarefa(s) reativada(s)") }

    # 5) Liga os serviços agora
    foreach ($n in 'wuauserv', 'BITS', 'UsoSvc') { try { Start-Service -Name $n -ErrorAction Stop } catch { } }

    if ($fails.Count) {
        Write-AstraLog "Windows Update: reativado, mas $($fails.Count) serviço(s) resistiram." 'AVISO'
        return "Liguei o Windows Update: $($changes -join '; '). Mas estes resistiram: $($fails -join ', '). Quase sempre é um bloqueador ativo (ex.: Windows Update Blocker): abra ele, clique em Ativar/Enable e rode de novo. Reinicie o PC no final."
    }
    Write-AstraLog 'Windows Update: tudo reativado.' 'OK'
    if (-not $changes.Count) { return 'O Windows Update já estava ligado e sem bloqueios. Nada a mudar.' }
    return "Pronto: $($changes -join '; '). Reinicie o PC e depois abra Configurações > Windows Update > Procurar atualizações."
}
