# ---------------- Busca: acha qualquer página, ajuste, ferramenta, conserto ou download ----------------
# Abre com o botão "Buscar" no topo, Ctrl+K ou Ctrl+F. Setas escolhem, Enter abre, Esc fecha.

# Tira acentos e deixa minúsculo: "Otimização" e "otimizacao" viram a mesma coisa
function ConvertTo-AstraSearchKey {
    param([string]$Text)
    if (-not $Text) { return '' }
    $d = $Text.ToLowerInvariant().Normalize([Text.NormalizationForm]::FormD)
    $sb = New-Object System.Text.StringBuilder
    foreach ($ch in $d.ToCharArray()) {
        if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($ch) -ne [Globalization.UnicodeCategory]::NonSpacingMark) { [void]$sb.Append($ch) }
    }
    return $sb.ToString()
}

# Páginas do menu, com palavras que as pessoas costumam procurar
function Get-AstraSearchPages {
    return @(
        @{ Page = 'Dashboard'; Title = 'Início'; Sub = 'Nota do PC e por onde começar'; Glyph = 0xE80F; Words = 'inicio painel nota pontuacao resumo home' }
        @{ Page = 'Diag'; Title = 'Verificar problemas'; Sub = 'Diagnóstico completo do PC'; Glyph = 0xE9D9; Words = 'diagnostico problemas erros saude corrigir desligamento tela azul queda travando lento' }
        @{ Page = 'Game'; Title = 'Jogos: FPS e lag'; Sub = 'O que muda o FPS e o input lag'; Glyph = 0xE7FC; Words = 'fps lag jogos jogo input latencia nvidia msi xmp expo hz monitor ping' }
        @{ Page = 'Tweaks'; Title = 'Ajustes do Windows'; Sub = 'Todos os ajustes com interruptor'; Glyph = 0xE945; Words = 'otimizacoes otimizar ajustes tweaks windows registro privacidade telemetria' }
        @{ Page = 'Clean'; Title = 'Limpar espaço'; Sub = 'Temporários, caches e lixeira'; Glyph = 0xE74D; Words = 'limpeza limpar lixo temporarios temp espaco cache disco cheio' }
        @{ Page = 'Startup'; Title = 'Programas ao ligar'; Sub = 'O que abre junto com o Windows'; Glyph = 0xE7E8; Words = 'inicializacao boot ligar iniciar startup demora para ligar' }
        @{ Page = 'Programs'; Title = 'Meus programas'; Sub = 'Atualizar, instalar e desinstalar'; Glyph = 0xE71D; Words = 'programas apps desinstalar remover atualizar instalar winget bloatware' }
        @{ Page = 'Downloads'; Title = 'Baixar programas'; Sub = 'Drivers, componentes, jogos e programas'; Glyph = 0xE896; Words = 'baixar download drivers componentes visual c++ directx java' }
        @{ Page = 'Monitor'; Title = 'O que está pesando'; Sub = 'Uso de CPU, RAM e disco ao vivo'; Glyph = 0xE9D2; Words = 'processos cpu ram memoria uso pesando gerenciador de tarefas lento' }
        @{ Page = 'Tools'; Title = 'Ferramentas'; Sub = 'Consertos de 1 clique e testes'; Glyph = 0xE90F; Words = 'ferramentas consertar reparar dns internet sfc dism backup relatorio' }
        @{ Page = 'Fixs'; Title = 'FIXS'; Sub = 'Consertos prontos para jogos'; Glyph = 0xE90F; Words = 'fixs fix minecraft bedrock gaming services xbox store consertar jogo nao abre' }
        @{ Page = 'History'; Title = 'Desfazer mudanças'; Sub = 'Tudo o que o Astra mudou'; Glyph = 0xE7A7; Words = 'desfazer historico voltar reverter restaurar' }
        @{ Page = 'Compat'; Title = 'Compatibilidade'; Sub = 'Anti-cheat, TPM, Secure Boot e Windows 11'; Glyph = 0xE72E; Words = 'anti cheat anticheat vanguard valorant lol faceit tpm secure boot windows 11 virtualizacao' }
        @{ Page = 'Risk'; Title = 'Avançado (cuidado)'; Sub = 'Opções que reduzem a segurança'; Glyph = 0xE7BA; Words = 'avancado cuidado defender antivirus firewall remover edge microsoft edge webview extremo modo gamer uac spectre' }
    )
}

