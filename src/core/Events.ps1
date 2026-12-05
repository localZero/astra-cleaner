# Análise de desligamentos inesperados e telas azuis a partir dos registros do Windows.
# Lê apenas: Kernel-Power 41, EventLog 6008, BugCheck 1001, WHEA-Logger e erros do Sistema
# nos minutos antes de cada queda. Nada é alterado.

function Get-AstraBugcheckInfo {
    param([int64]$Code)
    $map = @{
        0x0A  = @('IRQL_NOT_LESS_OR_EQUAL', 'Um driver acessou memória de forma errada. Normalmente driver com defeito, às vezes RAM instável.')
        0x1A  = @('MEMORY_MANAGEMENT', 'Erro no gerenciamento de memória. Forte suspeita de RAM com defeito ou perfil XMP/EXPO instável.')
        0x1E  = @('KMODE_EXCEPTION_NOT_HANDLED', 'Um driver causou uma exceção. Atualize ou reinstale drivers recentes.')
        0x3B  = @('SYSTEM_SERVICE_EXCEPTION', 'Falha dentro de um driver ou serviço do sistema. Muito comum com driver de vídeo ou antivírus.')
        0x50  = @('PAGE_FAULT_IN_NONPAGED_AREA', 'Acesso a memória inválida. Pode ser driver, RAM ou disco com problema.')
        0x7E  = @('SYSTEM_THREAD_EXCEPTION_NOT_HANDLED', 'Um driver travou o sistema. Atualize drivers de vídeo, rede e chipset.')
        0x7F  = @('UNEXPECTED_KERNEL_MODE_TRAP', 'Erro de hardware ou overclock instável.')
        0x9F  = @('DRIVER_POWER_STATE_FAILURE', 'Um driver não respondeu ao entrar ou sair da suspensão. Atualize drivers (rede, USB, vídeo).')
        0xC2  = @('BAD_POOL_CALLER', 'Driver com defeito usando memória de forma errada.')
        0xD1  = @('DRIVER_IRQL_NOT_LESS_OR_EQUAL', 'Driver com defeito, muito comum em placas de rede e Wi-Fi.')
        0xEF  = @('CRITICAL_PROCESS_DIED', 'Um processo essencial do Windows foi encerrado. Rode a ferramenta Reparar arquivos do Windows.')
        0x101 = @('CLOCK_WATCHDOG_TIMEOUT', 'Um núcleo da CPU parou de responder. Muito ligado a overclock, undervolt ou BIOS desatualizada.')
        0x116 = @('VIDEO_TDR_FAILURE', 'A placa de vídeo parou de responder. Driver de vídeo, overclock da GPU ou temperatura.')
        0x117 = @('VIDEO_TDR_TIMEOUT_DETECTED', 'A placa de vídeo parou de responder. Driver de vídeo, overclock da GPU ou temperatura.')
        0x124 = @('WHEA_UNCORRECTABLE_ERROR', 'Erro de hardware informado pela própria CPU: overclock, voltagem, temperatura ou peça com defeito.')
        0x133 = @('DPC_WATCHDOG_VIOLATION', 'Um driver demorou demais para responder. Comum com driver de SSD/SATA ou firmware antigo.')
        0x139 = @('KERNEL_SECURITY_CHECK_FAILURE', 'Corrupção detectada no núcleo do Windows, normalmente por driver ou RAM.')
        0x154 = @('UNEXPECTED_STORE_EXCEPTION', 'Erro ao ler a memória compactada ou o disco. Verifique a saúde do SSD.')
        0x19  = @('BAD_POOL_HEADER', 'Memória corrompida por driver ou RAM.')
        0x3D  = @('INTERRUPT_EXCEPTION_NOT_HANDLED', 'Driver ou hardware com defeito.')
    }
    if ($map.ContainsKey([int]$Code)) { return @{ Name = $map[[int]$Code][0]; Hint = $map[[int]$Code][1] } }
    return @{ Name = ('0x{0:X}' -f $Code); Hint = 'Código menos comum. Pesquise o nome do código junto com o modelo do seu PC.' }
}

