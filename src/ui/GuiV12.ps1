# Astra Cleaner Optimizations - tela da v1.2: FPS e latência (checagem para jogos)

$Script:JobGameCheck = @'
Get-AstraGameCheck
'@
$Script:JobSetHz = @'
param($Device, $Hz)
Set-AstraDisplayHz -Device $Device -Hz $Hz
Get-AstraGameCheck
'@
$Script:JobNvLatency = @'
param($Restore)
[void](Set-AstraNvidiaLatency -Restore:$Restore)
Get-AstraGameCheck
'@
$Script:JobMsi = @'
param($Devices)
[void](Enable-AstraMsi -Devices $Devices)
Get-AstraGameCheck
'@

function Start-AstraGameCheck {
    if ($Script:Job) { return }
    $Script:GameLoading = $true
    Show-AstraGameCheck $Script:GameData
    Start-AstraJob -Code $Script:JobGameCheck -OnComplete { param($r) $Script:GameLoading = $false; if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData }
}

function New-AstraCheckRow {
    param([string]$Level, [string]$Title, [string]$Detail = '', [string]$Help = '', [object[]]$Buttons = @())
    $meta = switch ($Level) {
        'ok' { @(0xE73E, '#4ADE80', 'normal') }
        'warn' { @(0xE7BA, '#FACC15', 'improve') }
        'bad' { @(0xE783, '#F87171', 'problem') }
        default { @(0xE946, '#93C5FD', 'normal') }
    }
    $row = New-AstraRow -Tone $meta[2]
    $row.Padding = New-AstraThickness 16 12 16 12
    $g = New-AstraGrid @('auto', '1', 'auto')
    $ic = New-AstraIconTile -Glyph $meta[0] -Color $meta[1] -Size 34
    $ic.Margin = New-AstraThickness 0 0 14 0
    [void]$g.Children.Add($ic)
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($sp, 1)
    [void]$sp.Children.Add((New-AstraText -Text $Title -Size 14 -Bold))
    if ($Detail) { $d = New-AstraText -Text $Detail -Size 12 -Color '#9A9AA3' -Wrap; $d.Margin = New-AstraThickness 0 3 0 0; [void]$sp.Children.Add($d) }
    if ($Help) { $h = New-AstraText -Text $Help -Size 11.5 -Color '#7D8BA8' -Wrap; $h.Margin = New-AstraThickness 0 6 0 0; [void]$sp.Children.Add($h) }
    [void]$g.Children.Add($sp)
    if ($Buttons.Count) {
        $bs = New-Object System.Windows.Controls.StackPanel
        $bs.Orientation = 'Horizontal'
        $bs.VerticalAlignment = 'Center'
        $bs.Margin = New-AstraThickness 12 0 0 0
        [System.Windows.Controls.Grid]::SetColumn($bs, 2)
        foreach ($b in $Buttons) { [void]$bs.Children.Add($b); $Script:ToolButtons += $b }
        [void]$g.Children.Add($bs)
    }
    $row.Child = $g
    return $row
}

function Get-AstraXmpName {
    param([string]$Board, [string]$Cpu)
    $amd = $Cpu -match 'AMD|Ryzen'
    switch -Regex ($Board) {
        'ASUS' { return $(if ($amd) { 'D.O.C.P. ou EXPO (em Ai Tweaker > Ai Overclock Tuner)' } else { 'XMP (em Ai Tweaker > Ai Overclock Tuner)' }) }
        'Micro-Star|MSI' { return 'A-XMP ou EXPO (botão no topo da tela inicial da BIOS)' }
        'Gigabyte' { return 'XMP/EXPO (em Tweaker > Extreme Memory Profile)' }
        'ASRock' { return 'XMP/EXPO (em OC Tweaker > DRAM Profile)' }
    }
    return 'XMP (Intel) ou DOCP/EXPO (AMD), normalmente na seção de memória ou overclock'
}