# Junta o texto de um cartão (título + descrição) para a busca
function Get-AstraElementText {
    param($El, [int]$Max = 600)
    $sb = New-Object System.Text.StringBuilder
    $stack = New-Object System.Collections.Stack
    $stack.Push($El)
    while ($stack.Count -gt 0 -and $sb.Length -lt $Max) {
        $e = $stack.Pop()
        if ($e -is [System.Windows.Controls.TextBlock]) { if ($e.Text) { [void]$sb.Append(' ').Append($e.Text) }; continue }
        if ($e -is [System.Windows.Controls.Decorator]) { if ($e.Child) { $stack.Push($e.Child) }; continue }
        if ($e -is [System.Windows.Controls.Panel]) { for ($i = $e.Children.Count - 1; $i -ge 0; $i--) { $stack.Push($e.Children[$i]) }; continue }
        if ($e -is [System.Windows.Controls.ContentControl] -and $e.Content -is [System.Windows.DependencyObject]) { $stack.Push($e.Content) }
    }
    return $sb.ToString()
}

# Cartões que já foram montados nas páginas (Ferramentas, Jogos, FIXS, Verificar, Compatibilidade, Avançado)
function Get-AstraSearchCards {
    $out = New-Object System.Collections.Generic.List[object]
    $panels = [ordered]@{ ToolsPanel = 'Tools'; GamePanel = 'Game'; FixsPanel = 'Fixs'; DiagPanel = 'Diag'; CompatPanel = 'Compat'; RiskPanel = 'Risk' }
    $pageNames = @{}
    foreach ($p in (Get-AstraSearchPages)) { $pageNames[$p.Page] = $p.Title }
    foreach ($name in $panels.Keys) {
        $panel = $Script:UI[$name]
        if (-not $panel -or -not ($panel -is [System.Windows.Controls.Panel])) { continue }
        $page = $panels[$name]
        $queue = New-Object System.Collections.Queue
        foreach ($c in @($panel.Children)) { $queue.Enqueue(@($c, 0)) }
        while ($queue.Count -gt 0) {
            $item = $queue.Dequeue(); $el = $item[0]; $depth = $item[1]
            if (-not $el -or $el.Visibility -ne 'Visible') { continue }
            # Grupos (StackPanel/WrapPanel com vários cartões) são abertos; o resto vira um resultado
            if ($el -is [System.Windows.Controls.Panel] -and $el.Children.Count -gt 1 -and $depth -lt 3 -and -not ($el -is [System.Windows.Controls.Grid])) {
                foreach ($c in @($el.Children)) { $queue.Enqueue(@($c, ($depth + 1))) }
                continue
            }
            if ($el -is [System.Windows.Controls.TextBlock]) { continue }
            $title = Find-AstraCardTitle $el
            if (-not $title) { continue }
            $text = Get-AstraElementText $el
            $sub = ($text.Replace($title, '').Trim() -replace '\s+', ' ')
            if ($sub.Length -gt 110) { $sub = $sub.Substring(0, 107).TrimEnd() + '...' }
            $out.Add(@{ Kind = 'card'; Page = $page; El = $el; Title = $title; Sub = $sub; Where = $pageNames[$page]; Glyph = 0xE8A7; Words = $text })
        }
    }
    return $out
}

