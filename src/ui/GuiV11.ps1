# Astra Cleaner Optimizations - telas da v1.1: Em uso agora, tempo de boot, RAM em espera, etiquetas, relatório e Modo Gamer Extremo

# ---------------- Em uso agora ----------------
function Get-AstraProcSorts { return @(@{ Key = 'Cpu'; Label = 'Mais CPU' }, @{ Key = 'Ram'; Label = 'Mais RAM' }, @{ Key = 'Io'; Label = 'Mais disco/rede' }) }

function Build-AstraProcChips {
    $wp = $Script:UI['ProcSortChips']
    $wp.Children.Clear()
    foreach ($s in (Get-AstraProcSorts)) {
        $b = New-Object System.Windows.Controls.Button
        $b.Content = $s.Label; $b.Tag = $s.Key
        $b.Style = $Script:Window.FindResource($(if ($Script:ProcSort -eq $s.Key) { 'ChipOn' } else { 'Chip' }))
        $b.Add_Click({ param($x, $e) $Script:ProcSort = [string]$x.Tag; Build-AstraProcChips; $Script:ProcSeen = $null; Update-AstraProcView })
        [void]$wp.Children.Add($b)
    }
}

function New-AstraProcRow {
    $row = New-AstraRow
    $row.Padding = New-AstraThickness 16 8 8 8
    $row.Margin = New-AstraThickness 0 0 0 5
    $g = New-AstraGrid @('1', '90px', '100px', '110px', '96px')
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.VerticalAlignment = 'Center'
    $name = New-AstraText -Text '' -Size 13 -Bold
    $name.TextTrimming = 'CharacterEllipsis'
    $desc = New-AstraText -Text '' -Size 11 -Color '#71717A'
    $desc.TextTrimming = 'CharacterEllipsis'
    [void]$sp.Children.Add($name); [void]$sp.Children.Add($desc)
    [void]$g.Children.Add($sp)
    $cells = @()
    for ($c = 1; $c -le 3; $c++) {
        $t = New-AstraText -Text '' -Size 13 -Color '#D4D4D8'
        $t.HorizontalAlignment = 'Right'; $t.VerticalAlignment = 'Center'
        [System.Windows.Controls.Grid]::SetColumn($t, $c)
        [void]$g.Children.Add($t)
        $cells += $t
    }
    $btn = New-Object System.Windows.Controls.Button
    $btn.Style = $Script:Window.FindResource('Ghost')
    $btn.Content = 'Fechar'
    $btn.Padding = New-AstraThickness 12 5 12 5
    $btn.HorizontalAlignment = 'Right'; $btn.VerticalAlignment = 'Center'
    $btn.Add_Click({
        param($s, $e)
        $p = $s.Tag
        if (-not $p) { return }
        $n = if ($p.Desc) { "$($p.Desc) ($($p.Name))" } else { $p.Name }
        Show-AstraDialog -Title "Fechar $n?" -OkText 'Fechar' -Glyph 0xE711 -Text "Fecha $($p.Count) processo(s) na hora. Trabalho não salvo nesse programa será perdido. Se ele abrir sozinho de novo, desligue-o em Inicialização." -Action @{ Kind = 'custom'; Pids = @($p.Pids); Name = $n; Run = { param($a) [void](Stop-AstraProcessGroup -Pids $a.Pids -Name $a.Name); $Script:ProcSeen = $null } }
    })
    [System.Windows.Controls.Grid]::SetColumn($btn, 4)
    [void]$g.Children.Add($btn)
    $row.Child = $g
    return @{ Row = $row; Name = $name; Desc = $desc; Cpu = $cells[0]; Ram = $cells[1]; Io = $cells[2]; Btn = $btn }
}

