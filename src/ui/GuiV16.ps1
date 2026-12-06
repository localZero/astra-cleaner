# Astra Cleaner Optimizations - tela da v1.6: tudo pronto para jogar, Discord/Steam, configs dos jogos, dispositivos e LatencyMon

$Script:JobGameAll = @'
param($Ids, $Net, $Audio, $Disk, $Pagefile, $Nvidia, $Msi, $Hz)
Invoke-AstraGameAll -Ids $Ids -Net $Net -Audio $Audio -Disk $Disk -Pagefile $Pagefile -Nvidia $Nvidia -Msi $Msi -Hz $Hz
'@
$Script:JobDiscord = @'
param($Enabled)
[void](Set-AstraDiscordHw -Enabled $Enabled)
Get-AstraGameCheck
'@
$Script:JobFortnite = @'
param($Restore)
Set-AstraFortnitePerf -Restore:$Restore | Out-Null
Get-AstraGameCheck
'@
$Script:JobIdleDevices = @'
Get-AstraIdleDevices
'@
$Script:JobDevicesOff = @'
param($Ids)
Disable-AstraDevices -Ids $Ids
'@
$Script:JobDevicesOn = @'
Enable-AstraDevices
'@

$Script:GameWinIds = @('game-dvr', 'overlays-off', 'game-mode', 'game-priority', 'hags', 'power-ultimate', 'power-throttling-off', 'network-throttling', 'mouse-accel', 'sticky-keys', 'filter-keys', 'keyboard-fast', 'usb-power', 'windowed-optimizations', 'background-apps', 'background-apps-all', 'timer-global', 'cpu-foreground', 'visual-performance')

# O que o botão "Tudo pronto para jogar" faria agora
function Get-AstraGameAllPlan {
    param($R)
    $plan = [ordered]@{ Ids = @(); Net = $false; Audio = $false; Disk = $false; Pagefile = ''; Nvidia = $false; Msi = @(); Hz = @(); Lines = @() }
    foreach ($d in @($R['Displays'])) { if ($d.MaxHz -gt $d.Hz) { $plan.Hz += $d; $plan.Lines += "Monitor de $($d.Hz) para $($d.MaxHz) Hz" } }
    $ids = @($Script:GameWinIds)
    if ($R['Nvidia']) { $ids += 'nv-telemetry' }
    foreach ($id in $ids) {
        $t = $Script:AllTweaks | Where-Object { $_.id -eq $id } | Select-Object -First 1
        if ($t -and -not ($Script:LastStatus -and $Script:LastStatus[$id])) { $plan.Ids += $id }
    }
    if ($plan.Ids.Count) { $plan.Lines += "$($plan.Ids.Count) ajuste(s) do Windows para jogos" }
    if ($R['Net'] -and $R['Net']['Count'] -gt 0 -and -not $R['Net']['On']) { $plan.Net = $true; $plan.Lines += 'Rede para jogos' }
    if ($R['Audio'] -and $R['Audio']['Pending'] -gt 0) { $plan.Audio = $true; $plan.Lines += 'Áudio em 48 kHz e sem aprimoramentos' }
    if ($R['Disk'] -and ($R['Disk'].Trim -eq $false -or -not $R['Disk'].TaskOn)) { $plan.Disk = $true; $plan.Lines += 'TRIM e otimização de discos' }
    if ($R['Pagefile'] -and $R['Pagefile'].Status -ne 'ok') { $plan.Pagefile = [string]$R['Pagefile'].Best; $plan.Lines += "Arquivo de paginação no $($plan.Pagefile)" }
    if ($R['Nvidia'] -and -not $R['NvidiaApplied']) { $plan.Nvidia = $true; $plan.Lines += 'Perfil NVIDIA de baixa latência' }
    $plan.Msi = @($R['Msi'] | Where-Object { -not $_.On -and $_.CanSet })
    if ($plan.Msi.Count) { $plan.Lines += "Modo MSI em $($plan.Msi.Count) dispositivo(s)" }
    if ($plan.Lines.Count) { $plan.Lines += 'Limpar temporários e liberar a RAM em espera' }
    return $plan
}