# Monta a lista completa do que pode ser encontrado
function Get-AstraSearchIndex {
    $idx = New-Object System.Collections.Generic.List[object]
    foreach ($p in (Get-AstraSearchPages)) {
        if (-not $Script:UI["Page$($p.Page)"]) { continue }
        $idx.Add(@{ Kind = 'page'; Page = $p.Page; Title = $p.Title; Sub = $p.Sub; Where = 'Página'; Glyph = $p.Glyph; Words = $p.Words })
    }
    foreach ($t in @(Get-AstraProgTabDefs)) {
        $idx.Add(@{ Kind = 'progtab'; Page = 'Programs'; Tab = $t.Key; Title = "$($t.Label) programas"; Sub = 'Aba de Meus programas'; Where = 'Meus programas'; Glyph = 0xE71D; Words = $t.Label })
    }
    foreach ($t in @($Script:AllTweaks)) {
        if (-not $t -or -not $t.name) { continue }
        if ($t.fix) { $page = 'Diag'; $where = 'Verificar problemas' }
        elseif ($t.category -in 'Cuidado', 'Extremo') { $page = 'Risk'; $where = 'Avançado (cuidado)' }
        else { $page = 'Tweaks'; $where = "Ajustes do Windows · $($t.category)" }
        $idx.Add(@{ Kind = 'tweak'; Page = $page; Title = [string]$t.name; Sub = [string]$t.description; Where = $where; Glyph = 0xE945; Words = "$($t.id) $($t.category)" })
    }
    $dl = @()
    if ($Script:Sync -and $Script:Sync.DlItems) { $dl = @($Script:Sync.DlItems) }
    foreach ($d in $dl) {
        if (-not $d -or -not $d.Name) { continue }
        $idx.Add(@{ Kind = 'download'; Page = 'Downloads'; Title = [string]$d.Name; Sub = [string]$d.Desc; Where = "Baixar programas · $($d.Cat)"; Glyph = 0xE896; Words = "$($d.Group) $($d.Winget)" })
    }
    foreach ($c in (Get-AstraSearchCards)) { $idx.Add($c) }
    foreach ($i in $idx) {
        $i.KeyTitle = ConvertTo-AstraSearchKey $i.Title
        $i.KeyAll = ConvertTo-AstraSearchKey ("$($i.Title) $($i.Sub) $($i.Where) $($i.Words)")
    }
    return $idx
}

# Todas as palavras precisam aparecer. Título na frente vale mais.
function Find-AstraSearch {
    param([string]$Query, [int]$Max = 40)
    $q = ConvertTo-AstraSearchKey $Query
    $words = @($q -split '\s+' | Where-Object { $_ })
    if (-not $words.Count) { return @() }
    $hits = New-Object System.Collections.Generic.List[object]
    foreach ($i in $Script:SearchIndex) {
        $ok = $true
        foreach ($w in $words) {
            if ($i.KeyAll.IndexOf($w) -ge 0) { continue }
            # Aceita variações simples: otimizacao ~ otimizacoes, limpeza ~ limpezas
            if ($w.Length -ge 6 -and $i.KeyAll.IndexOf($w.Substring(0, $w.Length - 2)) -ge 0) { continue }
            $ok = $false; break
        }
        if (-not $ok) { continue }
        $score = 0
        if ($i.KeyTitle.StartsWith($q)) { $score += 100 }
        elseif ($i.KeyTitle.Contains($q)) { $score += 60 }
        foreach ($w in $words) { if ($i.KeyTitle.Contains($w)) { $score += 15 } }
        if ($i.Kind -eq 'page') { $score += 10 }
        $hits.Add([pscustomobject]@{ Item = $i; Score = $score })
    }
    return @($hits | Sort-Object -Property @{ Expression = 'Score'; Descending = $true }, @{ Expression = { $_.Item.Title } } | Select-Object -First $Max | ForEach-Object { $_.Item })
}