function Update-AstraProcView {
    if ($Script:CurrentPage -ne 'Monitor') { return }
    $d = $Script:Sync.Procs
    if (-not $d) { return }
    if ($Script:ProcSeen -eq $d.At) { return }
    $Script:ProcSeen = $d.At
    if ($d.Error) { $Script:UI['ProcSummary'].Text = "Não consegui ler os processos: $($d.Error)"; return }
    $hide = [bool]$Script:UI['ChkProcHideSys'].IsChecked
    $all = @($d.List)
    $list = @($all | Where-Object { -not ($hide -and $_.System) } | Sort-Object { $_[$Script:ProcSort] } -Descending | Select-Object -First 30)
    $cpu = 0.0; foreach ($p in $all) { $cpu += $p.Cpu }
    $sum = "CPU total $([math]::Min(100, [math]::Round($cpu)))%  ·  $($d.Total) processos"
    if ($d.TotalMem -gt 0) { $sum += "  ·  RAM $('{0:N1}' -f (($d.TotalMem - $d.FreeMem) / 1GB)) de $('{0:N1}' -f ($d.TotalMem / 1GB)) GB em uso" }
    if ($d.Standby -gt 0) { $sum += "  ·  $(Format-AstraSize $d.Standby) em espera (cache)" }
    $Script:UI['ProcSummary'].Text = $sum + '. Disco/rede soma leitura e gravação em disco e rede de cada programa.'
    $panel = $Script:UI['ProcPanel']
    while ($Script:ProcRows.Count -lt $list.Count) { $r = New-AstraProcRow; $Script:ProcRows += $r; [void]$panel.Children.Add($r.Row) }
    for ($i = 0; $i -lt $Script:ProcRows.Count; $i++) {
        $r = $Script:ProcRows[$i]
        if ($i -ge $list.Count) { $r.Row.Visibility = 'Collapsed'; continue }
        $p = $list[$i]
        $r.Row.Visibility = 'Visible'
        $r.Name.Text = $(if ($p.Count -gt 1) { "$($p.Name)  ($($p.Count))" } else { $p.Name })
        $r.Desc.Text = $(if ($p.Desc) { $p.Desc } elseif ($p.Path) { $p.Path } else { $(if ($p.System) { 'Processo do Windows' } else { '' }) })
        $r.Desc.ToolTip = $(if ($p.Path) { $p.Path } else { $null })
        $r.Cpu.Text = '{0:N1}%' -f $p.Cpu
        $r.Cpu.Foreground = New-AstraBrush $(if ($p.Cpu -ge 25) { '#FACC15' } elseif ($p.Cpu -ge 5) { '#ECECEE' } else { '#8A8A93' })
        $r.Ram.Text = Format-AstraSize $p.Ram
        $r.Ram.Foreground = New-AstraBrush $(if ($p.Ram -ge 1GB) { '#FACC15' } else { '#D4D4D8' })
        $r.Io.Text = $(if ($p.Io -gt 0) { "$(Format-AstraSize $p.Io)/s" } else { '—' })
        $r.Btn.Tag = $p
        $r.Btn.Visibility = if ($p.System) { 'Hidden' } else { 'Visible' }
    }
}

$Script:JobPurgeRam = @'
Clear-AstraStandbyMemory
'@

function Request-AstraPurgeRam {
    Start-AstraJob -Code $Script:JobPurgeRam -OnComplete {
        param($r)
        if ($r) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'RAM em espera liberada' -Text "$(Format-AstraSize $r['Freed']) de cache foram devolvidos como memória livre. Isso ajuda jogos que travam por falta de RAM livre; o Windows volta a encher o cache aos poucos, o que é normal." }
        else { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não deu certo' -Text 'Veja o motivo em Atividade.' }
    }
}

# ---------------- Tempo de boot por programa ----------------
function Get-AstraBootImpactFor {
    param($It)
    $bi = $Script:BootImpact
    if (-not $bi -or -not $bi['Map']) { return $null }
    $m = $bi['Map']
    $keys = @()
    if ($It.Path) { $keys += ([IO.Path]::GetFileName([string]$It.Path)).ToLowerInvariant() }
    if ($It.ServiceName) { $keys += ([string]$It.ServiceName).ToLowerInvariant() }
    foreach ($k in $keys) { if ($k -and $m.ContainsKey($k)) { return $m[$k] } }
    return $null
}