function New-AstraGameAllCard {
    param($R)
    $plan = Get-AstraGameAllPlan $R
    $card = New-Object System.Windows.Controls.Border
    $card.CornerRadius = New-Object System.Windows.CornerRadius(16)
    $card.Background = New-AstraBrush $(if ($plan.Lines.Count) { '#0F1A12' } else { '#101014' })
    $card.BorderBrush = New-AstraBrush $(if ($plan.Lines.Count) { '#166534' } else { '#27272A' })
    $card.BorderThickness = New-AstraThickness 1 1 1 1
    $card.Padding = New-AstraThickness 20 16 20 16
    $card.Margin = New-AstraThickness 0 0 0 6
    $g = New-AstraGrid @('1', 'auto')
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.VerticalAlignment = 'Center'
    [void]$sp.Children.Add((New-AstraText -Text $(if ($plan.Lines.Count) { 'Deixar tudo pronto para jogar' } else { 'Tudo pronto para jogar' }) -Size 16 -Bold -Color $(if ($plan.Lines.Count) { '#BBF7D0' } else { '#E4E4E7' })))
    $t = if ($plan.Lines.Count) { "Aplica de uma vez $($plan.Lines.Count) item(ns) recomendados desta página: $($plan.Lines -join ' · '). Cria um ponto de restauração antes. Não mexe em nada da parte Avançado (cuidado)." } else { 'Tudo o que é recomendado nesta página já está aplicado. O que sobrou abaixo depende de você (BIOS, cabos) ou é opcional.' }
    $d = New-AstraText -Text $t -Size 12 -Color '#A1A1AA' -Wrap
    $d.Margin = New-AstraThickness 0 4 16 0
    [void]$sp.Children.Add($d)
    [void]$g.Children.Add($sp)
    if ($plan.Lines.Count) {
        $b = New-AstraDlButton 'Aplicar tudo' 'Primary' $plan {
            param($s, $e)
            $x = $s.Tag
            Show-AstraDialog -Title 'Deixar tudo pronto para jogar?' -OkText 'Aplicar tudo' -Glyph 0xE7FC -Text "Vou criar um ponto de restauração e aplicar: $($x.Lines -join '; '). Leva de 1 a 3 minutos. Tudo pode ser desfeito em Desfazer mudanças. Reinicie o PC no final." -Action @{ Kind = 'custom'; Plan = $x; Run = {
                    param($a)
                    $p = $a.Plan
                    $Script:DiagStale = $true
                    Start-AstraJob -Code $Script:JobGameAll -Arguments @([string[]]$p.Ids, [bool]$p.Net, [bool]$p.Audio, [bool]$p.Disk, [string]$p.Pagefile, [bool]$p.Nvidia, [object[]]$p.Msi, [object[]]$p.Hz) -OnComplete {
                        param($x)
                        if ($x -and $x['Check']) { $Script:GameData = $x['Check'] }
                        Build-AstraHistory
                        Start-AstraStatusRefresh
                        Show-AstraGameCheck $Script:GameData
                        Show-AstraDialog -Info -Glyph 0xE73E -OkText 'Entendi' -Title 'Pronto para jogar' -Text "$(if ($x) { "Aplicado: $(@($x['Done']) -join '; ')." } else { 'Veja os detalhes em Atividade.' }) Reinicie o PC para tudo valer."
                    }
                }
            }
        }
        $b.Padding = New-AstraThickness 20 10 20 10
        [System.Windows.Controls.Grid]::SetColumn($b, 1)
        [void]$g.Children.Add($b)
    }
    $card.Child = $g
    return $card
}

