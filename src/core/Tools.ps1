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
    }
}