function Show-AstraGameCheck {
    param($R)
    $p = $Script:UI['GamePanel']
    $p.Children.Clear()
    if ($Script:GameLoading -and -not $R) { Add-AstraPanelNote $p 'Verificando memória, monitores, placa de vídeo e latência...'; return }
    if (-not $R) { Add-AstraPanelNote $p 'Clique em Verificar.'; return }
    $warns = 0
    [void]$p.Children.Add((New-AstraGameAllCard $R))

    # ---- Ganhos grandes ----
    Add-AstraPanelHeader $p 'Ganhos grandes de FPS'
    $ram = $R['Ram']
    if ($ram) {
        $xmpName = Get-AstraXmpName $R['Board'] $R['Cpu']
        $bios = New-AstraDlButton 'Reiniciar na BIOS' 'Ghost' $null {
            Show-AstraDialog -Title 'Reiniciar direto na BIOS?' -OkText 'Reiniciar agora' -Glyph 0xE777 -Text 'O PC reinicia em 5 segundos e abre a BIOS (UEFI). Salve seus trabalhos antes. Na BIOS, ligue o perfil de memória, salve com F10 e confirme.' -Action @{ Kind = 'custom'; Run = { param($a) Start-Process shutdown.exe -ArgumentList '/r /fw /t 5' -WindowStyle Hidden } }
        }
        $howTo = "Como ligar: reinicie e entre na BIOS (botão Reiniciar na BIOS ao lado, ou aperte Del/F2 ao ligar). Procure $xmpName, escolha o Perfil 1, salve com F10 e confirme. Se o PC não ligar depois, ele volta sozinho depois de 3 tentativas, ou limpe a CMOS."
        if ($ram.Rated -gt 0 -and $ram.Current -lt ($ram.Rated - 100)) {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title "RAM sem XMP/EXPO: $($ram.Current) MHz, mas o kit é de $($ram.Rated) MHz" -Detail "Sua memória ($($ram.Type), $($ram.TotalGb) GB) está rodando na velocidade básica. Em processadores Ryzen, ligar o perfil costuma dar de 5 a 20% mais FPS e frametime mais estável. É o maior ganho grátis possível." -Help $howTo -Buttons @($bios)))
        } elseif ($ram.Rated -eq 0 -and $ram.Type -eq 'DDR4' -and $ram.Current -le 2666) {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title "RAM a $($ram.Current) MHz: provavelmente sem XMP/EXPO" -Detail "Quase todo kit DDR4 para jogos é de 3000 a 3600 MHz. Confira a etiqueta do pente ($(@($ram.Parts) -join ', ')). Se for maior que $($ram.Current), ligue o perfil na BIOS." -Help $howTo -Buttons @($bios)))
        } else {
            $rt = if ($ram.Rated -gt 0) { " (o kit é de $($ram.Rated) MHz)" } else { '' }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title "RAM na velocidade certa: $($ram.Current) MHz $($ram.Type)$rt" -Detail "$($ram.TotalGb) GB · $(@($ram.Parts) -join ', ')"))
        }
        if ($ram.Count -eq 1) {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title 'Só 1 pente de memória: single channel' -Detail 'Com um pente só, a memória trabalha com metade da banda. Em Ryzen isso pode custar de 15 a 30% de FPS em muitos jogos. Colocar um segundo pente igual (mesmo modelo e tamanho) é o upgrade mais barato que existe para jogos.'))
        } elseif ($ram.SameChannel) {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title 'Os pentes estão no mesmo canal' -Detail "Slots usados: $(@($ram.Slots) -join ', '). Assim a memória fica em single channel. Desligue o PC e mude um pente de lugar: com 2 pentes, quase todas as placas pedem os slots A2 e B2 (o 2º e o 4º a partir do processador). Confira no manual da placa." ))
        } else {
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title "Memória em dual channel ($($ram.Count) pentes)" -Detail "Slots: $(@($ram.Slots) -join ', ')"))
        }
    }
    $maxHz = 0
    foreach ($d in @($R['Displays'])) {
        if ($d.MaxHz -gt $maxHz) { $maxHz = $d.MaxHz }
        $name = if ($d.Monitor -and $d.Monitor -notmatch 'Generic|Gen.rico') { $d.Monitor } else { "Monitor $($d.Device -replace '^\\\\\.\\', '')" }
        $res = "$($d.Width)x$($d.Height)"
        if ($d.MaxHz -gt $d.Hz) {
            $warns++
            $b = New-AstraDlButton "Usar $($d.MaxHz) Hz" 'Primary' $d {
                param($s, $e)
                $x = $s.Tag
                Start-AstraJob -Code $Script:JobSetHz -Arguments @([string]$x.Device, [int]$x.MaxHz) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData }
            }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title "$name está a $($d.Hz) Hz, mas aceita $($d.MaxHz) Hz" -Detail "Você está vendo menos quadros do que o monitor consegue mostrar, e isso aumenta o input lag. Em $res, o máximo oferecido é $($d.MaxHz) Hz." -Buttons @($b)))
        } elseif ($d.EdidHz -gt ($d.MaxHz + 5)) {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title "$name suporta $($d.EdidHz) Hz, mas o Windows só oferece $($d.MaxHz) Hz" -Detail 'Quase sempre é o cabo ou a entrada: use DisplayPort (ou HDMI 2.0 ou mais novo) e ligue o cabo na placa de vídeo, não na placa-mãe. Depois clique em Verificar de novo.'))
        } else {
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title "$name em $($d.Hz) Hz, o máximo disponível" -Detail "$res · ligado em $($d.Adapter)"))
        }
        if ($R['Nvidia'] -and $d.Adapter -and $d.Adapter -notmatch 'NVIDIA') {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title "$name está ligado em $($d.Adapter)" -Detail 'O cabo do monitor deve ir na placa de vídeo (as saídas mais baixas, na horizontal, atrás do PC), não nas saídas da placa-mãe. Na placa-mãe, os jogos podem rodar muito pior.'))
        }
    }
    foreach ($g in @($R['Gpu'])) {
        if ($g.MaxWidth -gt 0 -and $g.CurWidth -gt 0 -and $g.CurWidth -lt $g.MaxWidth) {
            $warns++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title "$($g.Name) rodando em x$($g.CurWidth) (deveria ser x$($g.MaxWidth))" -Detail 'A placa de vídeo está com menos vias PCIe do que suporta. Causas comuns: está no slot de baixo (que costuma ser x4), mal encaixada ou com poeira no contato. Coloque no primeiro slot grande, mais perto do processador.'))
        } elseif ($g.CurWidth -gt 0) {
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title "$($g.Name): PCIe x$($g.CurWidth) de x$($g.MaxWidth)" -Detail "Geração atual $($g.CurGen) (máxima $($g.MaxGen)). A geração cai em repouso para economizar energia, isso é normal."))
        }
    }
    if ($maxHz -gt 0) {
        $cap = [math]::Max(30, $maxHz - 3)
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title "Limite de FPS recomendado: $cap FPS (monitor de $maxHz Hz)" -Detail "Com G-Sync ou FreeSync ligado, limite o FPS um pouco abaixo da taxa do monitor ($cap) e desligue o V-Sync no jogo: some o tearing sem o atraso do V-Sync. Sem G-Sync/FreeSync em jogos competitivos, deixe o FPS livre e use o NVIDIA Reflex se o jogo tiver." -Help 'Onde limitar: no próprio jogo (melhor), ou no Painel de Controle da NVIDIA > Gerenciar configurações 3D > Taxa de quadros máxima.'))
    }

    # ---- Latência ----
    Add-AstraPanelHeader $p 'Input lag e frametime'
    if ($R['Nvidia']) {
        $bA = New-AstraDlButton $(if ($R['NvidiaApplied']) { 'Aplicar de novo' } else { 'Aplicar' }) 'Primary' $null {
            Show-AstraDialog -Title 'Aplicar o perfil NVIDIA de baixa latência?' -OkText 'Aplicar' -Glyph 0xE7FC -Text 'O Astra baixa o NVIDIA Profile Inspector do GitHub oficial do autor (Orbmu2k), salva um backup das suas configurações personalizadas e aplica no perfil global: energia em "Preferir desempenho máximo", modo de baixa latência Ultra, 1 quadro pré-renderizado e filtragem de textura em alto desempenho. O Profile Inspector não tem assinatura digital: o Astra só baixa ele direto de github.com. Dá para voltar ao padrão aqui mesmo.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraJob -Code $Script:JobNvLatency -Arguments @($false) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData } } }
        }
        $btns = @($bA)
        if ($R['NvidiaApplied']) {
            $bR = New-AstraDlButton 'Voltar ao padrão' 'Ghost' $null { Start-AstraJob -Code $Script:JobNvLatency -Arguments @($true) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData } }
            $btns = @($bR, $bA)
        } else { $warns++ }
        [void]$p.Children.Add((New-AstraCheckRow -Level $(if ($R['NvidiaApplied']) { 'ok' } else { 'warn' }) -Title $(if ($R['NvidiaApplied']) { 'Perfil NVIDIA de baixa latência aplicado' } else { 'Configurações da NVIDIA para baixa latência' }) -Detail 'Energia em desempenho máximo (a placa não baixa o clock no meio do jogo), modo de baixa latência Ultra e 1 quadro pré-renderizado (menos input lag quando a placa está no limite) e filtragem de textura em alto desempenho.' -Help 'Em jogos com NVIDIA Reflex (Valorant, CS2, Fortnite, Apex, Warzone...), ligue o Reflex dentro do jogo: ele é ainda melhor e substitui o modo Ultra.' -Buttons $btns))
    }
    $msiOff = @($R['Msi'] | Where-Object { -not $_.On -and $_.CanSet })
    foreach ($m in @($R['Msi'])) {
        $lv = if ($m.On) { 'ok' } elseif ($m.CanSet) { 'warn' } else { 'info' }
        $tt = if ($m.On) { "Modo MSI ligado: $($m.Name)" } else { "Modo MSI desligado: $($m.Name)" }
        $dt = if ($m.On) { "$($m.Class) usando interrupções MSI, com menos latência." } elseif ($m.CanSet) { "$($m.Class) usando interrupções antigas (por linha). O modo MSI reduz a latência de interrupção e pode diminuir micro-travadas. Pede reinício. Pode ser desfeito em Desfazer mudanças." } else { 'Este dispositivo não expõe a opção de MSI.' }
        [void]$p.Children.Add((New-AstraCheckRow -Level $lv -Title $tt -Detail $dt))
    }
    if ($msiOff.Count -gt 0) {
        $warns++
        $bM = New-AstraDlButton "Ligar modo MSI ($($msiOff.Count))" 'Primary' $null {
            $devs = @($Script:GameData['Msi'] | Where-Object { -not $_.On -and $_.CanSet })
            Show-AstraDialog -Title 'Ligar o modo MSI?' -OkText 'Ligar' -Glyph 0xE964 -Text "Liga o modo MSI em $($devs.Count) dispositivo(s). O valor anterior fica salvo e pode ser desfeito em Desfazer mudanças. Recomendo criar um ponto de restauração antes (Ferramentas): em casos raros um dispositivo não funciona bem com MSI, e o ponto de restauração resolve. Reinicie o PC depois." -Action @{ Kind = 'custom'; Devs = $devs; Run = { param($a) Start-AstraJob -Code $Script:JobMsi -Arguments @(, [object[]]$a.Devs) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Build-AstraHistory; Show-AstraGameCheck $Script:GameData; Show-AstraDialog -Info -Glyph 0xE777 -OkText 'Entendi' -Title 'Reinicie o PC' -Text 'O modo MSI só passa a valer depois de reiniciar.' } } }
        }
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Ligar o modo MSI onde ainda falta' -Buttons @($bM)))
    }

    $warns += Add-AstraGameV15 $p $R
    $warns += Add-AstraGameV16 $p $R

    # ---- Prioridade por jogo ----
    Add-AstraPanelHeader $p 'Prioridade fixa por jogo'
    $bAdd = New-AstraDlButton 'Adicionar jogo' 'Primary' $null { Request-AstraGamePriorityAdd }
    [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Abrir jogos sempre com prioridade alta de CPU' -Detail 'Escolha o .exe do jogo e o próprio Windows passa a abrir ele sempre com prioridade Alta de CPU, na placa de vídeo de alto desempenho e sem as "otimizações de tela cheia" (menos input lag em jogos DirectX 9/11). Não precisa do Astra aberto.' -Help 'Escolha o executável do jogo em si (ex.: cs2.exe, VALORANT-Win64-Shipping.exe, FortniteClient-Win64-Shipping.exe), não o launcher. Vale a partir da próxima vez que o jogo abrir.' -Buttons @($bAdd)))
    foreach ($g in @(Get-AstraGamePriorities)) {
        $bRm = New-AstraDlButton 'Remover' 'Ghost' $g.Exe { param($s, $e) Remove-AstraGamePriority -Exe ([string]$s.Tag); Show-AstraGameCheck $Script:GameData }
        $bLv = New-AstraDlButton $(if ($g.Level -eq 3) { 'Usar Acima do normal' } else { 'Usar Alta' }) 'Ghost' $g {
            param($s, $e)
            $x = $s.Tag
            $path = if ($x.Path) { $x.Path } else { $x.Exe }
            try { Set-AstraGamePriority -ExePath $path -Level $(if ($x.Level -eq 3) { 6 } else { 3 }) } catch { Write-AstraLog $_.Exception.Message 'ERRO' }
            Show-AstraGameCheck $Script:GameData
        }
        $det = if ($g.Path) { $g.Path } elseif ($g.ByAstra) { '' } else { 'Configurado fora do Astra.' }
        if ($g.Extras) { $det += " · GPU de alto desempenho · tela cheia sem otimizações$(if ($R['GpuCount'] -le 1) { ' (a escolha de GPU só muda algo em PCs com duas placas)' })" }
        elseif ($g.Path) { $det += ' · Clique em Usar Alta/Acima do normal para também aplicar GPU e tela cheia.' }
        [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title "$($g.Exe): prioridade $($g.LevelName)" -Detail $det -Buttons @($bLv, $bRm)))
    }

    # ---- Windows ----
    Add-AstraPanelHeader $p 'Ajustes do Windows para jogos'
    $ids = @($Script:GameWinIds | Where-Object { $_ -ne 'usb-power' })
    $miss = @()
    foreach ($id in $ids) {
        $t = $Script:AllTweaks | Where-Object { $_.id -eq $id } | Select-Object -First 1
        if (-not $t) { continue }
        $on = $Script:LastStatus -and $Script:LastStatus[$id]
        if (-not $on) { $miss += $id }
        [void]$p.Children.Add((New-AstraCheckRow -Level $(if ($on) { 'ok' } else { 'warn' }) -Title $t.name -Detail $(if ($on) { 'Ligado.' } else { $t.description })))
    }
    if ($miss.Count -gt 0) {
        $warns++
        $bT = New-AstraDlButton "Aplicar os $($miss.Count) que faltam" 'Primary' $miss {
            param($s, $e)
            $x = @($s.Tag)
            Show-AstraDialog -Title "Aplicar $($x.Count) ajuste(s) para jogos?" -OkText 'Aplicar' -Text 'O estado atual de cada item fica salvo para você desfazer depois em Desfazer mudanças.' -Action @{ Kind = 'apply'; Ids = $x; RestorePoint = [bool]$Script:RestorePref }
        }
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Ligar todos os ajustes de jogos que faltam' -Buttons @($bT)))
    }
    $Script:UI['GameSummary'].Text = if ($warns -eq 0) { 'Tudo certo: seu PC está configurado para o melhor FPS e a menor latência.' } elseif ($warns -eq 1) { 'Encontrei 1 ponto que pode melhorar o FPS ou o input lag.' } else { "Encontrei $warns pontos que podem melhorar o FPS ou o input lag." }
    if ($warns -gt 0) { Set-AstraNavBadge 'Game' ([string]$warns) -Bg '#422006' -Fg '#FDE68A' -Tip 'Pontos para melhorar o FPS e o input lag' } else { Set-AstraNavBadge 'Game' '' }
    Start-AstraStagger $p -Max 12 -StepMs 30 -StartMs 0
}