function New-AstraSearchRow {
    param($Item, [bool]$Selected)
    $b = New-Object System.Windows.Controls.Border
    $b.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $b.Padding = New-AstraThickness 12 9 12 9
    $b.Margin = New-AstraThickness 0 0 0 2
    $b.Background = New-AstraBrush $(if ($Selected) { '#1F1F23' } else { '#00000000' })
    $b.Cursor = 'Hand'
    $b.Tag = $Item
    $g = New-AstraGrid @('auto', '1', 'auto')
    $ic = New-AstraText -Text ([string][char][int]$Item.Glyph) -Size 15 -Color '#A1A1AA'
    $ic.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $ic.VerticalAlignment = 'Center'
    $ic.Margin = New-AstraThickness 2 0 14 0
    [void]$g.Children.Add($ic)
    $sp = New-Object System.Windows.Controls.StackPanel
    $t = New-AstraText -Text $Item.Title -Size 13.5 -Bold -Color '#F4F4F5'
    $t.TextTrimming = 'CharacterEllipsis'
    [void]$sp.Children.Add($t)
    if ($Item.Sub) {
        $s = New-AstraText -Text $Item.Sub -Size 11.5 -Color '#8B8B94'
        $s.TextTrimming = 'CharacterEllipsis'
        $s.Margin = New-AstraThickness 0 2 0 0
        [void]$sp.Children.Add($s)
    }
    [System.Windows.Controls.Grid]::SetColumn($sp, 1)
    [void]$g.Children.Add($sp)
    $w = New-AstraText -Text $Item.Where -Size 11 -Color '#71717A'
    $w.VerticalAlignment = 'Center'
    $w.Margin = New-AstraThickness 14 0 0 0
    [System.Windows.Controls.Grid]::SetColumn($w, 2)
    [void]$g.Children.Add($w)
    $b.Child = $g
    $b.Add_MouseEnter({ param($s, $e) if ($s.Tag -ne $Script:SearchSel) { $s.Background = New-AstraBrush '#18181B' } })
    $b.Add_MouseLeave({ param($s, $e) if ($s.Tag -ne $Script:SearchSel) { $s.Background = New-AstraBrush '#00000000' } })
    $b.Add_MouseLeftButtonUp({ param($s, $e) Open-AstraSearchItem $s.Tag })
    return $b
}

function Update-AstraSearchResults {
    $list = $Script:Search.List
    $list.Children.Clear()
    $q = $Script:Search.Box.Text
    $Script:Search.Hint.Visibility = if ($q) { 'Collapsed' } else { 'Visible' }
    if (-not $q -or -not $q.Trim()) {
        $Script:SearchHits = @(Get-AstraSearchPages | ForEach-Object { $p = $_; $Script:SearchIndex | Where-Object { $_.Kind -eq 'page' -and $_.Page -eq $p.Page } | Select-Object -First 1 })
        $head = New-AstraText -Text 'PÁGINAS' -Size 10.5 -Bold -Color '#71717A'
        $head.Margin = New-AstraThickness 12 4 0 8
        [void]$list.Children.Add($head)
    } else {
        $Script:SearchHits = @(Find-AstraSearch $q)
    }
    if (-not $Script:SearchHits.Count) {
        $none = New-AstraText -Text "Nada encontrado para ""$q"". Tente outra palavra, como fps, limpar, minecraft ou desinstalar." -Size 12.5 -Color '#8B8B94' -Wrap
        $none.Margin = New-AstraThickness 12 14 12 14
        [void]$list.Children.Add($none)
        $Script:SearchSel = $null
        return
    }
    if ($Script:SearchHits -notcontains $Script:SearchSel) { $Script:SearchSel = $Script:SearchHits[0] }
    foreach ($h in $Script:SearchHits) { [void]$list.Children.Add((New-AstraSearchRow -Item $h -Selected ($h -eq $Script:SearchSel))) }
    $Script:Search.CountText.Text = if ($q) { "$($Script:SearchHits.Count) resultado(s)" } else { '' }
}

