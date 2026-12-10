# Astra Cleaner Optimizations - diagnóstico do sistema e recomendações personalizadas
# Tudo é lido localmente (CIM/WMI, registro, Storage, Event Log). Nada é enviado para fora.

# Desligamentos que você já viu (para o Diagnóstico não ficar avisando dos mesmos)
function Get-AstraShutdownAck {
    $p = Join-Path (Get-AstraDataPath) 'shutdown-ack.json'
    if (-not (Test-Path -LiteralPath $p)) { return $null }
    try { return [datetime]::Parse((Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json).until) } catch { return $null }
}

function Set-AstraShutdownAck {
    $p = Join-Path (Get-AstraDataPath) 'shutdown-ack.json'
    (@{ until = (Get-Date).ToString('o') } | ConvertTo-Json) | Set-Content -LiteralPath $p -Encoding UTF8
}

function New-AstraFinding {
    param(
        [string]$Id, [ValidateSet('alta', 'media', 'baixa', 'info')][string]$Severity,
        [string]$Title, [string]$Reason,
        [ValidateSet('tweak', 'undo', 'clean', 'run', 'page', 'analyze', 'none')][string]$Action = 'none',
        [string]$Target = '', [string]$ActionLabel = '', [switch]$Harmful
    )
    return @{ Id = $Id; Severity = $Severity; Title = $Title; Reason = $Reason; Action = $Action; Target = $Target; ActionLabel = $ActionLabel; Harmful = [bool]$Harmful }
}

function Get-AstraSystemDiskInfo {
    $r = @{ Media = 'Desconhecido'; Bus = ''; Model = '' }
    try {
        $letter = $env:SystemDrive.TrimEnd(':')
        $part = Get-Partition -DriveLetter $letter -ErrorAction Stop | Select-Object -First 1
        $pd = Get-PhysicalDisk -ErrorAction Stop | Where-Object { [string]$_.DeviceId -eq [string]$part.DiskNumber } | Select-Object -First 1
        if ($pd) {
            $r.Media = [string]$pd.MediaType
            $r.Bus = [string]$pd.BusType
            $r.Model = [string]$pd.FriendlyName
            if ($r.Media -notin @('SSD', 'HDD')) {
                if ($r.Bus -eq 'NVMe' -or $r.Model -match 'SSD|NVMe') { $r.Media = 'SSD' } else { $r.Media = 'Desconhecido' }
            }
        }
    } catch { }
    return $r
}

function Test-AstraIsLaptop {
    try {
        if (@(Get-CimInstance Win32_Battery -ErrorAction Stop).Count -gt 0) { return $true }
        $types = @((Get-CimInstance Win32_SystemEnclosure -ErrorAction Stop).ChassisTypes)
        foreach ($t in $types) { if ([int]$t -in 8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32) { return $true } }
    } catch { }
    return $false
}

function Get-AstraStartupItems {
    $items = @()
    $approvedKeys = @(
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder',
        'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run',
        'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32',
        'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder'
    )
    try {
        foreach ($s in (Get-CimInstance Win32_StartupCommand -ErrorAction Stop)) {
            $disabled = $false
            foreach ($k in $approvedKeys) {
                foreach ($n in @($s.Name, "$($s.Name).lnk")) {
                    $v = Get-AstraRegValue -Path $k -Name $n
                    if ($v.Exists -and $v.Type -eq 'Binary' -and $v.Value) {
                        $bytes = [Convert]::FromBase64String($v.Value)
                        if ($bytes.Length -gt 0 -and ($bytes[0] -band 1) -eq 1) { $disabled = $true }
                    }
                }
            }
            if (-not $disabled -and $items -notcontains $s.Name) { $items += [string]$s.Name }
        }
    } catch { }
    return , $items
}

function Get-AstraAntivirusState {
    # Retorna: 'ok', 'off' (instalado mas desligado), 'none' (nenhum), 'unknown'
    try {
        $avs = @(Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction Stop)
        if ($avs.Count -eq 0) { return @{ State = 'none'; Names = '' } }
        $on = @($avs | Where-Object { ([int]$_.productState -band 0x1000) -ne 0 })
        $names = ($avs | ForEach-Object { $_.displayName }) -join ', '
        if ($on.Count -gt 0) { return @{ State = 'ok'; Names = (($on | ForEach-Object { $_.displayName }) -join ', ') } }
        return @{ State = 'off'; Names = $names }
    } catch { return @{ State = 'unknown'; Names = '' } }
}