function Get-AstraEventData {
    param($Event)
    $h = @{}
    try {
        $x = [xml]$Event.ToXml()
        foreach ($d in $x.Event.EventData.Data) { if ($d.Name) { $h[$d.Name] = $d.'#text' } }
    } catch { }
    return $h
}

function Get-AstraShutdownAnalysis {
    param([int]$Days = 30)
    Write-AstraLog 'Análise: lendo registros de desligamento do Windows...'
    $since = (Get-Date).AddDays(-$Days)
    $kp = @(); try { $kp = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41; StartTime = $since } -ErrorAction Stop) } catch { }
    $bc = @(); try { $bc = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 1001; StartTime = $since } -ErrorAction Stop | Where-Object { $_.ProviderName -match 'WER-SystemErrorReporting' }) } catch { }
    $whea = @(); try { $whea = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WHEA-Logger'; StartTime = $since } -ErrorAction Stop) } catch { }
    $e6008 = @(); try { $e6008 = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'EventLog'; Id = 6008; StartTime = $since } -ErrorAction Stop) } catch { }

    $items = New-Object System.Collections.Generic.List[object]
    $counts = @{ bsod = 0; button = 0; power = 0; sleep = 0; hardware = 0 }
    foreach ($e in ($kp | Sort-Object TimeCreated -Descending | Select-Object -First 12)) {
        $d = Get-AstraEventData $e
        $code = [int64]0; [void][int64]::TryParse([string]$d['BugcheckCode'], [ref]$code)
        $button = [string]$d['PowerButtonTimestamp']
        $sleep = [string]$d['SleepInProgress']
        [datetime]$t = $e.TimeCreated
        # O evento 41 é gravado na volta; o 6008 diz a hora real da queda
        $crashAt = $null
        $near = $null
        foreach ($x in $e6008) { if ([math]::Abs(([datetime]$x.TimeCreated - $t).TotalMinutes) -lt 10) { $near = $x; break } }
        if ($near) {
            $p = @($near.Properties | ForEach-Object { [string]$_.Value })
            if ($p.Count -ge 2) { try { $crashAt = [datetime]::Parse(("{0} {1}" -f $p[1], $p[0]) -replace '[‎‏]', '') } catch { } }
        }
        $w = @($whea | Where-Object { [datetime]$_.TimeCreated -le $t -and [datetime]$_.TimeCreated -ge $t.AddHours(-24) })

        if ($code -ne 0) {
            $info = Get-AstraBugcheckInfo $code
            $cause = "Tela azul: $($info.Name)"
            $detail = $info.Hint
            $counts.bsod++
        } elseif ($button -and $button -ne '0') {
            $cause = 'Botão de ligar segurado'
            $detail = 'Alguém segurou o botão de ligar para forçar o desligamento. Se foi porque o PC congelou, o travamento é o problema real.'
            $counts.button++
        } elseif ($sleep -and $sleep -ne '0' -and $sleep -ne 'false') {
            $cause = 'Falha ao voltar da suspensão'
            $detail = 'O PC estava em suspensão e não acordou direito. Normalmente é driver (vídeo, rede, USB) ou BIOS desatualizada.'
            $counts.sleep++
        } elseif ($w.Count -gt 0) {
            $cause = 'Erro de hardware antes de desligar'
            $detail = "O Windows registrou $($w.Count) erro(s) de hardware (WHEA) nas 24 h anteriores. Suspeite de overclock, RAM (XMP/EXPO), temperatura ou fonte."
            $counts.hardware++
        } else {
            $cause = 'Perda repentina de energia'
            $detail = 'Sem tela azul e sem botão: a energia simplesmente sumiu. Causas comuns: queda de luz, fonte (PSU) fraca ou com defeito, cabo/régua solta ou desligamento por temperatura.'
            $counts.power++
        }

        # Erros do Sistema nos 10 minutos antes da queda
        $before = @()
        [datetime]$ref = if ($crashAt) { [datetime]$crashAt } else { [datetime]$t }
        try {
            [datetime]$from = $ref.AddMinutes(-10)
            [datetime]$to = $ref.AddMinutes(1)
            $errs = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; StartTime = $from; EndTime = $to } -ErrorAction Stop |
                Where-Object { $_.Level -ge 1 -and $_.Level -le 3 -and $_.Id -ne 41 -and $_.Id -ne 6008 } | Select-Object -First 30)
            $before = @($errs | Group-Object ProviderName | Sort-Object Count -Descending | Select-Object -First 3 | ForEach-Object {
                $name = $_.Name -replace '^Microsoft-Windows-', ''
                "$name ($($_.Count)x)"
            })
        } catch { }

        $items.Add(@{
            Time   = $(if ($crashAt) { $crashAt.ToString('dd/MM HH:mm') } else { $t.ToString('dd/MM HH:mm') + ' (ao religar)' })
            Cause  = $cause
            Detail = $detail
            Before = ($before -join ', ')
        })
    }

    $dumps = @()
    try { $dumps = @(Get-ChildItem -LiteralPath "$env:SystemRoot\Minidump" -Filter *.dmp -ErrorAction Stop | Sort-Object LastWriteTime -Descending) } catch { }

    # Conclusão geral
    $total = $items.Count
    $advice = New-Object System.Collections.Generic.List[string]
    if ($total -eq 0) {
        $summary = "Nenhum desligamento inesperado nos últimos $Days dias."
    } else {
        $top = ($counts.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        switch ($top) {
            'power' {
                $summary = 'A maioria das quedas foi perda repentina de energia, sem tela azul.'
                $advice.Add('Teste outra tomada ou ligue sem a régua/filtro de linha. Se houver queda de luz no bairro, um nobreak resolve.')
                $advice.Add('Veja as temperaturas em jogo (HWiNFO ou o software da placa). CPU acima de 95 °C ou GPU acima de 90 °C podem desligar o PC.')
                $advice.Add('Se acontece só em jogos pesados, a fonte (PSU) pode não estar aguentando os picos da placa de vídeo.')
            }
            'bsod' {
                $summary = 'As quedas foram telas azuis. O código de cada uma aponta a causa provável.'
                $advice.Add('Atualize o driver de vídeo e o chipset pelo site do fabricante.')
                $advice.Add('Se usa XMP/EXPO ou overclock, teste com os valores padrão da BIOS.')
                $advice.Add('Rode a ferramenta Reparar arquivos do Windows na aba Ferramentas.')
            }
            'button' {
                $summary = 'As quedas foram desligamentos forçados pelo botão.'
                $advice.Add('Se o PC congelou antes, o problema é o travamento: atualize drivers de vídeo e chipset e confira as temperaturas.')
            }
            'sleep' {
                $summary = 'O PC falhou ao voltar da suspensão.'
                $advice.Add('Atualize BIOS, chipset e driver de vídeo. Como teste, desative a suspensão híbrida nas opções de energia.')
            }
            'hardware' {
                $summary = 'O Windows registrou erros de hardware antes das quedas.'
                $advice.Add('Volte a BIOS para os valores padrão (sem XMP/EXPO, sem overclock ou undervolt) e veja se para.')
                $advice.Add('Teste a RAM com o Diagnóstico de Memória do Windows (mdsched.exe).')
            }
        }
    }
    if ($dumps.Count -gt 0) { $advice.Add("Há $($dumps.Count) arquivo(s) de despejo em $env:SystemRoot\Minidump. O WhoCrashed ou o WinDbg lê esses arquivos e aponta o driver exato.") }
    Write-AstraLog "Análise concluída: $total desligamento(s) inesperado(s) analisado(s)." 'OK'
    return @{ Summary = $summary; Advice = $advice.ToArray(); Items = $items.ToArray(); Total = $total; Dumps = $dumps.Count }
}