# ---------------- Etiquetas de cada otimização ----------------
# Desempenho 0-3; Segurança -2..+1; Estabilidade -1..+1
function Get-AstraTweakAxes {
    param([string]$Id)
    $perf = @{ 'power-ultimate' = 2; 'background-apps' = 2; 'startup-delay' = 1; 'sysmain-manual' = 1; 'search-indexing-manual' = 1; 'services-manual' = 1; 'game-dvr' = 2; 'game-priority' = 1; 'hags' = 1; 'telemetry' = 1; 'bing-search' = 1; 'copilot-off' = 1; 'recall-off' = 2; 'widgets-off' = 1; 'transparency-off' = 1; 'menu-delay' = 1; 'classic-context-menu' = 1; 'delivery-optimization' = 1; 'network-throttling' = 1; 'game-mode' = 1; 'windowed-optimizations' = 1; 'power-throttling-off' = 1; 'edge-background' = 1; 'vbs-off' = 3; 'ntfs-last-access' = 1; 'phone-link-off' = 1; 'fast-shutdown' = 1; 'min-animate-off' = 1; 'cortana-off' = 1; 'defender-off' = 2; 'spectre-off' = 2; 'wu-auto-off' = 1 }
    $sec = @{ 'vbs-off' = -1; 'defender-off' = -2; 'firewall-off' = -2; 'smartscreen-off' = -2; 'uac-silent' = -2; 'spectre-off' = -2; 'wu-auto-off' = -2; 'file-extensions' = 1; 'autoplay-off' = 1 }
    $stab = @{ 'hags' = -1; 'windowed-optimizations' = -1; 'reserved-storage-off' = -1; 'wu-auto-off' = -1; 'fast-startup-off' = 1; 'services-manual' = 0 }
    return @{ Perf = $(if ($perf.ContainsKey($Id)) { $perf[$Id] } else { 0 }); Sec = $(if ($sec.ContainsKey($Id)) { $sec[$Id] } else { 0 }); Stab = $(if ($stab.ContainsKey($Id)) { $stab[$Id] } else { 0 }) }
}

function New-AstraTweakAxisPanel {
    param([string]$Id)
    $a = Get-AstraTweakAxes $Id
    $wp = New-Object System.Windows.Controls.WrapPanel
    # Mostra só os selos que mudam algo: menos poluição visual nos cards.
    $badges = @()
    if ($a.Perf -ne 0) {
        $p = switch ($a.Perf) { 3 { @('Desempenho: ganho alto', '#4ADE80') } 2 { @('Desempenho: ganho médio', '#4ADE80') } default { @('Desempenho: ganho pequeno', '#A3E635') } }
        $badges += , @($p[0], $p[1], 'Quanto essa opção costuma deixar o PC mais rápido ou leve.')
    }
    if ($a.Sec -ne 0) {
        $s = switch ($a.Sec) { -2 { @('Segurança: reduz muito', '#FB923C') } -1 { @('Segurança: reduz', '#FBBF24') } 1 { @('Segurança: melhora', '#4ADE80') } }
        $badges += , @($s[0], $s[1], 'Se a opção deixa o PC mais exposto a vírus e ataques.')
    }
    if ($a.Stab -ne 0) {
        $e = switch ($a.Stab) { -1 { @('Estabilidade: pode dar problema em alguns PCs', '#FACC15') } 1 { @('Estabilidade: melhora', '#4ADE80') } }
        $badges += , @($e[0], $e[1], 'Se a opção pode causar travamentos, erros ou incompatibilidades.')
    }
    $wp.Margin = if ($badges.Count) { New-AstraThickness 0 6 0 0 } else { New-AstraThickness 0 0 0 0 }
    foreach ($x in $badges) {
        $b = New-AstraBadge -Text $x[0] -Hex $x[1]
        $b.ToolTip = $x[2]
        [void]$wp.Children.Add($b)
    }
    return $wp
}

# ---------------- Relatório do PC ----------------
$Script:JobReport = @'
param($Findings, $Temps)
New-AstraPcReport -Findings $Findings -Temps $Temps
'@