function Request-AstraGamePriorityAdd {
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Filter = 'Jogo (*.exe)|*.exe'
    $dlg.Multiselect = $true
    $dlg.Title = 'Escolha o .exe do jogo'
    $c = @(Get-AstraSteamCommon) | Select-Object -First 1
    if ($c) { $dlg.InitialDirectory = $c }
    if (-not $dlg.ShowDialog()) { return }
    $ok = @(); $err = @()
    foreach ($f in @($dlg.FileNames)) {
        try { Set-AstraGamePriority -ExePath $f -Level 3; $ok += [System.IO.Path]::GetFileName($f) } catch { $err += $_.Exception.Message }
    }
    Show-AstraGameCheck $Script:GameData
    if ($err.Count) { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não adicionado' -Text ($err -join ' ') }
    elseif ($ok.Count) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'Entendi' -Title 'Prioridade fixada' -Text "$($ok -join ', ') vai abrir sempre com prioridade Alta. Se o jogo já estiver aberto, feche e abra de novo." }
}

function Initialize-AstraV12 {
    $Script:GameData = $null
    $Script:GameLoading = $false
    $Script:UI['NavGame'].Add_Checked({ Show-AstraPage 'Game' })
    $Script:UI['BtnGameCheck'].Add_Click({ Start-AstraGameCheck })
}