function Get-AstraGpuSupportsHags {
    param([string]$Name)
    if ($Name -match 'NVIDIA' -and $Name -match 'GTX\s?(10|16)\d{2}|RTX') { return $true }
    if ($Name -match 'AMD|Radeon' -and $Name -match 'RX\s?[5-9]\d{3}') { return $true }
    if ($Name -match 'Intel' -and $Name -match 'Arc') { return $true }
    return $false
}

function Get-AstraBrokenInstallerCache {
    # Programas cuja cópia do instalador em C:\Windows\Installer sumiu.
    # Sem ela, atualizar, reparar ou remover o programa falha (erros 1612/1714).
    $out = New-Object System.Collections.Generic.List[object]
    try {
        $root = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SOFTWARE\Microsoft\Windows\CurrentVersion\Installer\UserData\S-1-5-18\Products', $false)
        if (-not $root) { return @() }
        try {
            foreach ($code in $root.GetSubKeyNames()) {
                $ip = $root.OpenSubKey("$code\InstallProperties", $false)
                if (-not $ip) { continue }
                try {
                    $name = [string]$ip.GetValue('DisplayName')
                    $pkg = [string]$ip.GetValue('LocalPackage')
                    if (-not $name -or -not $pkg) { continue }
                    if (-not (Test-Path -LiteralPath $pkg)) { $out.Add(@{ Name = $name; Package = $pkg }) }
                } finally { $ip.Close() }
            }
        } finally { $root.Close() }
    } catch { }
    return @($out)
}