function Request-AstraReport {
    $temps = $null
    if ($Script:Sync.Temps) { $temps = @{ Cpu = $Script:Sync.Temps.Cpu; Gpu = $Script:Sync.Temps.Gpu; GpuLoad = $Script:Sync.Temps.GpuLoad } }
    Start-AstraJob -Code $Script:JobReport -Arguments @([object[]]@($Script:LastFindings), $temps) -OnComplete {
        param($r)
        if (-not $r) { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não deu certo' -Text 'Veja o motivo em Atividade.'; return }
        try { [System.Windows.Clipboard]::SetText([string]$r['Text']) } catch { }
        try { Start-Process ([string]$r['File']) } catch { }
        Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Relatório pronto' -Text "Salvei na Área de Trabalho e abri no navegador: $($r['File']). A versão em texto já está copiada: é só colar (Ctrl+V) no fórum ou no Discord."
    }
}

# ---------------- Modo Gamer Extremo ----------------
$Script:JobExtPrep = @'
@{ Bloat = @(Get-AstraBloatInstalled); OneDrive = (@(Get-AstraExtremeOneDrive).Count -gt 0); Edge = (Get-AstraEdgeInfo).Installed }
'@
$Script:JobExtreme = @'
param($Ids, $Pkgs, $OneDrive, $Edge, $EdgeWv)
Invoke-AstraExtreme -TweakIds $Ids -Pkgs $Pkgs -OneDrive $OneDrive -Edge $Edge -EdgeWebView $EdgeWv
'@

function Build-AstraExtremeCard {
    $card = New-Object System.Windows.Controls.Border
    $card.CornerRadius = New-Object System.Windows.CornerRadius(16)
    $card.Background = New-AstraBrush '#140C1E'
    $card.BorderBrush = New-AstraBrush '#4C1D95'
    $card.BorderThickness = New-AstraThickness 1 1 1 1
    $card.Padding = New-AstraThickness 20 18 20 18
    $card.Margin = New-AstraThickness 0 0 0 14
    $sp = New-Object System.Windows.Controls.StackPanel
    $hd = New-Object System.Windows.Controls.DockPanel
    $bs = New-Object System.Windows.Controls.StackPanel
    $bs.Orientation = 'Horizontal'
    $bs.VerticalAlignment = 'Center'
    [System.Windows.Controls.DockPanel]::SetDock($bs, 'Right')
    $undo = New-Object System.Windows.Controls.Button
    $undo.Style = $Script:Window.FindResource('Ghost'); $undo.Content = 'Desfazer Modo Extremo'; $undo.Margin = New-AstraThickness 8 0 0 0
    $undo.Add_Click({
        $ids = @((Get-AstraState).applied | Where-Object { $_.id -like 'ext-*' } | ForEach-Object { $_.id })
        if ($ids.Count -eq 0) { return }
        Show-AstraDialog -Title 'Desfazer o Modo Gamer Extremo?' -OkText 'Desfazer' -Glyph 0xE7A7 -Text "Os $($ids.Count) grupos de serviços, tarefas e efeitos voltam exatamente como estavam antes. Apps removidos não voltam sozinhos: reinstale pela Microsoft Store se precisar. As otimizações normais continuam (desfaça em Desfazer mudanças se quiser)." -Action @{ Kind = 'undo'; Ids = $ids }
    })
    $go = New-Object System.Windows.Controls.Button
    $go.Style = $Script:Window.FindResource('Danger'); $go.Content = 'Ver e escolher'; $go.Margin = New-AstraThickness 8 0 0 0
    $go.Add_Click({ Request-AstraExtreme })
    [void]$bs.Children.Add($undo); [void]$bs.Children.Add($go)
    $Script:ExtUndoBtn = $undo
    $Script:ToolButtons += $go
    [void]$hd.Children.Add($bs)
    $tx = New-Object System.Windows.Controls.StackPanel
    $wl = New-Object System.Windows.Controls.WrapPanel
    [void]$wl.Children.Add((New-AstraText -Text 'Modo Gamer Extremo' -Size 17 -Bold -Color '#E9D5FF'))
    $bd = New-AstraBadge -Text 'Windows no mínimo' -Hex '#C4B5FD'
    $bd.Margin = New-AstraThickness 10 2 0 0
    [void]$wl.Children.Add($bd)
    [void]$tx.Children.Add($wl)
    $d = New-AstraText -Text 'Deixa o Windows só com o necessário para jogar: desliga dezenas de serviços e tarefas de fundo, efeitos visuais e telemetria, aplica todas as otimizações de jogos e remove os apps que vêm com o Windows. Antes você vê a lista completa e o que cada item faz parar de funcionar. Cria um ponto de restauração obrigatório e tudo (menos os apps removidos) pode ser desfeito com 1 clique.' -Size 12 -Color '#C4B5D8' -Wrap
    $d.Margin = New-AstraThickness 0 6 16 0
    [void]$tx.Children.Add($d)
    $st = New-AstraText -Text '' -Size 12 -Bold -Color '#A78BFA'
    $st.Margin = New-AstraThickness 0 8 0 0
    $Script:ExtStatus = $st
    [void]$tx.Children.Add($st)
    [void]$hd.Children.Add($tx)
    [void]$sp.Children.Add($hd)
    $card.Child = $sp
    return $card
}

function Update-AstraExtremeCard {
    if (-not $Script:ExtStatus) { return }
    $applied = @((Get-AstraState).applied | Where-Object { $_.id -like 'ext-*' }).Count
    $total = @($Script:ExtremeTweaks).Count
    $Script:ExtStatus.Text = if ($applied -gt 0) { "Ativo: $applied de $total grupos aplicados." } else { 'Desligado.' }
    $Script:ExtUndoBtn.Visibility = if ($applied -gt 0) { 'Visible' } else { 'Collapsed' }
}

function Request-AstraExtreme {
    if ($Script:Job) { return }
    Start-AstraJob -Code $Script:JobExtPrep -OnComplete {
        param($r)
        $items = @()
        foreach ($t in @($Script:ExtremeTweaks)) {
            $on = $Script:LastStatus -and $Script:LastStatus[$t.id]
            $items += @{ Key = "tw:$($t.id)"; Title = $t.name; Sub = "$($t.description) Para de funcionar: $($t.breaks)"; Group = '1. Serviços, tarefas e efeitos do Windows'; Checked = ([bool]$t.default -and -not $on); Danger = -not [bool]$t.default }
        }
        foreach ($t in @($Script:Tweaks | Where-Object { $_.category -ne 'Cuidado' -and ((@($_.presets) -contains 'gamer') -or (@($_.presets) -contains 'recomendado') -or $_.category -in 'Jogos', 'Desempenho') })) {
            if ($Script:LastStatus -and $Script:LastStatus[$t.id]) { continue }
            $items += @{ Key = "tw:$($t.id)"; Title = $t.name; Sub = $t.description; Group = '2. Otimizações de jogos e desempenho ainda desligadas'; Checked = ($t.risk -eq 'Baixo') }
        }
        if ($r) {
            foreach ($b in @($r['Bloat'])) {
                if ($b.Rec -eq 'nao') { continue }
                $items += @{ Key = "app:$($b.Pkg)"; Title = $b.Name; Sub = $(if ($b.Note) { $b.Note } else { $b.Pkg }); Group = '3. Apps do Windows a remover (voltam só pela Microsoft Store)'; Checked = ($b.Rec -in 'alta', 'media') }
            }
            if ($r['OneDrive']) { $items += @{ Key = 'onedrive'; Title = 'Remover o OneDrive'; Sub = 'Para de sincronizar sua pasta com a nuvem. Seus arquivos online continuam salvos no site do OneDrive.'; Group = '4. Extras'; Checked = $false; Danger = $true } }
            if ($r['Edge']) { $items += @{ Key = 'edge'; Title = 'Remover o Microsoft Edge (mantém o WebView2)'; Sub = 'Tira o navegador Edge e bloqueia ele de voltar sozinho. O WebView2 fica, então Discord, Steam, Office e outros apps que usam ele continuam funcionando. Use outro navegador antes (Chrome, Firefox, Brave).'; Group = '4. Extras'; Checked = $false; Danger = $true }
                $items += @{ Key = 'edgewv'; Title = 'Remover também o WebView2 (não recomendado)'; Sub = 'Só vale se marcar o item acima. Discord, Steam, Office, Widgets e outros apps podem parar de abrir ou pedir para instalar de novo. Dá para reinstalar em Baixar programas > Componentes.'; Group = '4. Extras'; Checked = $false; Danger = $true } }
        }
        Show-AstraPick -Title 'Modo Gamer Extremo' -Sub 'Marcado = vai ser feito. Itens em vermelho desligam coisas que muita gente usa (Xbox, impressora, Bluetooth): marque só se não usa. Nada acontece até você confirmar na próxima tela.' -Items $items -OkText 'Continuar' -Danger -OnOk {
            param($Sel)
            $ids = @($Sel | Where-Object { $_ -like 'tw:*' } | ForEach-Object { $_.Substring(3) })
            $pkgs = @($Sel | Where-Object { $_ -like 'app:*' } | ForEach-Object { $_.Substring(4) })
            $od = $Sel -contains 'onedrive'
            $ed = $Sel -contains 'edge'
            $ewv = $ed -and ($Sel -contains 'edgewv')
            if ($ids.Count + $pkgs.Count -eq 0 -and -not $od -and -not $ed) { return }
            $txt = "Vou criar um ponto de restauração e depois aplicar $($ids.Count) ajuste(s)"
            if ($pkgs.Count) { $txt += ", remover $($pkgs.Count) app(s) do Windows" }
            if ($od) { $txt += ', remover o OneDrive' }
            if ($ed) { $txt += $(if ($ewv) { ', remover o Microsoft Edge e o WebView2' } else { ', remover o Microsoft Edge (o WebView2 fica)' }) }
            $txt += '. Leva alguns minutos. Os ajustes podem ser desfeitos aqui mesmo; os apps voltam só pela Store. Reinicie o PC no final.'
            Show-AstraDialog -Title 'Aplicar o Modo Gamer Extremo?' -OkText 'Aplicar agora' -Glyph 0xE7BA -Text $txt -Action @{ Kind = 'custom'; Ids = $ids; Pkgs = $pkgs; OneDrive = $od; Edge = $ed; EdgeWv = $ewv; Run = {
                    param($a)
                    $Script:DiagStale = $true
                    Start-AstraJob -Code $Script:JobExtreme -Arguments @([string[]]$a.Ids, [string[]]$a.Pkgs, [bool]$a.OneDrive, [bool]$a.Edge, [bool]$a.EdgeWv) -OnComplete {
                        param($x)
                        Build-AstraHistory
                        Start-AstraStatusRefresh
                        $Script:ProgData['bloat'] = $null
                        $m = if ($x) { "$($x['Ok']) ajuste(s) aplicado(s)$(if ($x['Fail']) { ", $($x['Fail']) com problema (veja Atividade)" }), $($x['Apps']) app(s) removido(s)." } else { 'Veja os detalhes em Atividade.' }
                        if ($x -and $x['Edge']) { $m += $(if ($x['Edge']['Ok']) { $(if ($x['WebViewRemoved']) { ' Edge e WebView2 removidos.' } else { ' Edge removido (WebView2 mantido).' }) } else { ' O Edge não foi removido (veja Atividade).' }) }
                        Update-AstraEdgeCard
                        if ($x -and $x['Running']) { $m += " Serviços rodando agora: $($x['Running']). Depois de reiniciar esse número cai, porque os que foram para Manual não iniciam mais sozinhos." }
                        Show-AstraDialog -Info -Glyph 0xE777 -OkText 'Entendi' -Title 'Modo Gamer Extremo aplicado' -Text "$m Reinicie o PC para tudo fazer efeito. Se algo que você usa parar de funcionar, volte aqui e clique em Desfazer Modo Extremo."
                    }
                }
            }
        }
    }
}

# ---------------- Remover o Edge (mantém WebView2) ----------------
$Script:JobEdgeRemove = @'
param($Wv)
New-AstraRestorePoint -Description 'Astra Cleaner - antes de remover o Edge' | Out-Null
Remove-AstraEdge -RemoveWebView $Wv
'@
$Script:JobEdgeInstall = @'
Install-AstraEdge
'@

function Build-AstraEdgeCard {
    $bRem = New-AstraDlButton 'Remover Edge' 'Danger' $null { Request-AstraEdgeRemove }
    $bIns = New-AstraDlButton 'Reinstalar Edge' 'Ghost' $null { Request-AstraEdgeInstall }
    $c = New-AstraToolCard -Title 'Remover o Microsoft Edge' -Sub 'Tira o navegador Edge e impede o Windows de reinstalar ele sozinho. Você escolhe se mantém o WebView2 (recomendado: Discord, Steam, Office e Widgets usam) ou remove junto. Cria um ponto de restauração antes.' -Glyph 0xE774 -Buttons @($bRem, $bIns)
    $st = New-AstraText -Text '' -Size 12 -Bold -Color '#A1A1AA' -Wrap
    $st.Margin = New-AstraThickness 0 10 0 0
    [void]$c.Body.Children.Add($st)
    $Script:EdgeStatus = $st; $Script:EdgeBtnRemove = $bRem; $Script:EdgeBtnInstall = $bIns
    return $c.Card
}

function Update-AstraEdgeCard {
    if (-not $Script:EdgeStatus) { return }
    $i = $null
    try { $i = Get-AstraEdgeInfo } catch { }
    if (-not $i) { return }
    $wv = if ($i.WebView2) { "WebView2 instalado ($($i.WebView2))." } else { 'WebView2 não encontrado: ele vai ser instalado antes de remover o Edge.' }
    if ($i.Installed) {
        $Script:EdgeStatus.Text = "Edge instalado$(if ($i.Version) { " ($($i.Version))" }). $wv"
        $Script:EdgeBtnRemove.Content = 'Remover Edge'
        $Script:EdgeBtnRemove.Visibility = 'Visible'; $Script:EdgeBtnInstall.Visibility = 'Collapsed'
    } else {
        $wv = if ($i.WebView2) { "WebView2 instalado ($($i.WebView2))." } else { 'WebView2 não instalado (reinstale em Baixar programas > Componentes se algum app precisar).' }
        $Script:EdgeStatus.Text = "Edge removido$(if ($i.Blocked) { ' e bloqueado de voltar sozinho' }). $wv"
        $Script:EdgeBtnRemove.Content = 'Remover WebView2'
        $Script:EdgeBtnRemove.Visibility = $(if ($i.WebView2) { 'Visible' } else { 'Collapsed' }); $Script:EdgeBtnInstall.Visibility = 'Visible'
    }
}

function Request-AstraEdgeRemove {
    if ($Script:Job) { return }
    $i = Get-AstraEdgeInfo
    $items = @()
    if ($i.Installed) { $items += @{ Key = 'edge'; Title = 'Remover o navegador Microsoft Edge'; Sub = 'Links e PDFs passam a abrir no seu navegador padrão. O Windows fica bloqueado de reinstalar o Edge sozinho.'; Group = 'Edge'; Checked = $true } }
    $items += @{ Key = 'keep'; Title = 'Manter o WebView2 (recomendado)'; Sub = "Discord, Steam, Office, Widgets e vários apps usam ele para mostrar telas. $(if ($i.WebView2) { "Instalado: $($i.WebView2)." } else { 'Não está instalado separado: vai ser instalado antes.' })"; Group = 'WebView2: marque só uma opção'; Checked = $true }
    $items += @{ Key = 'remove'; Title = 'Remover também o WebView2'; Sub = 'Libera um pouco de disco e processos, mas apps que dependem dele podem parar de abrir ou pedir para instalar de novo. Dá para reinstalar em Baixar programas > Componentes.'; Group = 'WebView2: marque só uma opção'; Checked = $false; Danger = $true }
    Show-AstraPick -Title 'Remover o Microsoft Edge' -Sub 'Escolha se o WebView2 fica ou sai. Nada acontece até você confirmar na próxima tela.' -Items $items -OkText 'Continuar' -Danger -OnOk {
        param($Sel)
        $wv = ($Sel -contains 'remove') -and -not ($Sel -contains 'keep')
        if (($Sel -contains 'remove') -and ($Sel -contains 'keep')) { Show-AstraDialog -Info -Glyph 0xE946 -OkText 'OK' -Title 'Escolha só uma' -Text 'Marque Manter o WebView2 ou Remover também o WebView2, não as duas.'; return }
        $edge = $Sel -contains 'edge'
        if (-not $edge -and -not $wv) { return }
        $what = if ($edge -and $wv) { 'remover o Edge e o WebView2' } elseif ($edge) { 'remover o Edge (o WebView2 fica)' } else { 'remover o WebView2' }
        Show-AstraDialog -Title 'Confirmar remoção' -OkText 'Remover' -Glyph 0xE74D -Text "Vou criar um ponto de restauração e $what. Deixe outro navegador instalado e como padrão antes. Para voltar, use Reinstalar Edge aqui ou Downloads (Edge em Programas, WebView2 em Componentes)." -Action @{ Kind = 'custom'; Wv = $wv; Run = {
                param($a)
                Start-AstraJob -Code $Script:JobEdgeRemove -Arguments @([bool]$a.Wv) -OnComplete {
                    param($x)
                    Update-AstraEdgeCard
                    $ok = $x -and $x['Ok']
                    $t = if ($ok) { "Edge removido. $(if ($x['WebViewRemoved']) { 'WebView2 também removido.' } elseif ($x['WebView2']) { "WebView2 continua instalado ($($x['WebView2']))." } else { '' }) O Windows não reinstala o Edge sozinho. Reinicie o PC para sumir de vez da barra e do menu Iniciar." } elseif ($x -and $x['Reason'] -eq 'webview') { 'Cancelado: não consegui instalar o WebView2 antes, e sem ele vários apps parariam de funcionar. Nada foi removido.' } else { 'O desinstalador não concluiu. Reinicie o PC e tente de novo. Detalhes em Atividade.' }
                    Show-AstraDialog -Info -Glyph $(if ($ok) { 0xE73E } else { 0xE783 }) -OkText 'Entendi' -Title $(if ($ok) { 'Remoção concluída' } else { 'Remoção não concluída' }) -Text $t
                }
            }
        }
    }
}

function Request-AstraEdgeInstall {
    if ($Script:Job) { return }
    Start-AstraJob -Code $Script:JobEdgeInstall -OnComplete {
        param($x)
        Update-AstraEdgeCard
        Show-AstraDialog -Info -Glyph 0xE774 -OkText 'Entendi' -Title 'Microsoft Edge' -Text $(if ($x -and $x['Ok']) { 'Edge reinstalado e liberado para atualizar de novo.' } else { 'Não consegui reinstalar pelo winget. Baixe em microsoft.com/edge (o bloqueio já foi tirado).' })
    }
}

# ---------------- Ferramentas (relatório e RAM) ----------------
function Build-AstraToolsV11 {
    $panel = $Script:UI['ToolsPanel']
    $bRep = New-AstraDlButton 'Gerar relatório' 'Primary' $null { Request-AstraReport }
    $rep = New-AstraToolCard -Title 'Relatório do PC' -Sub 'Gera uma página com peças, temperaturas, discos, drivers, problemas encontrados e desligamentos inesperados. Salva na Área de Trabalho e já copia a versão em texto para colar em fórum ou Discord.' -Glyph 0xE9F9 -Buttons @($bRep)
    $panel.Children.Insert(1, $rep.Card)
    $bRam = New-AstraDlButton 'Liberar agora' 'Primary' $null { Request-AstraPurgeRam }
    $ram = New-AstraToolCard -Title 'Liberar RAM em espera' -Sub 'Devolve como memória livre o cache que o Windows segura "em espera". Ajuda jogos que engasgam por falta de RAM livre. Não fecha nenhum programa.' -Glyph 0xE964 -Buttons @($bRam)
    $panel.Children.Insert(2, $ram.Card)
}

function Initialize-AstraV11 {
    $Script:ProcSort = 'Cpu'
    $Script:ProcRows = @()
    $Script:ProcSeen = $null
    $Script:LastFindings = @()
    Build-AstraProcChips
    Build-AstraToolsV11
    $Script:UI['RiskPanel'].Children.Insert(0, (Build-AstraExtremeCard))
    Update-AstraExtremeCard
    $Script:UI['RiskPanel'].Children.Insert(1, (Build-AstraEdgeCard))
    Update-AstraEdgeCard
    $Script:UI['NavMonitor'].Add_Checked({ Show-AstraPage 'Monitor' })
    $Script:UI['BtnPurgeRam'].Add_Click({ Request-AstraPurgeRam })
    $Script:UI['ChkProcHideSys'].Add_Click({ $Script:ProcSeen = $null; Update-AstraProcView })
}
