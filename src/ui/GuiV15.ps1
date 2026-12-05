# Astra Cleaner Optimizations - tela da v1.5: mais itens na página FPS e latência e drivers antigos em Ferramentas

$Script:JobGameAction = @'
param($Kind, $Arg)
Invoke-AstraGameAction -Kind $Kind -Arg $Arg
'@
$Script:JobOldDrivers = @'
Get-AstraOldDrivers
'@
$Script:JobOldDriversDel = @'
param($Infs)
Remove-AstraOldDrivers -Infs $Infs
'@

function Start-AstraGameAction {
    param([string]$Kind, [string]$Arg = '', [string]$Done = '')
    if ($Script:Job) { return }
    $Script:GameDoneMsg = $Done
    Start-AstraJob -Code $Script:JobGameAction -Arguments @($Kind, $Arg) -OnComplete {
        param($r)
        if ($r) { $Script:GameData = $r }
        Build-AstraHistory
        Show-AstraGameCheck $Script:GameData
        if ($Script:GameDoneMsg) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'Entendi' -Title 'Pronto' -Text $Script:GameDoneMsg }
    }
}

function New-AstraApplyButton {
    param([string]$Text, [string[]]$Ids, [string]$Title)
    $b = New-AstraDlButton $Text 'Primary' @{ Ids = $Ids; Title = $Title } {
        param($s, $e)
        $x = $s.Tag
        Show-AstraDialog -Title $x.Title -OkText 'Aplicar' -Text 'O estado atual fica salvo para você desfazer depois em Desfazer mudanças.' -Action @{ Kind = 'apply'; Ids = @($x.Ids); RestorePoint = [bool]$Script:RestorePref }
    }
    return $b
}