# Seções extras da página FPS e latência. Devolve quantos pontos de melhoria encontrou.
function Add-AstraGameV16 {
    param($p, $R)
    $w = 0
    $l = $R['Launchers']
    if ($l -and ($l.Discord -or $l.Steam)) {
        Add-AstraPanelHeader $p 'Programas que ficam abertos junto com o jogo'
        if ($l.Discord) {
            if ($l.DiscordHw) {
                $w++
                $b = New-AstraDlButton 'Desligar' 'Primary' $null {
                    Show-AstraDialog -Title 'Desligar a aceleração de hardware do Discord?' -OkText 'Desligar' -Glyph 0xE7F4 -Text 'O Discord vai ser fechado e a configuração mudada. Ele para de usar a placa de vídeo, que fica livre para o jogo. O Discord passa a usar um pouco mais de processador. Abra o Discord de novo depois. Dá para religar aqui.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraJob -Code $Script:JobDiscord -Arguments @($false) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData } } }
                }
                [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title 'Discord usando a placa de vídeo' -Detail 'Com a aceleração de hardware ligada, o Discord disputa a GPU com o jogo, principalmente em chamada com vídeo ou transmissão.' -Help 'Desligue também o overlay do Discord: Configurações > Overlay do jogo > desmarque "Ativar overlay no jogo". O Discord não deixa mudar isso por fora.' -Buttons @($b)))
            } else {
                $b = New-AstraDlButton 'Religar' 'Ghost' $null { Start-AstraJob -Code $Script:JobDiscord -Arguments @($true) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData } }
                [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Discord sem aceleração de hardware' -Help 'Confira também: Configurações > Overlay do jogo > desmarcado.' -Buttons @($b)))
            }
        }
        if ($l.Steam) {
            $b = New-AstraDlButton 'Abrir configurações da Steam' 'Ghost' $null { Start-Process 'steam://open/settings' }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Steam mais leve' -Detail 'A Steam guarda essas opções na conta e não deixa mudar por fora, então são 3 cliques: Configurações > Interface: desmarque "Aceleração por GPU nas visualizações web" e "Rolagem suave". Configurações > Durante o jogo: desmarque "Ativar o Steam Overlay" se não usa. Feche e abra a Steam.' -Buttons @($b)))
        }
    }

    Add-AstraPanelHeader $p 'Configurações dentro dos jogos'
    $ig = $R['InGame']
    $any = $false
    if ($ig -and $ig.Fortnite) {
        $any = $true
        $btn = @()
        if ($ig.FortnitePerf) {
            if ($ig.FortniteBackup) { $btn += New-AstraDlButton 'Restaurar original' 'Ghost' $null { Start-AstraJob -Code $Script:JobFortnite -Arguments @($true) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData } } }
        } else {
            $w++
            $btn += New-AstraDlButton 'Aplicar' 'Primary' $null { Start-AstraJob -Code $Script:JobFortnite -Arguments @($false) -OnComplete { param($r) if ($r) { $Script:GameData = $r }; Show-AstraGameCheck $Script:GameData } }
        }
        [void]$p.Children.Add((New-AstraCheckRow -Level $(if ($ig.FortnitePerf) { 'ok' } else { 'warn' }) -Title $(if ($ig.FortnitePerf) { 'Fortnite no modo Desempenho' } else { 'Fortnite: ligar o modo Desempenho' }) -Detail 'O modo Desempenho é o que mais dá FPS no Fortnite, principalmente em placas como a sua. O Astra também desliga V-Sync, desfoque de movimento e grama, e guarda o arquivo original. Feche o Fortnite antes.' -Help 'No jogo: NVIDIA Reflex em "Ligado + Impulso", limite de FPS igual ou um pouco abaixo da taxa do monitor, distância de visão Média/Distante.' -Buttons $btn))
    }
    if ($ig -and $ig.Cs2) {
        $any = $true
        $b = New-AstraDlButton 'Copiar opções' 'Ghost' $null { [System.Windows.Clipboard]::SetText('-novid -fullscreen +fps_max 0'); Show-AstraDialog -Info -Glyph 0xE8C8 -OkText 'OK' -Title 'Copiado' -Text 'Na Steam: botão direito no CS2 > Propriedades > Geral > Opções de inicialização, e cole.' }
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'CS2: configurações recomendadas' -Detail 'Opções de inicialização: -novid -fullscreen +fps_max 0 (sem vídeo de abertura, tela cheia e FPS livre).' -Help 'No jogo > Vídeo: Modo de exibição Tela cheia, NVIDIA Reflex "Ligado + Impulso", Sincronização vertical desligada, Antisserrilhamento MSAA 2x ou nenhum, Sombras de Baixa a Média, Detalhes de texturas Baixo, Filtragem de texturas Bilinear, FidelityFX Super Resolution desligado (a não ser que precise de FPS).' -Buttons @($b)))
    }
    if ($ig -and $ig.Valorant) {
        $any = $true
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Valorant: configurações recomendadas' -Detail 'O Valorant salva as configurações na sua conta da Riot e apaga mudanças feitas por fora, então ajuste no jogo:' -Help 'Vídeo > Geral: Tela cheia, FPS limite um pouco acima da taxa do monitor. Gráficos: Renderização multithread LIGADA, Qualidade de material/textura/detalhes Baixa, Vinheta e V-Sync desligados, Antisserrilhamento MSAA 2x, Filtragem anisotrópica 2x, Melhorar nitidez/Bloom/Distorção/Sombras desligados, NVIDIA Reflex "Ligado + Impulso".'))
    }
    if ($ig -and $ig.Lol) {
        $any = $true
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'League of Legends: configurações recomendadas' -Detail 'O LoL também guarda as configurações na conta. Ajuste no jogo e no cliente:' -Help 'Jogo > Vídeo: Modo de janela Tela cheia, Limite de FPS sem limite ou 240, Sombras desligadas, Efeitos e Ambiente Baixo, Esperar sincronização vertical desligado, Antisserrilhamento desligado. Cliente > Configurações > Geral: marque "Ativar modo de baixa especificação" e "Fechar o cliente durante a partida".'))
    }
    if (-not $any) { [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Nenhum dos jogos conhecidos foi encontrado' -Detail 'O Astra tem configurações prontas para CS2, Valorant, Fortnite e League of Legends. Instale um deles e clique em Verificar de novo.')) }
    return $w
}

# ---------------- Página Compatibilidade (anti-cheat) ----------------
$Script:JobCompat = @'
Get-AstraAntiCheatState
'@
$Script:JobHvci = @'
param($On)
Set-AstraHvci -On $On
'@

function Start-AstraCompatCheck {
    if ($Script:Job) { return }
    $Script:CompatLoading = $true
    $p = $Script:UI['CompatPanel']; $p.Children.Clear()
    Add-AstraPanelNote $p 'Verificando TPM, Secure Boot, virtualização, Integridade de Memória e IOMMU...'
    Start-AstraJob -Code $Script:JobCompat -OnComplete { param($r) $Script:CompatLoading = $false; $Script:CompatData = $r; Show-AstraCompat }
}

# Um cartão por opção: nome, o que é, estado, quem exige e o que fazer
function New-AstraCompatCard {
    param([string]$Title, [string]$What, $On, [string]$Who, [string]$How = '', [object[]]$Buttons = @(), [string]$OnText = 'Ligado', [string]$OffText = 'Desligado', [int]$Glyph = 0xE72E)
    $card = New-Object System.Windows.Controls.Border
    $card.CornerRadius = New-Object System.Windows.CornerRadius(16)
    $card.Background = New-AstraBrush '#131315'
    $card.BorderBrush = New-AstraBrush $(if ($On -eq $true) { '#1F3A2A' } elseif ($On -eq $false) { '#3A2F14' } else { '#202023' })
    $card.BorderThickness = New-AstraThickness 1 1 1 1
    $card.Padding = New-AstraThickness 20 16 20 16
    $card.Margin = New-AstraThickness 0 0 0 10
    $g = New-AstraGrid @('auto', '1', 'auto')
    $ic = New-AstraIconTile -Glyph $Glyph -Color $(if ($On -eq $true) { '#4ADE80' } elseif ($On -eq $false) { '#FACC15' } else { '#A1A1AA' })
    $ic.VerticalAlignment = 'Top'
    [void]$g.Children.Add($ic)
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Margin = New-AstraThickness 16 0 16 0
    [System.Windows.Controls.Grid]::SetColumn($sp, 1)
    $hd = New-Object System.Windows.Controls.WrapPanel
    [void]$hd.Children.Add((New-AstraText -Text $Title -Size 15 -Bold))
    $st = New-AstraBadge -Text $(if ($On -eq $true) { $OnText } elseif ($On -eq $false) { $OffText } else { 'Não deu para ver' }) -Hex $(if ($On -eq $true) { '#4ADE80' } elseif ($On -eq $false) { '#FACC15' } else { '#A1A1AA' })
    $st.Margin = New-AstraThickness 10 2 0 0
    [void]$hd.Children.Add($st)
    [void]$sp.Children.Add($hd)
    $w = New-AstraText -Text $What -Size 12 -Color '#A1A1AA' -Wrap; $w.Margin = New-AstraThickness 0 5 0 0; [void]$sp.Children.Add($w)
    if ($Who) { $x = New-AstraText -Text "Quem pede: $Who" -Size 11.5 -Color '#7D8BA8' -Wrap; $x.Margin = New-AstraThickness 0 6 0 0; [void]$sp.Children.Add($x) }
    if ($How) { $y = New-AstraText -Text $How -Size 11.5 -Color '#D4D4D8' -Wrap; $y.Margin = New-AstraThickness 0 6 0 0; [void]$sp.Children.Add($y) }
    [void]$g.Children.Add($sp)
    if ($Buttons.Count) {
        $bs = New-Object System.Windows.Controls.StackPanel
        $bs.VerticalAlignment = 'Center'
        [System.Windows.Controls.Grid]::SetColumn($bs, 2)
        foreach ($b in $Buttons) { $b.Margin = New-AstraThickness 0 3 0 3; $b.HorizontalAlignment = 'Stretch'; [void]$bs.Children.Add($b) }
        [void]$g.Children.Add($bs)
    }
    $card.Child = $g
    return $card
}

function New-AstraBiosButton {
    return (New-AstraDlButton 'Reiniciar na BIOS' 'Ghost' $null {
            Show-AstraDialog -Title 'Reiniciar direto na BIOS?' -OkText 'Reiniciar agora' -Glyph 0xE777 -Text 'O PC reinicia em 5 segundos e abre a BIOS (UEFI). Salve seus trabalhos antes. Ligue a opção, salve com F10 e confirme.' -Action @{ Kind = 'custom'; Run = { param($a) Start-Process shutdown.exe -ArgumentList '/r /fw /t 5' -WindowStyle Hidden } }
        })
}

function Show-AstraCompat {
    $p = $Script:UI['CompatPanel']
    $p.Children.Clear()
    $ac = $Script:CompatData
    if (-not $ac) { Add-AstraPanelNote $p 'Não consegui ler o estado de segurança do PC. Veja Atividade.'; return }

    $intro = New-AstraText -Text 'O Vanguard (Valorant e League of Legends) e o anti-cheat do FACEIT podem recusar o PC se alguma destas opções estiver desligada. Cada jogo avisa o que exige: só mexa no que ele pedir. As que dependem da BIOS o Windows não consegue ligar sozinho, então o Astra explica onde fica.' -Size 12.5 -Color '#A1A1AA' -Wrap
    $intro.Margin = New-AstraThickness 2 0 0 14
    [void]$p.Children.Add($intro)

    # 1. Proteção do Astra
    $tg = New-AstraDlButton $(if ($ac.On) { 'Desligar' } else { 'Ligar' }) $(if ($ac.On) { 'Ghost' } else { 'Primary' }) (-not $ac.On) {
        param($s, $e)
        Set-AstraAntiCheatMode ([bool]$s.Tag)
        $Script:CompatData.On = [bool]$s.Tag
        Show-AstraCompat
        if ($Script:GameData) { Show-AstraGameCheck $Script:GameData }
    }
    $btns = @($tg)
    $how = ''
    if (@($ac.Conflicts).Count) {
        $names = (@($Script:AllTweaks | Where-Object { @($ac.Conflicts) -contains $_.id } | ForEach-Object { $_.name }) -join ', ')
        $how = "Atenção: já está aplicado neste PC: $names. Se algum jogo reclamar, clique em Desfazer."
        $btns += New-AstraDlButton 'Desfazer' 'Primary' @($ac.Conflicts) { param($s, $e) Show-AstraDialog -Title 'Desfazer para o anti-cheat?' -OkText 'Desfazer' -Glyph 0xE7A7 -Text 'Volta exatamente como era antes. Reinicie o PC depois.' -Action @{ Kind = 'undo'; Ids = @($s.Tag) } }
    }
    [void]$p.Children.Add((New-AstraCompatCard -Title 'Proteger contra ajustes que quebram anti-cheat' -What 'Quando ligado, o Astra se recusa a aplicar qualquer ajuste que possa fazer o anti-cheat bloquear o PC (hoje: desligar a Integridade de Memória), em qualquer lugar do app, inclusive no "Aplicar tudo".' -On ([bool]$ac.On) -Who 'recomendado para quem joga Valorant, LoL ou FACEIT' -How $how -Buttons $btns -Glyph 0xE83D))

    # 2. Windows 11
    [void]$p.Children.Add((New-AstraCompatCard -Title 'Windows 11' -What $(if ($ac.Win11) { 'Seu PC já está no Windows 11.' } else { 'Seu PC está no Windows 10. O suporte do Windows 10 acabou e alguns anti-cheats estão deixando de aceitar.' }) -On ([bool]$ac.Win11) -OnText 'Instalado' -OffText 'Windows 10' -Who 'FACEIT exige Windows 11 desde 14/10/2026' -How $(if ($ac.Win11) { '' } else { 'Para atualizar, o PC precisa de TPM 2.0 e Secure Boot (abaixo). Depois: Configurações > Windows Update, ou o Assistente de Instalação do Windows 11 no site da Microsoft.' }) -Glyph 0xE7F8))

    $biosAmd = 'Na BIOS (placa AMD): '
    # 3. TPM
    [void]$p.Children.Add((New-AstraCompatCard -Title "TPM $(if ($ac.TpmVer) { $ac.TpmVer } else { '2.0' })" -What 'Chip de segurança que guarda as chaves do Windows. No Ryzen ele já vem dentro do processador (fTPM): só precisa estar ligado.' -On $ac.Tpm -Who 'Vanguard e FACEIT; também é exigido pelo Windows 11' -How $(if ($ac.Tpm) { '' } else { $biosAmd + 'procure "AMD fTPM switch" ou "Firmware TPM" (em Advanced > AMD fTPM Configuration ou Security) e coloque em Enabled. Salve com F10.' }) -Buttons $(if ($ac.Tpm) { @() } else { @((New-AstraBiosButton)) }) -Glyph 0xE8D7))

    # 4. Secure Boot
    $sbHow = if ($ac.SecureBoot -eq $true) { '' } elseif ($null -eq $ac.SecureBoot) { 'O Windows foi instalado no modo antigo (Legacy/MBR), que não tem Secure Boot. É preciso converter o disco para GPT com o mbr2gpt do próprio Windows e trocar a BIOS para UEFI. Faça backup antes: se der errado o Windows não liga.' } else { $biosAmd + 'em Boot (ou Security) > Secure Boot, coloque em Enabled. Se pedir, desligue o CSM antes e escolha "Windows UEFI mode". Salve com F10.' }
    [void]$p.Children.Add((New-AstraCompatCard -Title 'Secure Boot' -What 'Garante que só programas assinados carregam antes do Windows, onde cheats de kernel tentam se esconder.' -On $(if ($null -eq $ac.SecureBoot) { $false } else { $ac.SecureBoot }) -OffText $(if ($null -eq $ac.SecureBoot) { 'Indisponível (Legacy)' } else { 'Desligado' }) -Who 'Vanguard e FACEIT; também é exigido pelo Windows 11' -How $sbHow -Buttons $(if ($ac.SecureBoot -eq $false) { @((New-AstraBiosButton)) } else { @() }) -Glyph 0xE72E))

    # 5. Virtualização
    [void]$p.Children.Add((New-AstraCompatCard -Title 'Virtualização do processador (SVM)' -What 'Recurso do processador usado pela Integridade de Memória (abaixo). Não muda o desempenho em jogos.' -On $ac.Virt -Who 'necessária para a Integridade de Memória' -How $(if ($ac.Virt -eq $false) { $biosAmd + 'em Advanced > CPU Configuration (ou OC > Advanced CPU), coloque "SVM Mode" em Enabled. Salve com F10.' } else { '' }) -Buttons $(if ($ac.Virt -eq $false) { @((New-AstraBiosButton)) } else { @() }) -Glyph 0xE950))

    # 6. Integridade de Memória (o Astra consegue ligar/desligar)
    $hv = [bool]($ac.Vbs -and $ac.Hvci)
    $hb = @()
    if ($hv) {
        if (-not $ac.On) { $hb += New-AstraDlButton 'Desligar' 'Ghost' $false { param($s, $e) Show-AstraDialog -Title 'Desligar a Integridade de Memória?' -OkText 'Desligar' -Glyph 0xE72E -Text 'Pode dar alguns % de FPS, mas o Vanguard e o FACEIT podem recusar o PC. Vale depois de reiniciar e pode ser desfeito.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraJob -Code $Script:JobHvci -Arguments @($false) -OnComplete { param($r) if ($r) { $Script:CompatData = $r }; Build-AstraHistory; Show-AstraCompat } } } } }
    } else {
        $hb += New-AstraDlButton 'Ligar' 'Primary' $true { param($s, $e) Show-AstraDialog -Title 'Ligar a Integridade de Memória?' -OkText 'Ligar' -Glyph 0xE72E -Text 'Liga o isolamento de núcleo (VBS/HVCI). Vale depois de reiniciar. Em placas novas custa de 0 a 5% de FPS. Se algum driver antigo for incompatível, o Windows avisa e não liga. Pode ser desfeito em Desfazer mudanças.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraJob -Code $Script:JobHvci -Arguments @($true) -OnComplete { param($r) if ($r) { $Script:CompatData = $r }; Build-AstraHistory; Show-AstraCompat; Show-AstraDialog -Info -Glyph 0xE777 -OkText 'Entendi' -Title 'Reinicie o PC' -Text 'A Integridade de Memória só liga depois de reiniciar.' } } } }
        $hb += New-AstraDlButton 'Abrir no Windows' 'Ghost' $null { Start-Process 'windowsdefender://coreisolation' }
    }
    [void]$p.Children.Add((New-AstraCompatCard -Title 'Integridade de Memória (VBS/HVCI)' -What 'Também chamada de Isolamento de núcleo. Impede drivers maliciosos de mexer no núcleo do Windows. O Astra consegue ligar e desligar esta sozinho.' -On $hv -Who 'Vanguard pode pedir; FACEIT exige VBS' -How $(if ($hv) { $(if ($ac.On) { 'Mantida ligada pela proteção acima.' } else { '' }) } elseif ($ac.Virt -eq $false) { 'Ligue primeiro a Virtualização (SVM), acima.' } else { '' }) -Buttons $hb -Glyph 0xE83D))

    # 7. IOMMU
    [void]$p.Children.Add((New-AstraCompatCard -Title 'IOMMU (proteção de memória contra dispositivos)' -What 'Impede que placas e dispositivos leiam a memória do jogo por fora, um tipo de cheat por hardware.' -On $ac.Iommu -OffText 'Não detectado' -Who 'FACEIT está passando a exigir aos poucos' -How $(if ($ac.Iommu) { '' } else { $biosAmd + 'em Advanced > AMD CBS > NBIO Common Options, coloque "IOMMU" em Enabled. Salve com F10.' }) -Buttons $(if ($ac.Iommu) { @() } else { @((New-AstraBiosButton)) }) -Glyph 0xE964))

    $foot = New-AstraText -Text 'Fontes: páginas oficiais de requisitos do Vanguard (Riot) e do FACEIT. Os nomes na BIOS mudam um pouco entre marcas; se não achar, procure o manual da sua placa.' -Size 11 -Color '#55555C' -Wrap
    $foot.Margin = New-AstraThickness 2 6 0 0
    [void]$p.Children.Add($foot)
    $bR = New-AstraDlButton 'Verificar de novo' 'Ghost' $null { Start-AstraCompatCheck }
    $bR.HorizontalAlignment = 'Left'; $bR.Margin = New-AstraThickness 0 12 0 0
    [void]$p.Children.Add($bR)
    Start-AstraStagger $p -Max 10 -StepMs 30 -StartMs 0
}

# ---------------- Ferramentas: dispositivos e LatencyMon ----------------
function Request-AstraIdleDevices {
    if ($Script:Job) { return }
    Start-AstraJob -Code $Script:JobIdleDevices -OnComplete {
        param($r)
        $list = @($r | Where-Object { $_ })
        if ($list.Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Nada para desligar' -Text 'Não encontrei dispositivos parados conhecidos neste PC.'; return }
        $items = @()
        foreach ($d in $list) { $items += @{ Key = $d.InstanceId; Title = $d.Name; Sub = $d.Why; Group = $(if ($d.Rec) { 'Seguros de desligar' } else { 'Desligue só se você não usa' }); Checked = [bool]$d.Rec } }
        Show-AstraPick -Title 'Desligar dispositivos que você não usa' -Sub 'Cada dispositivo ligado carrega um driver que pode gerar pequenos atrasos (latência DPC). Os marcados são seguros. Dá para religar tudo no mesmo card em Ferramentas.' -Items $items -OkText 'Desligar' -Danger -OnOk {
            param($Sel)
            $ids = @($Sel | Where-Object { $_ })
            if ($ids.Count -eq 0) { return }
            Start-AstraJob -Code $Script:JobDevicesOff -Arguments @(, [string[]]$ids) -OnComplete { param($x) Update-AstraDevicesCard; Show-AstraDialog -Info -Glyph 0xE73E -OkText 'Entendi' -Title 'Dispositivos desligados' -Text "$(if ($x) { $x['Ok'] } else { 0 }) dispositivo(s) desligado(s). Para religar, use o botão Religar no mesmo card." }
        }
    }
}

function Update-AstraDevicesCard {
    if (-not $Script:DevOnBtn) { return }
    $n = @(Get-AstraDisabledByAstra).Count
    $Script:DevOnBtn.Visibility = if ($n -gt 0) { 'Visible' } else { 'Collapsed' }
    $Script:DevOnBtn.Content = "Religar ($n)"
}

function Get-AstraLatencyMonExe {
    return @("$env:ProgramFiles\LatencyMon\LatMon.exe", "${env:ProgramFiles(x86)}\LatencyMon\LatMon.exe") | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}

function Build-AstraToolsV16 {
    $panel = $Script:UI['ToolsPanel']
    $bOff = New-AstraDlButton 'Escolher' 'Primary' $null { Request-AstraIdleDevices }
    $bOn = New-AstraDlButton 'Religar' 'Ghost' $null { if ($Script:Job) { return }; Start-AstraJob -Code $Script:JobDevicesOn -OnComplete { param($x) Update-AstraDevicesCard; Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Dispositivos religados' -Text "$(if ($x) { $x['Ok'] } else { 0 }) dispositivo(s) religado(s)." } }
    $Script:DevOnBtn = $bOn
    $c = New-AstraToolCard -Title 'Desligar dispositivos que você não usa' -Sub 'Áudio HDMI da placa de vídeo, portas seriais, placas de rede paradas e adaptadores virtuais. Menos drivers carregados = menos chance de travadinhas e estalos. Você escolhe numa lista e pode religar.' -Glyph 0xE772 -Buttons @($bOn, $bOff)
    $panel.Children.Insert([math]::Min(3, $panel.Children.Count), $c.Card)
    $bL = New-AstraDlButton 'Abrir LatencyMon' 'Primary' $null {
        $exe = Get-AstraLatencyMonExe
        if ($exe) { Start-Process $exe; return }
        [void](Add-AstraDownload -Item @{ Key = 'Resplendence.LatencyMon'; Name = 'LatencyMon (teste de latência de drivers)'; Cat = 'Ferramentas'; Group = 'Sistema'; Method = 'winget'; Winget = 'Resplendence.LatencyMon'; Match = ''; Rec = $false; Desc = '' })
        Show-AstraDialog -Info -Glyph 0xE896 -OkText 'OK' -Title 'Baixando o LatencyMon' -Text 'Foi para a fila de Downloads. Quando terminar, clique em Abrir LatencyMon de novo.'
    }
    $c2 = New-AstraToolCard -Title 'Teste de latência de drivers' -Sub 'Descobre qual driver causa travadinhas, estalos no som ou o mouse "pulando". Como usar: abra o LatencyMon, clique no Play (▶), use o PC ou jogue por 5 minutos e clique em Stop. Verde = tudo bem. Vermelho: abra a aba Drivers, ordene por "Highest execution" e veja o primeiro da lista. Os culpados mais comuns são rede (ndis.sys, Wi-Fi), placa de vídeo (nvlddmkm.sys) e áudio. Atualizar ou desligar esse driver costuma resolver.' -Glyph 0xE9D9 -Buttons @($bL)
    $panel.Children.Insert([math]::Min(4, $panel.Children.Count), $c2.Card)
}

# ---------------- Ferramentas organizadas por assunto ----------------
function Find-AstraCardTitle {
    param($El)
    if ($El -is [System.Windows.Controls.TextBlock] -and $El.FontWeight.ToOpenTypeWeight() -ge 600 -and $El.FontSize -ge 14 -and $El.Text) { return $El.Text }
    $n = [System.Windows.Media.VisualTreeHelper]::GetChildrenCount($El)
    if ($n -eq 0) {
        $kids = @()
        if ($El -is [System.Windows.Controls.Decorator]) { $kids = @($El.Child) }
        elseif ($El -is [System.Windows.Controls.Panel]) { $kids = @($El.Children) }
        elseif ($El -is [System.Windows.Controls.ContentControl] -and $El.Content -is [System.Windows.DependencyObject]) { $kids = @($El.Content) }
        foreach ($k in $kids) { if ($k) { $t = Find-AstraCardTitle $k; if ($t) { return $t } } }
        return $null
    }
    for ($i = 0; $i -lt $n; $i++) { $t = Find-AstraCardTitle ([System.Windows.Media.VisualTreeHelper]::GetChild($El, $i)); if ($t) { return $t } }
    return $null
}

function Group-AstraToolsPanel {
    $panel = $Script:UI['ToolsPanel']
    $groups = [ordered]@{
        'Jogos e desempenho' = 'Teste antes|Liberar RAM|latência|dispositivos|Relatório'
        'Internet' = 'internet|DNS|rede'
        'Discos e arquivos' = 'disco|duplicados|drivers antigos|Manutenção'
        'Consertar o Windows' = 'Reparar|Explorer|restauração|Windows Update'
    }
    $cards = @($panel.Children)
    $panel.Children.Clear()
    $buckets = [ordered]@{}
    foreach ($g in $groups.Keys) { $buckets[$g] = New-Object System.Collections.ArrayList }
    $buckets['Outros'] = New-Object System.Collections.ArrayList
    foreach ($c in $cards) {
        $title = $null
        try { $title = Find-AstraCardTitle $c } catch { }
        $dest = 'Outros'
        if ($title) { foreach ($g in $groups.Keys) { if ($title -match $groups[$g]) { $dest = $g; break } } }
        [void]$buckets[$dest].Add($c)
    }
    $first = $true
    foreach ($g in $buckets.Keys) {
        if ($buckets[$g].Count -eq 0) { continue }
        $h = New-AstraText -Text $g.ToUpper() -Size 11 -Bold -Color '#71717A'
        $h.Margin = New-AstraThickness 4 $(if ($first) { 4 } else { 22 }) 0 10
        $first = $false
        [void]$panel.Children.Add($h)
        foreach ($c in $buckets[$g]) { [void]$panel.Children.Add($c) }
    }
}

function Initialize-AstraV16 {
    $Script:UI['NavCompat'].Add_Checked({ Show-AstraPage 'Compat' })
    Build-AstraToolsV16
    Update-AstraDevicesCard
    try { Group-AstraToolsPanel } catch { Write-AstraLog "Ferramentas: não deu para agrupar ($($_.Exception.Message))." 'AVISO' }
    $Script:UI['BtnStep1'].Add_Click({ Show-AstraPage 'Diag' })
    $Script:UI['BtnStep2'].Add_Click({ Show-AstraPage 'Game' })
    $Script:UI['BtnStep3'].Add_Click({ Show-AstraPage 'Clean' })
}