function Move-AstraSearchSel {
    param([int]$Delta)
    $hits = @($Script:SearchHits)
    if (-not $hits.Count) { return }
    $i = [array]::IndexOf($hits, $Script:SearchSel)
    $i = [math]::Max(0, [math]::Min($hits.Count - 1, $i + $Delta))
    $Script:SearchSel = $hits[$i]
    foreach ($row in @($Script:Search.List.Children)) {
        if ($row -is [System.Windows.Controls.Border] -and $row.Tag) {
            $on = ($row.Tag -eq $Script:SearchSel)
            $row.Background = New-AstraBrush $(if ($on) { '#1F1F23' } else { '#00000000' })
            if ($on) { $row.BringIntoView() }
        }
    }
}

function Show-AstraSearch {
    $Script:SearchIndex = Get-AstraSearchIndex
    $Script:SearchSel = $null
    $Script:Search.Overlay.Visibility = 'Visible'
    $Script:Search.Box.Text = ''
    Update-AstraSearchResults
    Start-AstraFadeIn -El $Script:Search.Card -Ms 180 -Dy -8
    [void]$Script:Search.Box.Focus()
    [void][System.Windows.Input.Keyboard]::Focus($Script:Search.Box)
}

function Hide-AstraSearch { $Script:Search.Overlay.Visibility = 'Collapsed' }

function Open-AstraSearchItem {
    param($Item)
    if (-not $Item) { return }
    Hide-AstraSearch
    Show-AstraPage $Item.Page
    switch ($Item.Kind) {
        'tweak' {
            if ($Item.Page -eq 'Tweaks' -and $Script:UI['SearchBox']) { $Script:UI['SearchBox'].Text = $Item.Title }
        }
        'download' {
            if ($Script:UI['DlSearch']) { $Script:UI['DlSearch'].Text = $Item.Title }
        }
        'progtab' { Set-AstraProgTab $Item.Tab }
        'card' {
            $el = $Item.El
            # Espera a página aparecer e rola até o cartão, com um brilho rápido para achar fácil
            $act = {
                try {
                    $el.BringIntoView()
                    $op = New-Object System.Windows.Media.Animation.DoubleAnimation(0.35, 1.0, [TimeSpan]::FromMilliseconds(900))
                    $el.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $op)
                } catch { }
            }.GetNewClosure()
            [void]$Script:Window.Dispatcher.BeginInvoke([Action]$act, [System.Windows.Threading.DispatcherPriority]::Loaded)
        }
    }
}