# Seções novas da página FPS e latência. Devolve quantos pontos de melhoria encontrou.
function Add-AstraGameV15 {
    param($p, $R)
    $w = 0
    Add-AstraPanelHeader $p 'Rede, USB e áudio'
    $net = $R['Net']
    if ($net -and $net['Count'] -gt 0) {
        $ad = (@($net['Adapters']) -join ', ')
        if ($net['On']) {
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Rede ajustada para jogos' -Detail "Nagle desligado, sem economia de energia e sem moderação de interrupção em: $ad. Desfaça em Desfazer mudanças se quiser."))
        } else {
            $w++
            $b = New-AstraDlButton 'Aplicar' 'Primary' $null {
                Show-AstraDialog -Title 'Ajustar a rede para jogos?' -OkText 'Aplicar' -Glyph 0xE968 -Text 'Desliga o algoritmo de Nagle (pacotes pequenos saem na hora), a economia de energia da placa de rede (Green Ethernet, EEE e o "permitir desligar este dispositivo") e a moderação de interrupção. Pode baixar o ping e os picos de latência. Usa um pouco mais de CPU, nada perceptível no seu processador. Vale depois de reiniciar. O estado atual fica salvo para desfazer em Desfazer mudanças.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraGameAction -Kind 'net' -Done 'Rede ajustada. Reinicie o PC para valer.' } }
            }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title 'Rede ainda no modo padrão' -Detail "O Windows junta pacotes pequenos antes de enviar (Nagle) e a placa ($ad) economiza energia, o que pode somar alguns milissegundos e picos de ping." -Buttons @($b)))
        }
    }
    $usbOn = $Script:LastStatus -and $Script:LastStatus['usb-power']
    if ($usbOn) { [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Economia de energia do USB e PCIe desligada' -Detail 'Mouse, teclado e hubs USB ficam sempre ativos.')) }
    else {
        $w++
        [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title 'USB e PCIe podem entrar em economia de energia' -Detail 'O Windows pode suspender o mouse, o teclado e os hubs USB, e reduzir o link PCIe para economizar energia. Isso causa travadinhas no mouse e um pequeno atraso ao "acordar".' -Buttons @((New-AstraApplyButton 'Desligar' @('usb-power') 'Desligar a economia de energia do USB e do PCIe?'))))
    }
    $au = $R['Audio']
    if ($au) {
        $devs = @($au['Devices'])
        $desc = (@($devs | ForEach-Object { "$($_.Name): $(if ($_.Rate) { "$([math]::Round($_.Rate / 1000, 1)) kHz" } else { 'formato desconhecido' })$(if ($_.EnhOff) { ', sem aprimoramentos' } elseif ($_.HasFx) { ', com aprimoramentos' })" }) -join ' · ')
        if ($au['Pending'] -gt 0) {
            $w++
            $b = New-AstraDlButton 'Ajustar' 'Primary' $null {
                Show-AstraDialog -Title 'Ajustar o áudio?' -OkText 'Ajustar' -Glyph 0xE767 -Text 'Desliga os aprimoramentos de áudio (efeitos que somam atraso e às vezes estalos) e coloca a saída em 48 kHz, a taxa que os jogos usam, para o Windows não precisar converter. O som para por 2 segundos enquanto o serviço de áudio reinicia. Dá para desfazer em Desfazer mudanças.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraGameAction -Kind 'audio' -Done 'Áudio ajustado. Se o Windows não deixou mudar algum item, veja em Atividade e ajuste em Painel de Som > Propriedades > Avançado.' } }
            }
            $bs = New-AstraDlButton 'Abrir Som' 'Ghost' $null { Start-Process 'mmsys.cpl' }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title 'Áudio com aprimoramentos ou fora de 48 kHz' -Detail $desc -Buttons @($bs, $b)))
        } elseif ($devs.Count) {
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Áudio em 48 kHz e sem aprimoramentos' -Detail $desc))
        }
    }

    Add-AstraPanelHeader $p 'Disco, memória e BIOS'
    $pf = $R['Pagefile']
    if ($pf) {
        $where = if ($pf.Auto) { "gerenciado pelo Windows em $(@($pf.Media) -join ', ')" } else { "em $(@($pf.Media) -join ', ')" }
        switch ($pf.Status) {
            'off' {
                $w++
                $b = New-AstraDlButton "Ligar no $($pf.Best)" 'Primary' $pf.Best { param($s, $e) $d = [string]$s.Tag; Start-AstraGameAction -Kind 'pagefile' -Arg $d -Done "Arquivo de paginação ligado no $d. Reinicie o PC para valer." }
                [void]$p.Children.Add((New-AstraCheckRow -Level 'bad' -Title 'Arquivo de paginação desligado' -Detail 'Sem ele, quando a RAM enche o jogo fecha sozinho ou trava, e alguns jogos nem abrem. Com 16 GB isso acontece fácil em jogos pesados com o navegador aberto.' -Buttons @($b)))
            }
            'slow' {
                $w++
                $b = New-AstraDlButton "Mover para $($pf.Best)" 'Primary' $pf.Best { param($s, $e) $d = [string]$s.Tag; Start-AstraGameAction -Kind 'pagefile' -Arg $d -Done "Arquivo de paginação movido para $d. Reinicie o PC para valer." }
                [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title "Arquivo de paginação num disco lento ($where)" -Detail "Quando a RAM enche, o Windows usa esse arquivo. No HD isso vira travada longa no jogo. Você tem um disco mais rápido: $($pf.Best) ($($pf.BestMedia))." -Buttons @($b)))
            }
            default { [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Arquivo de paginação no disco mais rápido' -Detail "Está $where.")) }
        }
    }
    $dk = $R['Disk']
    if ($dk) {
        $probs = @()
        if ($dk.Trim -eq $false) { $probs += 'TRIM desligado' }
        if (-not $dk.TaskOn) { $probs += 'otimização semanal desligada' }
        $det = "Discos: $(@($dk.Drives) -join ', ')."
        if (@($dk.Unknown).Count) { $det += " O Windows não sabe o tipo de $(@($dk.Unknown) -join ', '); isso é comum em RAID ou adaptadores USB." }
        if ($probs.Count) {
            $w++
            $b = New-AstraDlButton 'Corrigir' 'Primary' $null { Start-AstraGameAction -Kind 'disk' -Done 'TRIM ligado, otimização semanal religada e TRIM enviado aos SSDs.' }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title "Discos: $($probs -join ' e ')" -Detail "$det Sem TRIM o SSD fica mais lento com o tempo. A otimização semanal faz TRIM no SSD e desfragmenta só o HD (nunca o SSD)." -Buttons @($b)))
        } else {
            $b = New-AstraDlButton 'TRIM agora' 'Ghost' $null { Start-AstraGameAction -Kind 'disk' -Done 'TRIM enviado aos SSDs.' }
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'TRIM e otimização semanal ligados' -Detail "$det O Windows faz TRIM no SSD e desfragmenta só o HD." -Buttons @($b)))
        }
    }
    $bi = $R['Bios']
    if ($bi -and $bi.Version) {
        $when = if ($bi.Date) { $bi.Date.ToString('dd/MM/yyyy') } else { 'data desconhecida' }
        $bU = New-AstraDlButton 'Página da BIOS' 'Ghost' $bi.Url { param($s, $e) Start-Process ([string]$s.Tag) }
        $help = 'Atualizar a BIOS é seguro se você seguir o manual da placa, mas nunca desligue o PC no meio. Depois de atualizar, o XMP/EXPO costuma voltar desligado: ligue de novo.'
        if ($bi.AgeMonths -ge 18) {
            $w++
            [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title "BIOS de $when ($([math]::Floor($bi.AgeMonths / 12)) ano(s) atrás)" -Detail "$($bi.Board), versão $($bi.Version). BIOS mais novas para Ryzen trazem AGESA atualizado: memória mais estável em velocidades altas, correções de travamento e às vezes mais desempenho." -Help $help -Buttons @($bU)))
        } else {
            [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title "BIOS recente ($when)" -Detail "$($bi.Board), versão $($bi.Version)." -Buttons @($bU)))
        }
    }

    Add-AstraPanelHeader $p 'Placa de vídeo'
    if ($R['Nvidia']) {
        $tOn = $Script:LastStatus -and $Script:LastStatus['nv-telemetry']
        if ($tOn) { [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Telemetria da NVIDIA desligada')) }
        else { [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Telemetria da NVIDIA ligada' -Detail 'O driver e o painel enviam dados de uso. Desligar não muda o FPS, só tira um serviço e envios em segundo plano.' -Buttons @((New-AstraApplyButton 'Desligar' @('nv-telemetry') 'Desligar a telemetria da NVIDIA?')))) }
        [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Cache de shaders ilimitado' -Detail 'Já faz parte do perfil NVIDIA de baixa latência acima: com o cache ilimitado, o driver não apaga shaders compilados e os jogos travam menos ao carregar áreas novas. Se você já aplicou o perfil antes, clique em Aplicar de novo para incluir.'))
    }
    $bSh = New-AstraDlButton 'Limpar' 'Ghost' $null {
        Show-AstraDialog -Title 'Limpar o cache de shaders?' -OkText 'Limpar' -Glyph 0xE74D -Text 'Apaga os shaders compilados da NVIDIA, AMD, DirectX e Steam. Feche os jogos antes. Na próxima vez que cada jogo abrir, ele recompila (o primeiro carregamento demora mais). Use depois de atualizar o driver ou se um jogo começou a travar.' -Action @{ Kind = 'custom'; Run = { param($a) Start-AstraGameAction -Kind 'shaders' -Done 'Cache de shaders limpo. Os jogos recompilam na primeira vez que abrirem.' } }
    }
    [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Limpar cache de shaders' -Detail 'Resolve travadinhas e shaders corrompidos depois de atualizar o driver de vídeo. Também fica em Limpeza.' -Buttons @($bSh)))

    Add-AstraPanelHeader $p 'Segurança x desempenho (Avançado)'
    $vb = $R['Vbs']
    if ($vb -and ($vb.Vbs -or $vb.Hvci) -and $R['AntiCheat'] -and $R['AntiCheat'].On) {
        [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Isolamento de núcleo (VBS) mantido ligado' -Detail 'A proteção de anti-cheat (página Compatibilidade) está ligada, então o Astra não oferece desligar: o Vanguard e o FACEIT podem exigir.'))
    } elseif ($vb -and ($vb.Vbs -or $vb.Hvci)) {
        $w++
        [void]$p.Children.Add((New-AstraCheckRow -Level 'warn' -Title 'Isolamento de núcleo (VBS/Integridade de memória) ligado' -Detail 'Pode custar de 5 a 10% de FPS. Desligar tira uma proteção contra drivers maliciosos. Alguns anti-cheats (Vanguard do Valorant, FACEIT) podem exigir ele ligado.' -Buttons @((New-AstraApplyButton 'Desligar' @('vbs-off') 'Desligar a Integridade de Memória (VBS)?'))))
    } else {
        [void]$p.Children.Add((New-AstraCheckRow -Level 'ok' -Title 'Isolamento de núcleo (VBS) desligado' -Detail 'Sem perda de FPS por virtualização de segurança.'))
    }
    $spOn = $Script:LastStatus -and $Script:LastStatus['spectre-off']
    $isRyzen = [string]$R['Cpu'] -match 'Ryzen'
    if ($spOn) { [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Proteções Spectre/Meltdown desligadas' -Detail 'Para religar, desfaça em Desfazer mudanças.')) }
    else { [void]$p.Children.Add((New-AstraCheckRow -Level 'info' -Title 'Proteções Spectre/Meltdown ligadas' -Detail $(if ($isRyzen) { 'No seu Ryzen o ganho de desligar é praticamente zero e o risco é real (sites podem ler dados de outros programas). Recomendo deixar ligado.' } else { 'Em CPUs Intel antigas desligar pode render alguns por cento, com risco real de segurança.' }) -Buttons @((New-AstraApplyButton 'Desligar mesmo assim' @('spectre-off') 'Desligar as proteções Spectre e Meltdown?')))) }
    return $w
}

# ---------------- Ferramentas: drivers antigos ----------------
function Request-AstraOldDrivers {
    if ($Script:Job) { return }
    Start-AstraJob -Code $Script:JobOldDrivers -OnComplete {
        param($r)
        $list = @($r | Where-Object { $_ })
        if ($list.Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Nada para remover' -Text 'Não há versões antigas de drivers guardadas. Só a versão atual de cada um está no Windows.'; return }
        $total = ($list | Measure-Object -Property Bytes -Sum).Sum
        $items = @()
        foreach ($d in $list) {
            $items += @{ Key = $d.Inf; Title = "$($d.Provider) · $($d.Original) · versão $($d.Version)"; Sub = "$($d.Class) · $($d.Date) · $(Format-AstraSize $d.Bytes) · a versão em uso é $($d.Newest)"; Group = 'Versões antigas (a mais nova de cada driver fica)'; Checked = $true }
        }
        Show-AstraPick -Title 'Remover drivers antigos' -Sub "Encontrei $($list.Count) versão(ões) antiga(s), $(Format-AstraSize $total) no total. O Windows não deixa remover um driver em uso: esses ficam e aparecem como aviso em Atividade. Faça o backup de drivers antes se quiser garantia." -Items $items -OkText 'Remover' -Danger -OnOk {
            param($Sel)
            $infs = @($Sel | Where-Object { $_ })
            if ($infs.Count -eq 0) { return }
            Start-AstraJob -Code $Script:JobOldDriversDel -Arguments @(, [string[]]$infs) -OnComplete {
                param($x)
                Show-AstraDialog -Info -Glyph 0xE73E -OkText 'Entendi' -Title 'Drivers antigos' -Text $(if ($x) { "$($x['Ok']) removido(s). $(if ($x['Busy']) { "$($x['Busy']) estavam em uso e foram mantidos." })" } else { 'Veja Atividade.' })
            }
        }
    }
}

function Build-AstraToolsV15 {
    $panel = $Script:UI['ToolsPanel']
    $b = New-AstraDlButton 'Procurar' 'Primary' $null { Request-AstraOldDrivers }
    $c = New-AstraToolCard -Title 'Remover drivers antigos' -Sub 'O Windows guarda todas as versões antigas de drivers de vídeo, áudio e chipset que você já instalou. Lista as antigas (a mais nova de cada um fica) e remove as que você escolher. Libera espaço, às vezes vários GB.' -Glyph 0xE74D -Buttons @($b)
    $panel.Children.Insert([math]::Min(3, $panel.Children.Count), $c.Card)
}

function Initialize-AstraV15 {
    Build-AstraToolsV15
}