function Invoke-AstraDiagnostics {
    param([Parameter(Mandatory)]$Tweaks)
    $f = New-Object System.Collections.Generic.List[object]
    $ok = New-Object System.Collections.Generic.List[string]
    $covered = New-Object System.Collections.Generic.HashSet[string]

    Write-AstraLog 'Diagnóstico: lendo status das otimizações...'
    $st = @{}
    foreach ($t in $Tweaks) { try { $st[$t.id] = [bool](Test-AstraTweak -Tweak $t) } catch { $st[$t.id] = $false } }
    $tw = @{}
    foreach ($t in $Tweaks) { $tw[$t.id] = $t }
    # Recomenda uma otimização só se ela existe e ainda não está ativa
    $addTweak = {
        param($Id, $Sev, $Title, $Reason)
        [void]$covered.Add($Id)
        if ($tw.ContainsKey($Id) -and -not $st[$Id]) { $f.Add((New-AstraFinding -Id $Id -Severity $Sev -Title $Title -Reason $Reason -Action tweak -Target $Id -ActionLabel 'Aplicar')) }
    }

    Write-AstraLog 'Diagnóstico: analisando hardware...'
    $os = Get-CimInstance Win32_OperatingSystem
    $build = [int]$os.BuildNumber
    $isWin11 = $build -ge 22000
    $cv = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $display = (Get-AstraRegValue -Path $cv -Name 'DisplayVersion').Value
    $edition = (Get-AstraRegValue -Path $cv -Name 'EditionID').Value
    $winName = if ($isWin11) { 'Windows 11' } else { 'Windows 10' }
    $ramGb = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    $laptop = Test-AstraIsLaptop
    $disk = Get-AstraSystemDiskInfo
    $gpus = @(Get-CimInstance Win32_VideoController | Where-Object { $_.Name -notmatch 'Basic Display|Remote|Virtual|Parsec|Meta' })
    $dedicated = @($gpus | Where-Object { $_.Name -match 'NVIDIA|Radeon RX|Radeon Pro|Arc' })
    $gpuName = if ($gpus.Count) { ($gpus | ForEach-Object { $_.Name }) -join ' + ' } else { 'Não identificada' }
    $uptime = (Get-Date) - $os.LastBootUpTime
    $drive = New-Object System.IO.DriveInfo($env:SystemDrive)
    $freePct = [math]::Round(100 * $drive.TotalFreeSpace / $drive.TotalSize)

    $facts = [ordered]@{
        'Sistema'      = "$winName $edition $display (build $build)"
        'Tipo'         = $(if ($laptop) { 'Notebook' } else { 'Desktop' })
        'Disco do sistema' = $(if ($disk.Model) { "$($disk.Media) $($disk.Bus) · $($disk.Model)" } else { $disk.Media })
        'Memória'      = "$ramGb GB"
        'Placa de vídeo' = $gpuName
        'Espaço livre' = "$freePct% ($(Format-AstraSize $drive.TotalFreeSpace))"
    }

    # ---------- Energia ----------
    if ($laptop) {
        $ok.Add('Notebook detectado: o plano Equilibrado é o ideal para a bateria, por isso não recomendo o Desempenho Máximo.')
        [void]$covered.Add('power-ultimate')
    } else {
        & $addTweak 'power-ultimate' 'media' 'Ativar o plano Desempenho Máximo' 'Seu PC é um desktop, então não há bateria para economizar. O plano Equilibrado reduz o clock da CPU em momentos de carga leve, o que causa pequenos atrasos ao abrir programas e jogos.'
    }

    $hibOn = Get-AstraHibernateEnabled
    $hibSize = [int64]0
    try { $hibSize = (Get-Item -LiteralPath "$env:SystemDrive\hiberfil.sys" -Force -ErrorAction Stop).Length } catch { }
    if ($hibOn -and -not $laptop -and $hibSize -gt 1GB) {
        & $addTweak 'hibernation-off' 'media' "Desativar a hibernação e liberar $(Format-AstraSize $hibSize)" "O arquivo hiberfil.sys ocupa $(Format-AstraSize $hibSize) no disco $($env:SystemDrive). Em desktops a hibernação quase nunca é usada."
    } elseif ($hibOn -and $laptop) {
        $ok.Add('Hibernação ligada: mantida por ser notebook (útil quando a bateria acaba).')
        [void]$covered.Add('hibernation-off')
    } else { [void]$covered.Add('hibernation-off') }

    # ---------- Disco ----------
    if ($disk.Media -eq 'HDD') {
        if ($ramGb -le 8) {
            & $addTweak 'sysmain-manual' 'media' 'Colocar o SysMain em manual' "O Windows está em um HD mecânico e o PC tem $ramGb GB de RAM. O SysMain lê o disco constantemente para pré-carregar apps, o que deixa o HD em 100% de uso."
        } else { [void]$covered.Add('sysmain-manual') }
        & $addTweak 'search-indexing-manual' 'baixa' 'Colocar a indexação de pesquisa em manual' 'Em HD mecânico, o indexador do Windows Search disputa o disco com os seus programas. A pesquisa de arquivos fica mais lenta, mas o resto do sistema responde melhor.'
        $f.Add((New-AstraFinding -Id 'hdd-upgrade' -Severity 'info' -Title 'O Windows está em um HD mecânico' -Reason 'Trocar o disco do sistema por um SSD é, de longe, o maior ganho de velocidade possível: boot e abertura de programas ficam de 3 a 5 vezes mais rápidos.'))
    } elseif ($disk.Media -eq 'SSD') {
        $ok.Add("Disco do sistema é SSD ($($disk.Bus)): SysMain e indexação podem continuar ligados.")
        [void]$covered.Add('sysmain-manual'); [void]$covered.Add('search-indexing-manual')
    } else {
        [void]$covered.Add('sysmain-manual'); [void]$covered.Add('search-indexing-manual')
    }

    if ($freePct -lt 10) {
        $f.Add((New-AstraFinding -Id 'disk-full' -Severity 'alta' -Title "Disco $($env:SystemDrive) quase cheio ($freePct% livre)" -Reason 'Com menos de 10% livre, o Windows fica lento, atualizações falham e o arquivo de paginação não consegue crescer.' -Action clean -ActionLabel 'Ir para Limpeza'))
    } elseif ($freePct -lt 20) {
        $f.Add((New-AstraFinding -Id 'disk-low' -Severity 'media' -Title "Pouco espaço em $($env:SystemDrive) ($freePct% livre)" -Reason 'O ideal é manter pelo menos 20% livre no disco do sistema.' -Action clean -ActionLabel 'Ir para Limpeza'))
    } else { $ok.Add("Espaço livre no $($env:SystemDrive): $freePct%.") }
    if ($freePct -lt 20) {
        & $addTweak 'reserved-storage-off' 'media' 'Liberar o armazenamento reservado do Windows' 'Com pouco espaço livre, vale recuperar os cerca de 7 GB que o Windows guarda para atualizações. Ele continua conseguindo se atualizar usando o espaço livre normal.'
    } else { [void]$covered.Add('reserved-storage-off') }

    Write-AstraLog 'Diagnóstico: medindo arquivos temporários...'
    $junk = [int64]0
    foreach ($c in (Get-AstraCleanupTargets | Where-Object { $_.Id -in 'user-temp', 'win-temp', 'wu-cache', 'do-cache', 'crash' })) {
        try { $junk += [int64](Measure-AstraCleanupTarget -Target $c) } catch { }
    }
    if ($junk -gt 2GB) {
        $f.Add((New-AstraFinding -Id 'junk' -Severity 'media' -Title "$(Format-AstraSize $junk) em arquivos temporários" -Reason 'Temporários, cache do Windows Update e despejos de memória que podem ser apagados com segurança.' -Action clean -ActionLabel 'Ir para Limpeza'))
    } elseif ($junk -gt 500MB) {
        $f.Add((New-AstraFinding -Id 'junk' -Severity 'baixa' -Title "$(Format-AstraSize $junk) em arquivos temporários" -Reason 'Não é urgente, mas dá para recuperar esse espaço na aba Limpeza.' -Action clean -ActionLabel 'Ir para Limpeza'))
    } else { $ok.Add("Pouco lixo acumulado ($(Format-AstraSize $junk)).") }

    # ---------- GPU e jogos ----------
    $hagsGpu = @($gpus | Where-Object { Get-AstraGpuSupportsHags $_.Name }) | Select-Object -First 1
    if ($hagsGpu -and $build -ge 19041) {
        & $addTweak 'hags' 'baixa' 'Ativar o agendamento de GPU por hardware' "Sua $($hagsGpu.Name) suporta HAGS. Ele transfere parte do agendamento de quadros para a própria GPU e pode reduzir a latência em jogos."
    } else { [void]$covered.Add('hags') }

    if ($dedicated.Count -gt 0) {
        & $addTweak 'game-dvr' 'media' 'Desativar a gravação em segundo plano (Game DVR)' 'Você tem uma placa de vídeo dedicada, então provavelmente joga. A gravação contínua da Xbox Game Bar consome GPU e custa FPS.'
        & $addTweak 'game-priority' 'baixa' 'Dar prioridade de CPU e GPU aos jogos' 'Ajusta o agendador multimídia do Windows para reservar mais tempo de processamento aos jogos.'
        & $addTweak 'network-throttling' 'baixa' 'Remover a limitação de rede multimídia' 'Pode reduzir o ping em jogos online quando há áudio ou vídeo tocando ao mesmo tempo.'
        if (@($dedicated | Where-Object { $_.Name -match 'NVIDIA|Radeon' }).Count -gt 0) {
            & $addTweak 'wu-no-drivers' 'baixa' 'Impedir o Windows Update de trocar o driver de vídeo' 'Você instala o driver pelo site da NVIDIA ou AMD. Às vezes o Windows Update substitui esse driver por uma versão mais antiga e genérica, o que causa queda de FPS ou falhas.'
        } else { [void]$covered.Add('wu-no-drivers') }
        $vbsRunning = $false
        try {
            $dg = Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' -ClassName Win32_DeviceGuard -ErrorAction Stop
            $vbsRunning = @($dg.SecurityServicesRunning) -contains 2
        } catch { }
        if ($vbsRunning) {
            & $addTweak 'vbs-off' 'baixa' 'Desligar a Integridade da Memória (VBS/HVCI)' 'Ela está ligada e pode custar de 5% a 10% de FPS em alguns jogos. É uma proteção extra contra ataques avançados, então só desligue se o foco do PC for jogos e você souber dessa troca.'
        } else { [void]$covered.Add('vbs-off') }
        foreach ($g in $dedicated) {
            try {
                $age = ((Get-Date) - [datetime]$g.DriverDate).Days
                if ($age -gt 180) {
                    $url = if ($g.Name -match 'NVIDIA') { 'https://www.nvidia.com/pt-br/drivers/' } elseif ($g.Name -match 'AMD|Radeon') { 'https://www.amd.com/pt/support/download/drivers.html' } else { 'https://www.intel.com.br/content/www/br/pt/download-center/home.html' }
                    $f.Add((New-AstraFinding -Id 'gpu-driver' -Severity 'media' -Title "Driver da placa de vídeo com $([int]($age / 30)) meses" -Reason "O driver da $($g.Name) é de $(([datetime]$g.DriverDate).ToString('MM/yyyy')). Drivers novos trazem correções e ganhos de desempenho em jogos." -Action run -Target $url -ActionLabel 'Baixar driver'))
                } else { $ok.Add("Driver da $($g.Name) está atualizado ($(([datetime]$g.DriverDate).ToString('MM/yyyy'))).") }
            } catch { }
        }
    } else {
        [void]$covered.Add('game-priority'); [void]$covered.Add('network-throttling'); [void]$covered.Add('hags'); [void]$covered.Add('wu-no-drivers'); [void]$covered.Add('vbs-off')
        & $addTweak 'transparency-off' 'baixa' 'Desativar efeitos de transparência' 'Seu PC usa vídeo integrado. Desligar a transparência alivia a GPU e a memória compartilhada.'
    }

    # ---------- Memória ----------
    if ($ramGb -lt 8) {
        $f.Add((New-AstraFinding -Id 'low-ram' -Severity 'info' -Title "Pouca memória RAM ($ramGb GB)" -Reason 'Com menos de 8 GB, o Windows usa muito o arquivo de paginação. Fechar apps em segundo plano ajuda, e um upgrade de RAM traria o maior ganho.'))
        & $addTweak 'background-apps' 'media' 'Bloquear apps da Store em segundo plano' "Com $ramGb GB de RAM, cada processo em segundo plano faz diferença."
        & $addTweak 'widgets-off' 'media' 'Desativar Widgets' "O painel de Widgets mantém processos do WebView abertos e ocupa RAM que faz falta com $ramGb GB."
    }

    # ---------- Windows 11 ----------
    if ($isWin11) {
        & $addTweak 'classic-context-menu' 'baixa' 'Usar o menu de contexto clássico' 'No Windows 11 o botão direito esconde metade das opções em "Mostrar mais opções". O menu clássico mostra tudo de uma vez.'
        & $addTweak 'copilot-off' 'baixa' 'Desativar o Copilot' 'O Copilot fica carregado em segundo plano. Se você não usa, dá para desligar.'
    } else { [void]$covered.Add('classic-context-menu'); [void]$covered.Add('copilot-off') }
    if ($build -lt 26100) { [void]$covered.Add('recall-off') }

    # ---------- Inicialização ----------
    Write-AstraLog 'Diagnóstico: verificando programas de inicialização...'
    $startup = @(Get-AstraStartupItems)
    if ($startup.Count -ge 8) {
        $list = ($startup | Select-Object -First 6) -join ', '
        $more = if ($startup.Count -gt 6) { " e mais $($startup.Count - 6)" } else { '' }
        $f.Add((New-AstraFinding -Id 'startup' -Severity 'media' -Title "$($startup.Count) programas abrem junto com o Windows" -Reason "Cada um atrasa o login e fica usando memória: $list$more. Desative os que você não precisa logo ao ligar o PC." -Action page -Target 'Startup' -ActionLabel 'Gerenciar'))
    } else { $ok.Add("Poucos programas na inicialização ($($startup.Count)).") }

    # ---------- Saúde ----------
    Write-AstraLog 'Diagnóstico: verificando saúde do sistema...'
    if ($uptime.TotalDays -ge 7) {
        $f.Add((New-AstraFinding -Id 'uptime' -Severity 'baixa' -Title "PC ligado há $([int]$uptime.TotalDays) dias sem reiniciar" -Reason 'Reiniciar de vez em quando libera memória, aplica atualizações e encerra processos travados. Com a Inicialização Rápida, "desligar" não conta como reinício.'))
    }
    $pending = (Test-AstraRegKey 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') -or (Test-AstraRegKey 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')
    if ($pending) {
        $f.Add((New-AstraFinding -Id 'reboot-pending' -Severity 'media' -Title 'Há uma reinicialização pendente' -Reason 'Atualizações já instaladas só terminam de ser aplicadas depois de reiniciar.'))
    }
    try {
        $last = Get-HotFix -ErrorAction Stop | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending | Select-Object -First 1
        if ($last) {
            $days = ((Get-Date) - [datetime]$last.InstalledOn).Days
            if ($days -gt 60) {
                $f.Add((New-AstraFinding -Id 'updates' -Severity 'media' -Title "Última atualização do Windows há $days dias" -Reason 'Atualizações de segurança saem todo mês. Ficar muito tempo sem atualizar deixa o PC exposto.' -Action run -Target 'ms-settings:windowsupdate' -ActionLabel 'Abrir Windows Update'))
            } else { $ok.Add("Windows atualizado (última atualização há $days dias).") }
        }
    } catch { }
    try {
        $since = (Get-Date).AddDays(-30)
        $ack = Get-AstraShutdownAck
        $kpAll = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41; StartTime = $since } -ErrorAction SilentlyContinue)
        $kp = @($kpAll | Where-Object { -not $ack -or $_.TimeCreated -gt $ack }).Count
        $bsod = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 1001; StartTime = $since } -ErrorAction SilentlyContinue | Where-Object { $_.ProviderName -match 'WER-SystemErrorReporting' }).Count
        if ($bsod -gt 0) {
            $f.Add((New-AstraFinding -Id 'bsod' -Severity 'alta' -Title "$bsod tela(s) azul(is) nos últimos 30 dias" -Reason 'Telas azuis geralmente vêm de driver com defeito, RAM instável ou overclock. Verifique o que mudou recentemente e atualize os drivers.' -Action analyze -Target 'shutdowns' -ActionLabel 'Analisar'))
        } elseif ($kp -gt 0) {
            $f.Add((New-AstraFinding -Id 'unexpected-shutdown' -Severity 'media' -Title "$kp desligamento(s) inesperado(s) nos últimos 30 dias" -Reason 'O PC desligou sem passar pelo processo normal. Clique em Analisar e o Astra lê os registros do Windows para dizer o que aconteceu em cada vez.' -Action analyze -Target 'shutdowns' -ActionLabel 'Analisar'))
        } elseif ($kpAll.Count -gt 0) { $ok.Add("Nenhum desligamento inesperado novo desde $($ack.ToString('dd/MM HH:mm')) (os $($kpAll.Count) anteriores você marcou como já vistos).") }
        else { $ok.Add('Nenhum travamento ou tela azul nos últimos 30 dias.') }
    } catch { }
    $av = Get-AstraAntivirusState
    $defChosen = @((Get-AstraState).applied | Where-Object { $_.id -eq 'defender-off' }).Count -gt 0
    if ($defChosen -and $av.State -eq 'off') { $av.State = 'chosen' }
    switch ($av.State) {
        'ok'   { $ok.Add("Antivírus ativo: $($av.Names).") }
        'chosen' { $ok.Add('Defender desligado por sua escolha na aba Cuidado.') }
        'off'  { $f.Add((New-AstraFinding -Id 'antivirus' -Severity 'alta' -Title 'Proteção antivírus desligada' -Reason "Antivírus encontrado ($($av.Names)), mas a proteção em tempo real está desativada." -Action run -Target 'windowsdefender:' -ActionLabel 'Abrir Segurança')) }
        'none' { $f.Add((New-AstraFinding -Id 'antivirus' -Severity 'alta' -Title 'Nenhum antivírus encontrado' -Reason 'Nenhum antivírus está registrado no Windows.' -Action run -Target 'windowsdefender:' -ActionLabel 'Abrir Segurança')) }
    }

    # ---------- Instaladores danificados (ex.: Visual C++) ----------
    Write-AstraLog 'Diagnóstico: verificando o cache de instaladores do Windows...'
    try {
        $broken = @(Get-AstraBrokenInstallerCache)
        $vc = @($broken | Where-Object { $_.Name -match 'Visual C\+\+' })
        if ($vc.Count -gt 0) {
            $vcNames = ($vc | ForEach-Object { $_.Name } | Select-Object -Unique) -join ', '
            $f.Add((New-AstraFinding -Id 'vc-broken-cache' -Severity 'media' -Title 'Visual C++ com o instalador danificado' -Reason "O Windows perdeu a cópia do instalador (em C:\Windows\Installer) destes itens: $vcNames. Sem ela, atualizar ou remover falha (erros 1612/1714) e alguns jogos e programas que dependem dessa versão não abrem. Para corrigir: 1) abra o solucionador da Microsoft ""Program Install and Uninstall"" e desinstale essas entradas; 2) reinstale pelo site da Microsoft: aka.ms/vs/17/release/vc_redist.x64.exe e aka.ms/vs/17/release/vc_redist.x86.exe; 3) reinicie o PC."))
        } elseif ($broken.Count -gt 0) {
            $bNames = ($broken | ForEach-Object { $_.Name } | Select-Object -Unique | Select-Object -First 4) -join ', '
            $f.Add((New-AstraFinding -Id 'broken-cache' -Severity 'baixa' -Title "$($broken.Count) programa(s) com o instalador danificado" -Reason "O Windows perdeu a cópia do instalador de: $bNames. Isso pode fazer atualizar ou remover esses programas falhar. Se algum der erro, use o solucionador ""Program Install and Uninstall"" da Microsoft para removê-lo e instale de novo."))
        } else { $ok.Add('Cache de instaladores do Windows íntegro.') }
    } catch { }

    # ---------- Configurações que prejudicam o PC ----------
    Write-AstraLog 'Diagnóstico: procurando configurações prejudiciais...'
    $fixes = @($Tweaks | Where-Object { $_.fix })
    $harmCount = 0
    # Opções da aba Cuidado que o próprio usuário ligou pelo Astra não contam como problema
    $chosenIds = @((Get-AstraState).applied | ForEach-Object { $_.id })
    $silenced = @{}
    foreach ($t in @($Tweaks | Where-Object { $_.silences -and ($chosenIds -contains $_.id) })) {
        foreach ($x in @($t.silences)) { $silenced[$x] = $t.name }
    }
    foreach ($t in $fixes) {
        [void]$covered.Add($t.id)
        if ($silenced.ContainsKey($t.id)) { $ok.Add("Escolha sua na aba Cuidado: $($silenced[$t.id])."); continue }
        $problem = $false
        try { $problem = Test-AstraFixProblem -Tweak $t } catch { }
        if ($problem) {
            $harmCount++
            $f.Add((New-AstraFinding -Id $t.id -Severity $t.fix.severity -Title $t.fix.title -Reason $t.fix.reason -Action tweak -Target $t.id -ActionLabel 'Corrigir' -Harmful))
        }
    }
    # Otimizações (do Astra ou de outros programas) que não combinam com este PC
    $activePlan = Get-AstraActivePowerPlan
    if ($laptop -and $activePlan -in @((Get-AstraPlanGuid), (Get-AstraUltimateGuid), (Get-AstraHighPerfGuid))) {
        $harmCount++
        if ($st['power-ultimate']) {
            $f.Add((New-AstraFinding -Id 'laptop-power' -Severity 'media' -Harmful -Title 'Plano de alto desempenho em um notebook' -Reason 'Em notebook, esse plano mantém a CPU sempre acelerada: esquenta mais, a ventoinha trabalha mais e a bateria dura bem menos. Desfazer volta ao plano anterior.' -Action undo -Target 'power-ultimate' -ActionLabel 'Desfazer'))
        } else {
            $f.Add((New-AstraFinding -Id 'laptop-power' -Severity 'media' -Harmful -Title 'Plano de alto desempenho em um notebook' -Reason 'Em notebook, esse plano mantém a CPU sempre acelerada: esquenta mais e a bateria dura bem menos. Use Equilibrado e deixe o Windows acelerar quando precisar.' -Action run -Target 'powercfg.cpl' -ActionLabel 'Opções de energia'))
        }
    }
    if ($laptop -and $st['hibernation-off']) {
        $harmCount++
        $f.Add((New-AstraFinding -Id 'laptop-hibernate' -Severity 'baixa' -Harmful -Title 'Hibernação desativada em um notebook' -Reason 'Sem hibernação, se a bateria acabar com o notebook em suspensão, o trabalho aberto é perdido.' -Action undo -Target 'hibernation-off' -ActionLabel 'Desfazer'))
    }
    if ($disk.Media -eq 'SSD' -and $ramGb -ge 8 -and $st['sysmain-manual']) {
        $harmCount++
        $f.Add((New-AstraFinding -Id 'ssd-sysmain' -Severity 'baixa' -Harmful -Title 'SysMain desligado sem necessidade' -Reason "Seu disco é SSD e você tem $ramGb GB de RAM. Nesse caso o SysMain ajuda os programas a abrirem mais rápido, sem pesar no disco." -Action undo -Target 'sysmain-manual' -ActionLabel 'Desfazer'))
    }
    try {
        $hosts = Get-Content -LiteralPath "$env:windir\System32\drivers\etc\hosts" -ErrorAction Stop | Where-Object { $_ -notmatch '^\s*#' -and $_ -match '(windowsupdate|update\.microsoft|delivery\.mp\.microsoft|wustat)' }
        if (@($hosts).Count -gt 0) {
            $harmCount++
            $f.Add((New-AstraFinding -Id 'hosts-wu' -Severity 'media' -Harmful -Title 'Arquivo hosts bloqueando o Windows Update' -Reason "Há $(@($hosts).Count) linha(s) no arquivo hosts apontando servidores de atualização da Microsoft para lugar nenhum. Isso impede atualizações de segurança. Apague essas linhas no Bloco de Notas (abra como administrador)." -Action run -Target "$env:windir\System32\drivers\etc" -ActionLabel 'Abrir pasta'))
        }
    } catch { }
    if ($harmCount -eq 0) { $ok.Add("Nenhuma configuração prejudicial encontrada ($($fixes.Count + 4) verificações).") }

    # Novidades que dependem da máquina
    if (-not $isWin11) { [void]$covered.Add('windowed-optimizations'); [void]$covered.Add('end-task-taskbar') }
    if ($laptop) { [void]$covered.Add('power-throttling-off') }
    elseif ($dedicated.Count -gt 0) {
        & $addTweak 'power-throttling-off' 'baixa' 'Desativar a limitação de energia dos processos' 'Em desktop não há bateria para poupar. Sem o Power Throttling, programas em segundo plano (como Discord e OBS durante o jogo) não têm a CPU reduzida.'
    }
    if ($isWin11 -and $dedicated.Count -gt 0) {
        & $addTweak 'windowed-optimizations' 'baixa' 'Ativar otimizações para jogos em janela' 'No Windows 11, jogos em janela ou sem bordas passam a ter latência parecida com a tela cheia.'
    }

    # ---------- Demais otimizações recomendadas ainda desligadas ----------
    foreach ($t in $Tweaks) {
        if ($covered.Contains($t.id) -or $st[$t.id]) { continue }
        if (@($t.presets) -notcontains 'recomendado') { continue }
        $sev = if ($t.impact -in 'Alto', 'Médio') { 'media' } else { 'baixa' }
        $f.Add((New-AstraFinding -Id $t.id -Severity $sev -Title $t.name -Reason $t.description -Action tweak -Target $t.id -ActionLabel 'Aplicar'))
    }
    $activeCount = @($Tweaks | Where-Object { -not $_.fix -and $st[$_.id] }).Count
    if ($activeCount -gt 0) { $ok.Add("$activeCount otimizações do Astra já estão ativas.") }

    # ---------- Pontuação de saúde ----------
    $penalty = 0
    foreach ($x in $f) { switch ($x.Severity) { 'alta' { $penalty += 10 } 'media' { $penalty += 4 } 'baixa' { $penalty += 1 } } }
    $score = [math]::Max(5, 100 - $penalty)
    $order = @{ alta = 0; media = 1; baixa = 2; info = 3 }
    $sorted = @($f | Sort-Object { if ($_.Harmful) { -1 } else { $order[$_.Severity] } }, { $order[$_.Severity] })

    Write-AstraLog "Diagnóstico concluído: $($sorted.Count) ponto(s) para revisar." 'OK'
    return @{ Facts = $facts; Findings = $sorted; Ok = @($ok); Score = $score; Status = $st; Time = (Get-Date).ToString('HH:mm') }
}