function Initialize-AstraSearch {
    $Script:Search = @{}
    $Script:SearchIndex = @()
    $Script:SearchHits = @()

    # ---- Botão no topo, ao lado do "AO VIVO" ----
    $pill = $Script:UI['LivePill']
    $bar = $pill.Parent
    $btn = New-Object System.Windows.Controls.Border
    $btn.CornerRadius = New-Object System.Windows.CornerRadius(14)
    $btn.Background = New-AstraBrush '#141416'
    $btn.BorderBrush = New-AstraBrush '#232326'
    $btn.BorderThickness = New-AstraThickness 1 1 1 1
    $btn.Padding = New-AstraThickness 12 6 10 6
    $btn.Margin = New-AstraThickness 0 0 10 0
    $btn.VerticalAlignment = 'Center'
    $btn.Cursor = 'Hand'
    $btn.ToolTip = 'Procurar qualquer função do Astra (Ctrl+K)'
    [System.Windows.Shell.WindowChrome]::SetIsHitTestVisibleInChrome($btn, $true)
    $bs = New-Object System.Windows.Controls.StackPanel
    $bs.Orientation = 'Horizontal'
    $gi = New-AstraText -Text ([string][char]0xE721) -Size 12 -Color '#A1A1AA'
    $gi.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $gi.VerticalAlignment = 'Center'
    [void]$bs.Children.Add($gi)
    $bt = New-AstraText -Text 'Buscar' -Size 11.5 -Bold -Color '#E4E4E7'
    $bt.Margin = New-AstraThickness 8 0 10 0
    $bt.VerticalAlignment = 'Center'
    [void]$bs.Children.Add($bt)
    $kb = New-Object System.Windows.Controls.Border
    $kb.CornerRadius = New-Object System.Windows.CornerRadius(6)
    $kb.Background = New-AstraBrush '#1F1F23'
    $kb.Padding = New-AstraThickness 6 1 6 1
    $kb.Child = (New-AstraText -Text 'Ctrl K' -Size 10 -Color '#8B8B94')
    [void]$bs.Children.Add($kb)
    $btn.Child = $bs
    $btn.Add_MouseEnter({ param($s, $e) $s.BorderBrush = New-AstraBrush '#3F3F46' })
    $btn.Add_MouseLeave({ param($s, $e) $s.BorderBrush = New-AstraBrush '#232326' })
    $btn.Add_MouseLeftButtonUp({ Show-AstraSearch })
    $bar.Children.Insert($bar.Children.IndexOf($pill), $btn)

    # ---- Janela de busca por cima de tudo ----
    $root = $Script:UI['DialogOverlay'].Parent
    $ov = New-Object System.Windows.Controls.Grid
    $ov.Background = New-AstraBrush '#B3050506'
    $ov.Visibility = 'Collapsed'
    [System.Windows.Controls.Grid]::SetColumnSpan($ov, 2)
    [System.Windows.Controls.Panel]::SetZIndex($ov, 50)
    $ov.Add_MouseLeftButtonDown({ param($s, $e) if ($e.OriginalSource -eq $s) { Hide-AstraSearch } })

    $card = New-Object System.Windows.Controls.Border
    $card.Width = 680
    $card.MaxHeight = 560
    $card.VerticalAlignment = 'Top'
    $card.HorizontalAlignment = 'Center'
    $card.Margin = New-AstraThickness 0 90 0 40
    $card.CornerRadius = New-Object System.Windows.CornerRadius(18)
    $card.Background = New-AstraBrush '#111113'
    $card.BorderBrush = New-AstraBrush '#2A2A2E'
    $card.BorderThickness = New-AstraThickness 1 1 1 1
    $card.Padding = New-AstraThickness 10 10 10 10
    $sh = New-Object System.Windows.Media.Effects.DropShadowEffect
    $sh.BlurRadius = 40; $sh.ShadowDepth = 8; $sh.Opacity = 0.55; $sh.Color = [System.Windows.Media.Colors]::Black
    $card.Effect = $sh

    $cg = New-Object System.Windows.Controls.Grid
    foreach ($h in 'Auto', '*', 'Auto') {
        $rd = New-Object System.Windows.Controls.RowDefinition
        $rd.Height = if ($h -eq '*') { New-Object System.Windows.GridLength(1, 'Star') } else { [System.Windows.GridLength]::Auto }
        [void]$cg.RowDefinitions.Add($rd)
    }

    # Campo de texto
    $boxWrap = New-Object System.Windows.Controls.Grid
    $boxWrap.Margin = New-AstraThickness 4 2 4 8
    $mg = New-AstraText -Text ([string][char]0xE721) -Size 16 -Color '#8B8B94'
    $mg.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $mg.VerticalAlignment = 'Center'
    $mg.Margin = New-AstraThickness 10 0 0 0
    $mg.IsHitTestVisible = $false
    $box = New-Object System.Windows.Controls.TextBox
    $box.FontSize = 17
    $box.Foreground = New-AstraBrush '#F4F4F5'
    $box.CaretBrush = New-AstraBrush '#E4E4E7'
    $box.Background = New-AstraBrush '#00000000'
    $box.BorderThickness = New-AstraThickness 0 0 0 0
    $box.Padding = New-AstraThickness 38 10 80 10
    $box.VerticalContentAlignment = 'Center'
    $hint = New-AstraText -Text 'O que você quer fazer? Ex.: fps, limpar, minecraft, desinstalar' -Size 15 -Color '#5A5A63'
    $hint.VerticalAlignment = 'Center'
    $hint.Margin = New-AstraThickness 42 0 0 0
    $hint.IsHitTestVisible = $false
    $esc = New-Object System.Windows.Controls.Border
    $esc.CornerRadius = New-Object System.Windows.CornerRadius(6)
    $esc.Background = New-AstraBrush '#1F1F23'
    $esc.Padding = New-AstraThickness 7 2 7 2
    $esc.HorizontalAlignment = 'Right'
    $esc.VerticalAlignment = 'Center'
    $esc.Margin = New-AstraThickness 0 0 10 0
    $esc.Child = (New-AstraText -Text 'Esc' -Size 10.5 -Color '#8B8B94')
    $esc.Cursor = 'Hand'
    $esc.Add_MouseLeftButtonUp({ Hide-AstraSearch })
    foreach ($x in $box, $mg, $hint, $esc) { [void]$boxWrap.Children.Add($x) }
    [void]$cg.Children.Add($boxWrap)

    $line = New-Object System.Windows.Controls.Border
    $line.Height = 1
    $line.Background = New-AstraBrush '#232326'
    $line.VerticalAlignment = 'Bottom'
    $line.Margin = New-AstraThickness -10 0 -10 0
    [void]$boxWrap.Children.Add($line)

    # Resultados
    $sv = New-Object System.Windows.Controls.ScrollViewer
    $sv.VerticalScrollBarVisibility = 'Auto'
    $sv.Margin = New-AstraThickness 0 6 0 0
    [System.Windows.Controls.Grid]::SetRow($sv, 1)
    $list = New-Object System.Windows.Controls.StackPanel
    $sv.Content = $list
    [void]$cg.Children.Add($sv)

    # Rodapé com os atalhos
    $foot = New-Object System.Windows.Controls.DockPanel
    $foot.Margin = New-AstraThickness 12 8 12 2
    [System.Windows.Controls.Grid]::SetRow($foot, 2)
    $keys = New-AstraText -Text '↑ ↓ escolher    Enter abrir    Esc fechar' -Size 11 -Color '#5A5A63'
    [void]$foot.Children.Add($keys)
    $count = New-AstraText -Text '' -Size 11 -Color '#5A5A63'
    $count.HorizontalAlignment = 'Right'
    [void]$foot.Children.Add($count)
    [void]$cg.Children.Add($foot)

    $card.Child = $cg
    [void]$ov.Children.Add($card)
    [void]$root.Children.Add($ov)

    $Script:Search = @{ Overlay = $ov; Card = $card; Box = $box; Hint = $hint; List = $list; CountText = $count; Scroll = $sv }

    $box.Add_TextChanged({ Update-AstraSearchResults })
    $box.Add_PreviewKeyDown({
            param($s, $e)
            switch ($e.Key) {
                'Down' { Move-AstraSearchSel 1; $e.Handled = $true }
                'Up' { Move-AstraSearchSel -1; $e.Handled = $true }
                'Return' { Open-AstraSearchItem $Script:SearchSel; $e.Handled = $true }
                'Escape' { Hide-AstraSearch; $e.Handled = $true }
            }
        })

    # Atalhos globais: Ctrl+K ou Ctrl+F abrem a busca
    $Script:Window.Add_PreviewKeyDown({
            param($s, $e)
            $ctrl = ([System.Windows.Input.Keyboard]::Modifiers -band [System.Windows.Input.ModifierKeys]::Control) -ne 0
            if ($ctrl -and ($e.Key -eq 'K' -or $e.Key -eq 'F')) {
                if ($Script:Search.Overlay.Visibility -eq 'Visible') { Hide-AstraSearch } else { Show-AstraSearch }
                $e.Handled = $true
            } elseif ($e.Key -eq 'Escape' -and $Script:Search.Overlay.Visibility -eq 'Visible') {
                Hide-AstraSearch; $e.Handled = $true
            }
        })
}
