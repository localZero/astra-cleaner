# Astra Cleaner Optimizations - telas da v1.0: central de downloads, fila, Windows Update, ferramentas novas, kit pós-formatação e contadores do menu

# ---------------- Contadores no menu ----------------
function Set-AstraNavBadge {
    param([string]$Name, [string]$Text, [string]$Bg = '#1E3A8A', [string]$Fg = '#DBEAFE', [string]$Tip = '')
    $b = $Script:UI["Badge$Name"]
    if (-not $b) { return }
    $t = $Script:UI["Badge${Name}Text"]
    if (-not $Text) { $b.Visibility = 'Collapsed'; $b.Tag = $null; return }
    $changed = ([string]$b.Tag) -ne $Text -or $b.Visibility -ne 'Visible'
    $t.Text = $Text
    $b.Background = New-AstraBrush $Bg
    $t.Foreground = New-AstraBrush $Fg
    $b.ToolTip = $(if ($Tip) { $Tip } else { $null })
    $b.Visibility = 'Visible'
    $b.Tag = $Text
    if ($changed) {
        $pop = New-Object System.Windows.Media.Animation.DoubleAnimation(0.4, 1, (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(380))))
        $pop.EasingFunction = New-AstraEase 'Back'
        $b.RenderTransform.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleXProperty, $pop)
        $b.RenderTransform.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleYProperty, $pop)
    }
}

function Update-AstraNavBadges {
    # Programas: atualizações do winget + do Windows Update
    $up = if ($null -ne $Script:ProgData['update']) { @($Script:ProgData['update']).Count } else { 0 }
    $wu = if ($null -ne $Script:ProgData['wu']) { @($Script:ProgData['wu']).Count } else { 0 }
    $n = $up + $wu
    Set-AstraNavBadge 'Programs' $(if ($n -gt 0) { [string]$n } else { '' }) -Tip "$up programa(s) e $wu atualização(ões) do Windows disponíveis"
    # Downloads: o que está baixando agora, senão o que falta/está velho
    $active = 0
    if ($Script:Sync.DlItems) { $active = @($Script:Sync.DlItems | Where-Object { $_.State -in 'fila', 'baixando', 'verificando', 'instalando' }).Count }
    if ($active -gt 0) { Set-AstraNavBadge 'Downloads' ([string][char]0x2193 + " $active") -Bg '#14532D' -Fg '#BBF7D0' -Tip "$active download(s) em andamento" }
    elseif ($Script:DlData) {
        $miss = @($Script:DlData | Where-Object { ($_.Rec -and $_.Status -eq 'missing') -or $_.Status -eq 'outdated' }).Count
        Set-AstraNavBadge 'Downloads' $(if ($miss -gt 0) { [string]$miss } else { '' }) -Bg '#422006' -Fg '#FDE68A' -Tip 'Recomendados que faltam e itens com versão nova'
    } else { Set-AstraNavBadge 'Downloads' '' }
}

# Verificação em segundo plano ao abrir o app (não trava as outras tarefas)
$Script:AstraBadgeScript = @'
$res = @{}
try { if ((Test-AstraWinget).State -eq 'ok') { $res.Update = @(Get-AstraWingetUpgrades) } } catch { }
try { $res.Dl = Get-AstraDownloadStatus } catch { }
$AstraSync.BadgeData = $res
'@

function Start-AstraBadgeScan {
    try {
        $rs = New-AstraRunspace
        $ps = [powershell]::Create()
        $ps.Runspace = $rs
        [void]$ps.AddScript($Script:AstraBadgeScript)
        $Script:BadgeJob = @{ PS = $ps; RS = $rs; Handle = $ps.BeginInvoke() }
    } catch { }
}

function Receive-AstraBadgeScan {
    $j = $Script:BadgeJob
    if (-not $j -or -not $j.Handle.IsCompleted) { return }
    $Script:BadgeJob = $null
    try { [void]$j.PS.EndInvoke($j.Handle) } catch { }
    try { $j.PS.Dispose(); $j.RS.Dispose() } catch { }
    $d = $Script:Sync.BadgeData
    if (-not $d -or -not $d['Dl']) { if ($Script:DlLoading -and -not $Script:Job) { $Script:DlLoading = $false; Start-AstraDlScan } }
    if (-not $d) { return }
    if ($null -ne $d['Update'] -and $null -eq $Script:ProgData['update']) { $Script:ProgData['update'] = @($d['Update']) }
    if ($d['Dl'] -and -not $Script:DlData) { $Script:DlLoading = $false; Set-AstraDlData $d['Dl'] }
    Update-AstraNavBadges
}

# ---------------- Central de downloads ----------------
function Get-AstraDlCats { return @('Todos', 'Drivers', 'Componentes', 'Jogos', 'Programas', 'Ferramentas') }
function Get-AstraDlStatusDefs {
    return @(
        @{ Key = 'all'; Label = 'Tudo' }
        @{ Key = 'missing'; Label = 'Não instalados' }
        @{ Key = 'outdated'; Label = 'Com versão nova' }
        @{ Key = 'installed'; Label = 'Instalados' }
    )
}

function Set-AstraDlData {
    param($R)
    $Script:DlData = @($R['Items'])
    $Script:DlWinget = [bool]$R['Winget']
    $Script:DlMap = @{}
    foreach ($it in $Script:DlData) { $Script:DlMap[$it.Key] = $it }
    if ($Script:CurrentPage -eq 'Downloads') { Build-AstraDlFilters; Show-AstraDlList }
}

function Get-AstraDlCatGlyph {
    param([string]$Cat)
    switch ($Cat) { 'Todos' { 0xE8FD } 'Drivers' { 0xE964 } 'Componentes' { 0xE74C } 'Jogos' { 0xE7FC } 'Programas' { 0xE71D } 'Ferramentas' { 0xE90F } default { 0 } }
}

# Conteúdo de um filtro: ícone + nome + contador em "pílula"
function New-AstraChipContent {
    param([int]$Glyph = 0, [string]$Text, [int]$Count = -1, [bool]$On = $false)
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Orientation = 'Horizontal'
    if ($Glyph) {
        $ic = New-Object System.Windows.Controls.TextBlock
        $ic.Text = [string][char]$Glyph
        $ic.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
        $ic.FontSize = 12
        $ic.VerticalAlignment = 'Center'
        $ic.Margin = New-AstraThickness 0 0 7 0
        [void]$sp.Children.Add($ic)
    }
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $Text
    $t.VerticalAlignment = 'Center'
    [void]$sp.Children.Add($t)
    if ($Count -ge 0) {
        $pill = New-Object System.Windows.Controls.Border
        $pill.CornerRadius = New-Object System.Windows.CornerRadius(8)
        $pill.Background = New-AstraBrush $(if ($On) { '#26262A' } else { '#26262B' })
        $pill.Padding = New-AstraThickness 6 0 6 1
        $pill.Margin = New-AstraThickness 7 0 0 0
        $pill.VerticalAlignment = 'Center'
        $ct = New-Object System.Windows.Controls.TextBlock
        $ct.Text = [string]$Count
        $ct.FontSize = 11
        $ct.FontWeight = [System.Windows.FontWeights]::SemiBold
        $ct.Foreground = New-AstraBrush $(if ($On) { '#F4F4F5' } else { '#9A9AA3' })
        $pill.Child = $ct
        [void]$sp.Children.Add($pill)
    }
    return $sp
}

function Build-AstraDlFilters {
    $wp = $Script:UI['DlCats']
    $wp.Children.Clear()
    foreach ($c in (Get-AstraDlCats)) {
        $n = if ($Script:DlData) { if ($c -eq 'Todos') { @($Script:DlData).Count } else { @($Script:DlData | Where-Object { $_.Cat -eq $c }).Count } } else { 0 }
        $b = New-Object System.Windows.Controls.Button
        $on = ($Script:DlCat -eq $c)
        $b.Content = New-AstraChipContent -Glyph (Get-AstraDlCatGlyph $c) -Text $c -Count $(if ($Script:DlData) { $n } else { -1 }) -On $on
        $b.Tag = $c
        $b.Style = $Script:Window.FindResource($(if ($on) { 'ChipOn' } else { 'Chip' }))
        $b.Add_Click({ param($s, $e) $Script:DlCat = [string]$s.Tag; Build-AstraDlFilters; Show-AstraDlList })
        [void]$wp.Children.Add($b)
    }
    $ws = $Script:UI['DlStatusChips']
    $ws.Children.Clear()
    foreach ($d in (Get-AstraDlStatusDefs)) {
        $b = New-Object System.Windows.Controls.Button
        $n = if ($Script:DlData -and $d.Key -ne 'all') { @($Script:DlData | Where-Object { ($Script:DlCat -eq 'Todos' -or $_.Cat -eq $Script:DlCat) -and $_.Status -eq $d.Key }).Count } else { -1 }
        $on = ($Script:DlStatus -eq $d.Key)
        $b.Content = New-AstraChipContent -Text $d.Label -Count $n -On $on
        $b.Tag = $d.Key
        $b.Style = $Script:Window.FindResource($(if ($on) { 'ChipOn' } else { 'Chip' }))
        $b.Padding = New-AstraThickness 11 4 11 4
        $b.FontSize = 12
        $b.Add_Click({ param($s, $e) $Script:DlStatus = [string]$s.Tag; Build-AstraDlFilters; Show-AstraDlList })
        [void]$ws.Children.Add($b)
    }
}

function Start-AstraDlScan {
    if ($Script:Job) { return }
    $Script:DlLoading = $true
    Show-AstraDlList
    Start-AstraJob -Code $Script:JobDlStatus -OnComplete {
        param($r)
        $Script:DlLoading = $false
        if ($r) { Set-AstraDlData $r } else { Show-AstraDlList }
        Update-AstraNavBadges
    }
}

$Script:JobDlStatus = @'
Get-AstraDownloadStatus
'@

function Add-AstraPanelHeader {
    param($Panel, [string]$Text)
    $h = New-AstraText -Text $Text.ToUpper() -Size 10 -Bold -Color '#6B7FA8'
    $h.Margin = New-AstraThickness 4 12 0 6
    [void]$Panel.Children.Add($h)
}

function Add-AstraPanelNote {
    param($Panel, [string]$Text, [string]$Color = '#8A8A93')
    $row = New-AstraRow
    $row.Child = New-AstraText -Text $Text -Color $Color -Wrap
    [void]$Panel.Children.Add($row)
}

function New-AstraDlButton {
    param([string]$Text, [string]$Style = 'Ghost', $Tag = $null, [scriptblock]$OnClick)
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $Script:Window.FindResource($Style)
    $b.Content = $Text
    $b.Padding = New-AstraThickness 14 7 14 7
    $b.Margin = New-AstraThickness 8 0 0 0
    $b.VerticalAlignment = 'Center'
    $b.Tag = $Tag
    $b.Add_Click($OnClick)
    return $b
}

# Botão de engrenagem (⚙) que abre um painel escuro de opções ao lado do card.
# $Items: cada item é @{ Text; Sub; Checkable; Checked; ToolTip; OnToggle (checkbox); OnClick (ação) }
function New-AstraGearButton {
    param([object[]]$Items, [string]$Title = 'Opções')
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $Script:Window.FindResource('Ghost')
    $tb = New-AstraText -Text ([string][char]0xE713) -Size 15 -Color '#D4D4D8'
    $tb.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $b.Content = $tb
    $b.Padding = New-AstraThickness 9 7 9 7
    $b.Margin = New-AstraThickness 8 0 0 0
    $b.VerticalAlignment = 'Center'
    $b.ToolTip = $Title

    $pop = New-Object System.Windows.Controls.Primitives.Popup
    $pop.PlacementTarget = $b
    $pop.Placement = 'Bottom'
    $pop.StaysOpen = $false
    $pop.AllowsTransparency = $true
    $pop.HorizontalOffset = -260
    $pop.VerticalOffset = 6

    $card = New-Object System.Windows.Controls.Border
    $card.Background = New-AstraBrush '#1C1C1F'
    $card.BorderBrush = New-AstraBrush '#333339'
    $card.BorderThickness = New-AstraThickness 1 1 1 1
    $card.CornerRadius = New-Object System.Windows.CornerRadius(12)
    $card.Padding = New-AstraThickness 16 14 16 14
    $card.MaxWidth = 300
    $sp = New-Object System.Windows.Controls.StackPanel
    [void]$sp.Children.Add((New-AstraText -Text $Title -Size 12 -Bold -Color '#8A8A93'))
    foreach ($it in $Items) {
        if ($it.Checkable) {
            $cb = New-Object System.Windows.Controls.CheckBox
            $cb.Content = [string]$it.Text
            $cb.Foreground = New-AstraBrush '#ECECEE'
            $cb.Margin = New-AstraThickness 0 12 0 0
            $cb.IsChecked = [bool]$it.Checked
            if ($it.ToolTip) { $cb.ToolTip = [string]$it.ToolTip }
            if ($it.OnToggle) { $cb.Add_Click($it.OnToggle) }
            [void]$sp.Children.Add($cb)
            if ($it.Sub) { $t = New-AstraText -Text ([string]$it.Sub) -Size 11 -Color '#8A8A93' -Wrap; $t.Margin = New-AstraThickness 24 3 0 0; [void]$sp.Children.Add($t) }
        } else {
            $ab = New-AstraDlButton ([string]$it.Text) 'Ghost' $null $it.OnClick
            $ab.Margin = New-AstraThickness 0 12 0 0
            $ab.HorizontalAlignment = 'Left'
            [void]$sp.Children.Add($ab)
            if ($it.Sub) { $t = New-AstraText -Text ([string]$it.Sub) -Size 11 -Color '#8A8A93' -Wrap; $t.Margin = New-AstraThickness 2 3 0 0; [void]$sp.Children.Add($t) }
        }
    }
    $card.Child = $sp
    $pop.Child = $card
    $b.Tag = $pop
    $b.Add_Click({ param($s, $e) $s.Tag.IsOpen = -not [bool]$s.Tag.IsOpen })
    return $b
}

function New-AstraDlRow {
    param($It)
    $row = New-AstraRow -Tone $(if ($It.Status -eq 'outdated') { 'improve' } else { 'normal' })
    $row.Padding = New-AstraThickness 16 10 16 10
    $g = New-AstraGrid @('1', 'auto')
    $mid = New-Object System.Windows.Controls.StackPanel
    $wl = New-Object System.Windows.Controls.WrapPanel
    $t1 = New-AstraText -Text $It.Name -Size 14 -Bold
    [void]$wl.Children.Add($t1)
    $badges = @()
    switch ($It.Status) {
        'installed' { $badges += , @('Instalado', '#4ADE80') }
        'outdated' { $badges += , @("Versão nova$(if ($It.Latest) { ": $($It.Latest)" })", '#FACC15') }
        default { if ($It.Method -ne 'link') { $badges += , @('Não instalado', '#A1A1AA') } }
    }
    if ($It.Rec -and $It.Status -eq 'missing') { $badges += , @('Recomendado', '#93C5FD') }
    if ($It.Method -eq 'amdchipset' -or ($It.Method -eq 'winget' -and $It.Url -and -not $Script:DlWinget)) { $badges += , @('Direto do fabricante · assinatura conferida', '#86EFAC', 'O Astra baixa do site oficial e só abre o instalador se a assinatura digital do fabricante for válida.') }
    elseif ($It.Method -eq 'winget') { $badges += , @('winget · SHA-256 conferido', '#86EFAC', 'O winget baixa do site oficial e confere o código SHA-256 do instalador com o publicado no catálogo da Microsoft antes de instalar.') }
    elseif ($It.Method -eq 'link') { $badges += , @('Site oficial', '#A1A1AA') }
    foreach ($bg in $badges) {
        $bd = New-AstraBadge -Text $bg[0] -Hex $bg[1]
        $bd.Margin = New-AstraThickness 8 1 0 0
        $bd.VerticalAlignment = 'Center'
        if ($bg.Count -gt 2) { $bd.ToolTip = $bg[2] }
        [void]$wl.Children.Add($bd)
    }
    [void]$mid.Children.Add($wl)
    if ($It.Desc) { [void]$mid.Children.Add((New-AstraText -Text $It.Desc -Size 12 -Color '#8A8A93' -Wrap)) }
    $sub2 = @()
    if ($It.Version) { $sub2 += "instalado: $($It.Version)" }
    if ($It.Winget) { $sub2 += $It.Winget }
    if ($sub2.Count) { $s2 = New-AstraText -Text ($sub2 -join '  ·  ') -Size 11 -Color '#55555C'; $s2.TextTrimming = 'CharacterEllipsis'; [void]$mid.Children.Add($s2) }
    [void]$g.Children.Add($mid)
    $right = New-Object System.Windows.Controls.StackPanel
    $right.Orientation = 'Horizontal'
    $right.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($right, 1)
    if ($It.Method -eq 'link') {
        [void]$right.Children.Add((New-AstraDlButton 'Abrir site oficial' 'Ghost' $It.Url { param($s, $e) Start-Process $s.Tag }))
    } else {
        if ($It.Open -and $It.Status -ne 'missing') { [void]$right.Children.Add((New-AstraDlButton 'Abrir' 'Ghost' $It.Open { param($s, $e) Open-AstraInstalledTool $s.Tag })) }
        $tg = New-AstraToggle
        $tg.Tag = $It.Key
        $tg.IsChecked = [bool]$Script:DlSel[$It.Key]
        $tg.Add_Click({ param($s, $e) $Script:DlSel[[string]$s.Tag] = [bool]$s.IsChecked; Update-AstraDlSelection })
        [void]$right.Children.Add($tg)
        $row.Cursor = [System.Windows.Input.Cursors]::Hand
        $row.Tag = $tg
        $row.Add_MouseLeftButtonUp({ param($s, $e) if ($e.OriginalSource -is [System.Windows.Controls.Button]) { return }; $s.Tag.IsChecked = -not [bool]$s.Tag.IsChecked; $Script:DlSel[[string]$s.Tag.Tag] = [bool]$s.Tag.IsChecked; Update-AstraDlSelection })
    }
    [void]$g.Children.Add($right)
    $row.Child = $g
    return $row
}

function Open-AstraInstalledTool {
    param([string]$Exe)
    foreach ($root in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, "$env:LOCALAPPDATA\Programs")) {
        if (-not $root -or -not (Test-Path -LiteralPath $root)) { continue }
        $f = Get-ChildItem -LiteralPath $root -Filter $Exe -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($f) { Start-Process -FilePath $f.FullName; return }
    }
    Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não encontrei o programa' -Text "Não achei $Exe nas pastas de programas. Procure no Menu Iniciar."
}

function Show-AstraDlList {
    $panel = $Script:UI['DlPanel']
    $panel.Children.Clear()
    if ($Script:DlLoading -and -not $Script:DlData) { Add-AstraPanelNote $panel 'Verificando o que já está instalado e se há versões novas (pode levar até 1 minuto)...'; Update-AstraDlSelection; return }
    if (-not $Script:DlData) { Add-AstraPanelNote $panel 'Clique em Verificar de novo.'; Update-AstraDlSelection; return }
    if ($Script:DlLoading) { Add-AstraPanelNote $panel 'Atualizando a lista...' }
    if (-not $Script:DlWinget) { Add-AstraPanelNote $panel 'O winget não está funcionando, então só os itens com download direto vão funcionar. Abra Programas e use Instalar winget para liberar todo o catálogo.' '#FACC15' }
    if ($Script:DlCat -eq 'Drivers') { Add-AstraDriverTools $panel }
    $q = $Script:UI['DlSearch'].Text.Trim().ToLowerInvariant()
    $items = @($Script:DlData | Where-Object {
            ($Script:DlCat -eq 'Todos' -or $_.Cat -eq $Script:DlCat) -and
            ($Script:DlStatus -eq 'all' -or $_.Status -eq $Script:DlStatus) -and
            (-not $q -or "$($_.Name) $($_.Group) $($_.Winget) $($_.Desc)".ToLowerInvariant().Contains($q))
        })
    $order = @{ Drivers = 0; Componentes = 1; Jogos = 2; Programas = 3; Ferramentas = 4 }
    $items = @($items | Sort-Object { $order[$_.Cat] }, { $_.Group }, { if ($_.Rec) { 0 } else { 1 } }, { $_.Name })
    if ($items.Count -eq 0) { Add-AstraPanelNote $panel $(if ($Script:DlCat -eq 'Drivers' -and $Script:DlStatus -eq 'all') { 'Nenhum driver com download direto para o seu hardware. Veja abaixo o estado dos drivers.' } else { 'Nada encontrado com esse filtro.' }) }
    $last = ''
    foreach ($it in $items) {
        $h = if ($Script:DlCat -eq 'Todos') { "$($it.Cat) · $($it.Group)" } else { $it.Group }
        if ($h -ne $last) { $last = $h; Add-AstraPanelHeader $panel $h }
        [void]$panel.Children.Add((New-AstraDlRow $it))
    }
    if ($Script:DlCat -eq 'Drivers') { Add-AstraDriverReport $panel }
    Update-AstraDlSelection
    Start-AstraStagger $panel -Max 10 -StepMs 25 -StartMs 0
}

function Update-AstraDlSelection {
    $sel = @($Script:DlSel.Keys | Where-Object { $Script:DlSel[$_] -and $Script:DlMap.ContainsKey($_) })
    $n = $sel.Count
    $Script:UI['DlSelCount'].Text = if ($n -eq 0) { 'Marque o que quer baixar' } elseif ($n -eq 1) { '1 selecionado' } else { "$n selecionados" }
    $Script:UI['BtnDlGo'].IsEnabled = $n -gt 0
}

function Invoke-AstraDlGo {
    $sel = @($Script:DlSel.Keys | Where-Object { $Script:DlSel[$_] -and $Script:DlMap.ContainsKey($_) })
    if ($sel.Count -eq 0) { return }
    foreach ($k in $sel) { [void](Add-AstraDownload -Item $Script:DlMap[$k]); $Script:DlSel[$k] = $false }
    Write-AstraLog "Downloads: $($sel.Count) item(ns) colocados na fila."
    Show-AstraDlList
    Update-AstraDlQueue -Force
}

# ---- Fila ----
function Format-AstraEta {
    param([int]$S)
    if ($S -lt 0) { return '' }
    if ($S -ge 3600) { return '{0}h{1:00}' -f [int][math]::Floor($S / 3600), [int][math]::Floor(($S % 3600) / 60) }
    return '{0}:{1:00}' -f [int][math]::Floor($S / 60), ($S % 60)
}

function New-AstraQueueRow {
    param($It)
    $row = New-Object System.Windows.Controls.Border
    $row.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $row.Background = New-AstraBrush '#17171A'
    $row.Padding = New-AstraThickness 14 9 14 9
    $row.Margin = New-AstraThickness 0 0 0 6
    $g = New-AstraGrid @('1', '280px', 'auto')
    $left = New-Object System.Windows.Controls.StackPanel
    $left.VerticalAlignment = 'Center'
    $name = New-AstraText -Text $It.Name -Size 13 -Bold
    $name.TextTrimming = 'CharacterEllipsis'
    $msg = New-AstraText -Text '' -Size 11 -Color '#8A8A93'
    $msg.TextTrimming = 'CharacterEllipsis'
    $sig = New-AstraText -Text '' -Size 11 -Color '#4ADE80'
    $sig.Visibility = 'Collapsed'
    [void]$left.Children.Add($name); [void]$left.Children.Add($msg); [void]$left.Children.Add($sig)
    [void]$g.Children.Add($left)
    $mid = New-Object System.Windows.Controls.StackPanel
    $mid.VerticalAlignment = 'Center'
    $mid.Margin = New-AstraThickness 14 0 14 0
    $bar = New-Object System.Windows.Controls.ProgressBar
    $bar.Style = $Script:Window.FindResource('Slim')
    $bar.Value = 0
    $info = New-AstraText -Text '' -Size 11 -Color '#71717A'
    $info.Margin = New-AstraThickness 0 4 0 0
    [void]$mid.Children.Add($bar); [void]$mid.Children.Add($info)
    [System.Windows.Controls.Grid]::SetColumn($mid, 1)
    [void]$g.Children.Add($mid)
    $btn = New-Object System.Windows.Controls.Button
    $btn.Style = $Script:Window.FindResource('Ghost')
    $btn.Content = 'Cancelar'
    $btn.Padding = New-AstraThickness 12 5 12 5
    $btn.VerticalAlignment = 'Center'
    $btn.Tag = $It
    $btn.Add_Click({ param($s, $e) $s.Tag.Cancel = $true; $s.IsEnabled = $false; $s.Content = 'Cancelando...'; $Script:Sync.DlRev++ })
    [System.Windows.Controls.Grid]::SetColumn($btn, 2)
    [void]$g.Children.Add($btn)
    $row.Child = $g
    Start-AstraFadeIn -El $row -Ms 260 -Dy 8
    return @{ Row = $row; Msg = $msg; Sig = $sig; Bar = $bar; Info = $info; Btn = $btn; Pulse = $false; Last = '' }
}

function Update-AstraDlQueue {
    param([switch]$Force)
    $items = $Script:Sync.DlItems
    if (-not $items) { return }
    $rev = $Script:Sync.DlRev
    if (-not $Force -and $rev -eq $Script:DlSeenRev) { return }
    $Script:DlSeenRev = $rev
    $card = $Script:UI['DlQueueCard']
    $panel = $Script:UI['DlQueuePanel']
    $list = @($items)
    $card.Visibility = if ($list.Count -gt 0) { 'Visible' } else { 'Collapsed' }
    $refreshList = $false
    foreach ($it in $list) {
        $qid = [string]$it.Qid
        if (-not $Script:DlRows.ContainsKey($qid)) { $Script:DlRows[$qid] = New-AstraQueueRow $it; [void]$panel.Children.Add($Script:DlRows[$qid].Row) }
        $r = $Script:DlRows[$qid]
        $st = [string]$it.State
        $r.Msg.Text = [string]$it.Msg
        if ($it.Sig) { $r.Sig.Text = [string][char]0xE73E + '  ' + [string]$it.Sig; $r.Sig.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets, Segoe UI'); $r.Sig.Visibility = 'Visible' }
        $pct = if ($it.Total -gt 0) { [math]::Min(100, 100 * [double]$it.Done / [double]$it.Total) } else { 0 }
        $pulse = $false
        switch ($st) {
            'fila' { $r.Bar.Value = 0; $r.Info.Text = 'Aguardando a vez...' }
            'baixando' {
                $r.Bar.Value = $pct
                $parts = @()
                if ($it.Total -gt 0) { $parts += "$(Format-AstraSize $it.Done) de $(Format-AstraSize $it.Total)" } elseif ($it.Done -gt 0) { $parts += (Format-AstraSize $it.Done) }
                if ($it.Speed -gt 0) { $parts += "$(Format-AstraSize $it.Speed)/s" }
                $eta = Format-AstraEta ([int]$it.Eta)
                if ($eta) { $parts += "faltam $eta" }
                $r.Info.Text = $(if ($parts.Count) { $parts -join '  ·  ' } else { 'Conectando...' })
                if ($it.Total -le 0) { $pulse = $true; $r.Bar.Value = 100 }
            }
            'verificando' { $r.Bar.Value = 100; $r.Info.Text = 'Conferindo a assinatura digital...'; $pulse = $true }
            'instalando' { $r.Bar.Value = 100; $r.Info.Text = 'Instalando...'; $pulse = $true }
            'ok' { $r.Bar.Value = 100; $r.Bar.Foreground = New-AstraBrush '#4ADE80'; $r.Info.Text = 'Concluído' }
            'erro' { $r.Bar.Value = 100; $r.Bar.Foreground = New-AstraBrush '#F87171'; $r.Info.Text = 'Falhou'; $r.Msg.Foreground = New-AstraBrush '#FCA5A5'; $r.Msg.TextWrapping = 'Wrap' }
            'cancelado' { $r.Bar.Value = 0; $r.Info.Text = 'Cancelado' }
        }
        if ($pulse -ne $r.Pulse) { Set-AstraPulse $r.Bar $pulse; $r.Pulse = $pulse }
        $canCancel = $st -in 'fila', 'baixando' -or ($st -eq 'instalando' -and $it.Method -eq 'winget' -and -not $it.Url)
        if ($st -in 'ok', 'erro', 'cancelado') {
            $r.Btn.Visibility = 'Collapsed'
            if ($r.Last -ne $st) {
                if ($st -eq 'ok' -and $Script:DlMap -and $Script:DlMap.ContainsKey($it.Key)) { $Script:DlMap[$it.Key].Status = 'installed'; if ($it.Latest) { $Script:DlMap[$it.Key].Version = $it.Latest }; $refreshList = $true }
                if ($st -eq 'ok' -and $Script:ProgData['update']) { $Script:ProgData['update'] = @($Script:ProgData['update'] | Where-Object { $_.Id -ne $it.Winget }) }
            }
        } else { $r.Btn.Visibility = if ($canCancel -or -not $it.Cancel) { 'Visible' } else { 'Collapsed' }; $r.Btn.IsEnabled = $canCancel -and -not $it.Cancel }
        $r.Last = $st
    }
    $act = @($list | Where-Object { $_.State -in 'baixando', 'verificando', 'instalando' }).Count
    $wait = @($list | Where-Object { $_.State -eq 'fila' }).Count
    $done = @($list | Where-Object { $_.State -eq 'ok' }).Count
    $Script:UI['DlQueueTitle'].Text = "Fila de downloads  ·  $act em andamento, $wait na fila, $done concluído(s)"
    if ($refreshList -and $Script:CurrentPage -eq 'Downloads') { Build-AstraDlFilters; Show-AstraDlList }
    Update-AstraNavBadges
}

function Clear-AstraDlDone {
    if (-not $Script:Sync.DlItems) { return }
    foreach ($it in @($Script:Sync.DlItems)) {
        if ($it.State -in 'ok', 'erro', 'cancelado') {
            $qid = [string]$it.Qid
            if ($Script:DlRows.ContainsKey($qid)) { [void]$Script:UI['DlQueuePanel'].Children.Remove($Script:DlRows[$qid].Row); $Script:DlRows.Remove($qid) }
            $Script:Sync.DlItems.Remove($it)
        }
    }
    Update-AstraDlQueue -Force
}

# ---- Drivers: backup, restauração e relatório ----
function Select-AstraFolder {
    param([string]$Description, [string]$Start = '')
    Add-Type -AssemblyName System.Windows.Forms
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    $d.Description = $Description
    $d.ShowNewFolderButton = $true
    if ($Start -and (Test-Path -LiteralPath $Start)) { $d.SelectedPath = $Start }
    if ($d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { return $d.SelectedPath }
    return $null
}

function Get-AstraAppFolder {
    if ($Script:AstraScriptPath) { return (Split-Path -Parent $Script:AstraScriptPath) }
    return [Environment]::GetFolderPath('Desktop')
}

$Script:JobDrvBackup = @'
param($Dest)
Backup-AstraDrivers -Dest $Dest
'@
$Script:JobDrvRestore = @'
param($Src)
Restore-AstraDrivers -Source $Src
'@

function Request-AstraDriverBackup {
    $root = Select-AstraFolder -Description 'Onde salvar o backup dos drivers? Prefira um pendrive ou outro disco (não o C:), para não perder ao formatar.' -Start (Get-AstraAppFolder)
    if (-not $root) { return }
    $dest = Join-Path $root ("Drivers-$env:COMPUTERNAME-" + (Get-Date -Format 'yyyyMMdd-HHmm'))
    if ($root -match '^C:' ) { Write-AstraLog 'Backup de drivers no C: some se você formatar. Copie a pasta para um pendrive depois.' 'AVISO' }
    Start-AstraJob -Code $Script:JobDrvBackup -Arguments @(, $dest) -OnComplete {
        param($r)
        if ($r) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Backup dos drivers pronto' -Text "$($r['Count']) driver(s) salvos ($(Format-AstraSize $r['Size'])) em $($r['Path']). Depois de formatar, use Restaurar backup e escolha essa pasta." }
        else { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não deu certo' -Text 'Veja o motivo em Atividade.' }
    }
}

function Request-AstraDriverRestore {
    $src = Select-AstraFolder -Description 'Escolha a pasta do backup de drivers (a que começa com Drivers-).' -Start (Get-AstraAppFolder)
    if (-not $src) { return }
    Start-AstraJob -Code $Script:JobDrvRestore -Arguments @(, $src) -OnComplete {
        param($r)
        if ($r) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Drivers restaurados' -Text "$($r['Count']) pacote(s) de driver processados. O Windows usa o mais adequado para cada peça. Reinicie o PC para terminar." }
        else { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não deu certo' -Text 'Veja o motivo em Atividade.' }
    }
}

function Add-AstraDriverTools {
    param($Panel)
    $row = New-AstraRow -Tone 'improve'
    $row.Padding = New-AstraThickness 18 14 18 14
    $g = New-AstraGrid @('1', 'auto')
    $tx = New-Object System.Windows.Controls.StackPanel
    $tx.VerticalAlignment = 'Center'
    [void]$tx.Children.Add((New-AstraText -Text 'Backup dos drivers' -Size 14 -Bold))
    [void]$tx.Children.Add((New-AstraText -Text 'Salva uma cópia de todos os drivers instalados. Depois de formatar, restaure tudo de uma vez, sem procurar driver por driver.' -Size 12 -Color '#9AA6C0' -Wrap))
    [void]$g.Children.Add($tx)
    $bs = New-Object System.Windows.Controls.StackPanel
    $bs.Orientation = 'Horizontal'
    $bs.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($bs, 1)
    [void]$bs.Children.Add((New-AstraDlButton 'Restaurar backup' 'Ghost' $null { Request-AstraDriverRestore }))
    [void]$bs.Children.Add((New-AstraDlButton 'Fazer backup' 'Primary' $null { Request-AstraDriverBackup }))
    [void]$bs.Children.Add((New-AstraDlButton 'Gerenciador de Dispositivos' 'Ghost' $null { Start-Process devmgmt.msc }))
    [void]$g.Children.Add($bs)
    $row.Child = $g
    [void]$Panel.Children.Add($row)
}

function Add-AstraDriverReport {
    param($Panel)
    $rep = @($Script:ProgData['drivers']) | Select-Object -First 1
    if ($null -eq $rep) {
        if (-not $Script:Job -and -not $Script:DrvLoading) {
            $Script:DrvLoading = $true
            Start-AstraJob -Code $Script:JobDrivers -OnComplete {
                param($r)
                $Script:DrvLoading = $false
                $Script:ProgData['drivers'] = if ($r) { @($r['Items']) } else { @() }
                if ($Script:CurrentPage -eq 'Downloads' -and $Script:DlCat -eq 'Drivers') { Show-AstraDlList }
            }
        }
        Add-AstraPanelHeader $Panel 'Estado dos drivers'
        Add-AstraPanelNote $Panel 'Lendo dispositivos e drivers...'
        return
    }
    if ($rep['WuOff']) { Add-AstraPanelNote $Panel 'O Windows Update está desligado, então o Windows não atualiza drivers sozinho. Você pode instalar só os drivers que quiser em Programas > Windows Update.' }
    if (@($rep['Problems']).Count -gt 0) {
        Add-AstraPanelHeader $Panel 'Dispositivos com problema'
        foreach ($d in $rep['Problems']) {
            $r = New-AstraRow -Tone 'problem'
            $r.Padding = New-AstraThickness 16 10 16 10
            $g = New-AstraGrid @('1', 'auto')
            $sp = New-Object System.Windows.Controls.StackPanel
            [void]$sp.Children.Add((New-AstraText -Text $d.Name -Size 14 -Bold))
            [void]$sp.Children.Add((New-AstraText -Text ('Problema: ' + $d.Why) -Size 12 -Color '#FACC15' -Wrap))
            [void]$g.Children.Add($sp)
            $b = New-AstraDlButton 'Procurar driver' 'Ghost' $d.Link { param($s, $e) Start-Process $s.Tag }
            [System.Windows.Controls.Grid]::SetColumn($b, 1)
            [void]$g.Children.Add($b)
            $r.Child = $g
            [void]$Panel.Children.Add($r)
        }
    }
    $last = ''
    foreach ($d in @($rep['Main'])) {
        if ($d.Class -ne $last) { $last = $d.Class; Add-AstraPanelHeader $Panel "Instalado agora · $($d.Class)" }
        $r = New-AstraRow
        $r.Padding = New-AstraThickness 16 9 16 9
        $sp = New-Object System.Windows.Controls.StackPanel
        [void]$sp.Children.Add((New-AstraText -Text $d.Name -Size 13 -Bold))
        [void]$sp.Children.Add((New-AstraText -Text "$($d.Provider)  ·  versão $($d.Version)$(if ($d.Date) { "  ·  $($d.Date)" })" -Size 11 -Color '#8A8A93'))
        if ($d.Kind -ne 'SYSTEM' -and $d.Age -gt 365) { [void]$sp.Children.Add((New-AstraText -Text "Driver com $([int]($d.Age / 30)) meses: vale procurar uma versão nova." -Size 11 -Color '#FACC15')) }
        $r.Child = $sp
        [void]$Panel.Children.Add($r)
    }
}

# ---------------- Kit pós-formatação ----------------
$Script:JobKitExport = @'
Get-AstraWingetExport
'@

function Request-AstraKitCreate {
    if ($Script:Job) { return }
    Start-AstraJob -Code $Script:JobKitExport -OnComplete {
        param($r)
        $apps = if ($r) { @($r['Items']) } else { @() }
        $items = @()
        $items += @{ Key = '__drivers'; Title = 'Incluir backup dos drivers'; Sub = 'Salva os drivers numa pasta ao lado do kit. Leva alguns minutos e ocupa algumas centenas de MB.'; Group = 'Drivers'; Checked = $true }
        foreach ($a in $apps) { $items += @{ Key = "app:$($a.Id)"; Title = $a.Name; Sub = $(if ($a.Name -ne $a.Id) { $a.Id } else { '' }); Group = 'Programas para reinstalar'; Checked = $true } }
        foreach ($t in @($Script:Tweaks)) {
            if ($Script:LastStatus -and $Script:LastStatus[$t.id]) { $items += @{ Key = "tw:$($t.id)"; Title = $t.name; Group = 'Otimizações ligadas agora'; Checked = ($t.category -ne 'Cuidado'); Danger = ($t.category -eq 'Cuidado') } }
        }
        Show-AstraPick -Title 'Criar kit pós-formatação' -Sub 'Escolha o que vai no kit. Depois de formatar, abra o Astra, clique em Usar kit e tudo é reinstalado e reaplicado de uma vez. Salve o kit num pendrive ou outro disco.' -Items $items -OkText 'Salvar kit' -OnOk {
            param($Sel)
            $dlg = New-Object Microsoft.Win32.SaveFileDialog
            $dlg.Filter = 'Kit do Astra (*.astrakit)|*.astrakit'
            $dlg.FileName = "kit-$env:COMPUTERNAME.astrakit"
            $dlg.InitialDirectory = Get-AstraAppFolder
            if (-not $dlg.ShowDialog()) { return }
            $file = $dlg.FileName
            $appIds = @($Sel | Where-Object { $_ -like 'app:*' } | ForEach-Object { $_.Substring(4) })
            $tw = @($Sel | Where-Object { $_ -like 'tw:*' } | ForEach-Object { $_.Substring(3) })
            $drv = ''
            if ($Sel -contains '__drivers') { $drv = ([IO.Path]::GetFileNameWithoutExtension($file) + '-drivers') }
            $kit = [ordered]@{ astraKit = 1; created = (Get-Date).ToString('yyyy-MM-dd HH:mm'); computer = $env:COMPUTERNAME; version = $AstraVersion; apps = $appIds; tweaks = $tw; drivers = $drv }
            ($kit | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath $file -Encoding UTF8
            Write-AstraLog "Kit salvo em $file ($($appIds.Count) programas, $($tw.Count) otimizações)." 'OK'
            if ($drv) {
                $Script:KitFile = $file
                Start-AstraJob -Code $Script:JobDrvBackup -Arguments @(, (Join-Path (Split-Path -Parent $file) $drv)) -OnComplete {
                    param($r)
                    Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Kit pronto' -Text "Kit salvo em $($Script:KitFile)$(if ($r) { ", com $($r['Count']) drivers na pasta ao lado" }). Copie o arquivo e a pasta juntos para um pendrive."
                }
            } else { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Kit pronto' -Text "Kit salvo em $file. Copie para um pendrive antes de formatar." }
        }
    }
}

function Request-AstraKitUse {
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Filter = 'Kit do Astra (*.astrakit)|*.astrakit'
    $dlg.InitialDirectory = Get-AstraAppFolder
    if (-not $dlg.ShowDialog()) { return }
    try { $kit = Get-Content -LiteralPath $dlg.FileName -Raw -Encoding UTF8 | ConvertFrom-Json } catch { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Arquivo inválido' -Text 'Esse arquivo não é um kit do Astra.'; return }
    if (-not $kit.astraKit) { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Arquivo inválido' -Text 'Esse arquivo não é um kit do Astra.'; return }
    $Script:KitDir = Split-Path -Parent $dlg.FileName
    $items = @()
    if ($kit.drivers) {
        $dp = Join-Path $Script:KitDir $kit.drivers
        $has = Test-Path -LiteralPath $dp
        $items += @{ Key = "drv:$dp"; Title = 'Restaurar drivers do backup'; Sub = $(if ($has) { $dp } else { "Pasta não encontrada: $dp" }); Group = 'Drivers'; Checked = $has }
    }
    $names = @{}
    foreach ($c in (Get-AstraWingetCatalog)) { $names[$c.Id] = $c.Name }
    foreach ($a in @($kit.apps)) { if ($a) { $items += @{ Key = "app:$a"; Title = $(if ($names.ContainsKey($a)) { $names[$a] } else { $a }); Sub = $a; Group = 'Programas (baixados pela fila)'; Checked = $true } } }
    $known = @{}
    foreach ($t in @($Script:Tweaks)) { $known[$t.id] = $t }
    foreach ($id in @($kit.tweaks)) { if ($known.ContainsKey($id)) { $t = $known[$id]; $items += @{ Key = "tw:$id"; Title = $t.name; Group = 'Otimizações'; Checked = ($t.category -ne 'Cuidado'); Danger = ($t.category -eq 'Cuidado') } } }
    Show-AstraPick -Title "Usar kit de $($kit.computer)" -Sub "Criado em $($kit.created). Os programas vão para a fila de downloads, os drivers são restaurados e as otimizações aplicadas (tudo pode ser desfeito em Desfazer mudanças)." -Items $items -OkText 'Começar' -OnOk {
        param($Sel)
        $apps = @($Sel | Where-Object { $_ -like 'app:*' } | ForEach-Object { $_.Substring(4) })
        foreach ($a in $apps) { [void](Add-AstraDownload -Item @{ Key = $a; Name = $(if ($Script:DlMap -and $Script:DlMap.ContainsKey($a)) { $Script:DlMap[$a].Name } else { $a }); Method = 'winget'; Winget = $a; Cat = 'Programas' }) }
        $Script:KitTweaks = @($Sel | Where-Object { $_ -like 'tw:*' } | ForEach-Object { $_.Substring(3) })
        $drv = @($Sel | Where-Object { $_ -like 'drv:*' } | ForEach-Object { $_.Substring(4) }) | Select-Object -First 1
        if ($apps.Count) { Show-AstraPage 'Downloads'; Update-AstraDlQueue -Force }
        $applyTweaks = {
            if (@($Script:KitTweaks).Count -gt 0) { Invoke-AstraDialogAction @{ Kind = 'apply'; Ids = $Script:KitTweaks; RestorePoint = $false } }
        }
        if ($drv) {
            $Script:KitApply = $applyTweaks
            Start-AstraJob -Code $Script:JobDrvRestore -Arguments @(, $drv) -OnComplete { param($r); if ($Script:KitApply) { & $Script:KitApply }; $Script:KitApply = $null }
        } else { & $applyTweaks }
    }
}

# ---------------- Windows Update (aba em Programas) ----------------
$Script:JobWuScan = @'
Get-AstraWuUpdates
'@
$Script:JobWuInstall = @'
param($Ids)
Install-AstraWuUpdates -Ids $Ids
'@

function Show-AstraWuList {
    param($Panel)
    $items = $Script:ProgData['wu']
    if ($null -eq $items) { Add-AstraProgNote 'Clique em Procurar atualizações do Windows. O Astra liga o serviço do Windows Update só durante a busca e a instalação, e depois desliga de novo se estava desligado. Nada é instalado sem você escolher.'; return }
    if (@($items).Count -eq 0) { Add-AstraProgNote 'Nenhuma atualização pendente. Seu Windows está em dia.'; return }
    $meta = @{
        seguranca = @('Segurança e cumulativas', 'Recomendado', '#4ADE80', $true)
        defender = @('Antivírus (definições do Defender)', 'Recomendado', '#4ADE80', $true)
        driver = @('Drivers', 'Confira antes', '#FACC15', $false)
        outro = @('Outras', 'Opcional', '#A1A1AA', $false)
        previa = @('Prévias (versões de teste)', 'Não recomendo', '#F87171', $false)
    }
    $last = ''
    foreach ($u in $items) {
        $m = $meta[$u.Kind]
        if ($u.Kind -ne $last) { $last = $u.Kind; Add-AstraProgHeader $m[0] }
        $sub = @()
        if ($u.Kb) { $sub += $u.Kb }
        if ($u.Size -gt 0) { $sub += (Format-AstraSize $u.Size) }
        if ($u.Severity) { $sub += "gravidade: $($u.Severity)" }
        $warn = if ($u.Kind -eq 'driver') { 'Drivers pelo Windows Update às vezes são mais antigos que os do fabricante (principalmente vídeo). Prefira a central de Downloads para a placa de vídeo.' } else { '' }
        [void]$Panel.Children.Add((New-AstraProgRow -Title $u.Title -Sub ($sub -join '  ·  ') -Key $u.Id -Checked ([bool]$m[3]) -Warn $warn -Badges @(, @($m[1], $m[2]))))
    }
}

# ---------------- Ferramentas novas ----------------
function New-AstraToolCard {
    param([string]$Title, [string]$Sub, [int]$Glyph, [object[]]$Buttons = @())
    $card = New-AstraRow
    $card.Padding = New-AstraThickness 18 16 18 16
    $card.Margin = New-AstraThickness 0 0 0 10
    $sp = New-Object System.Windows.Controls.StackPanel
    $g = New-AstraGrid @('auto', '1', 'auto')
    $icon = New-AstraIconTile -Glyph $Glyph -Color '#D4D4D8'
    $icon.VerticalAlignment = 'Center'
    [void]$g.Children.Add($icon)
    $mid = New-Object System.Windows.Controls.StackPanel
    $mid.Margin = New-AstraThickness 16 0 16 0
    $mid.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($mid, 1)
    [void]$mid.Children.Add((New-AstraText -Text $Title -Size 14 -Bold))
    $d = New-AstraText -Text $Sub -Size 12 -Color '#8A8A93' -Wrap
    $d.Margin = New-AstraThickness 0 3 0 0
    [void]$mid.Children.Add($d)
    [void]$g.Children.Add($mid)
    $bs = New-Object System.Windows.Controls.StackPanel
    $bs.Orientation = 'Horizontal'
    $bs.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($bs, 2)
    foreach ($b in $Buttons) { [void]$bs.Children.Add($b); $Script:ToolButtons += $b }
    [void]$g.Children.Add($bs)
    [void]$sp.Children.Add($g)
    $body = New-Object System.Windows.Controls.StackPanel
    $body.Margin = New-AstraThickness 58 0 0 0
    [void]$sp.Children.Add($body)
    $card.Child = $sp
    return @{ Card = $card; Body = $body; Buttons = $bs }
}

function New-AstraMiniRow {
    param([string]$Title, [string]$Sub = '', $Badges = @(), $Button = $null, [string]$Warn = '')
    $r = New-Object System.Windows.Controls.Border
    $r.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $r.Background = New-AstraBrush '#17171A'
    $r.Padding = New-AstraThickness 14 9 14 9
    $r.Margin = New-AstraThickness 0 8 0 0
    $g = New-AstraGrid @('1', 'auto')
    $sp = New-Object System.Windows.Controls.StackPanel
    $wl = New-Object System.Windows.Controls.WrapPanel
    [void]$wl.Children.Add((New-AstraText -Text $Title -Size 13 -Bold))
    foreach ($bg in $Badges) { $bd = New-AstraBadge -Text $bg[0] -Hex $bg[1]; $bd.Margin = New-AstraThickness 8 1 0 0; [void]$wl.Children.Add($bd) }
    [void]$sp.Children.Add($wl)
    if ($Sub) { [void]$sp.Children.Add((New-AstraText -Text $Sub -Size 11 -Color '#8A8A93' -Wrap)) }
    if ($Warn) { [void]$sp.Children.Add((New-AstraText -Text $Warn -Size 11 -Color '#FACC15' -Wrap)) }
    [void]$g.Children.Add($sp)
    if ($Button) { [System.Windows.Controls.Grid]::SetColumn($Button, 1); [void]$g.Children.Add($Button); $Script:ToolButtons += $Button }
    $r.Child = $g
    Start-AstraFadeIn -El $r -Ms 240 -Dy 6
    return $r
}

# ---- Saúde dos discos ----
$Script:JobDisk = @'
Get-AstraDiskHealth
'@
$Script:JobTrim = @'
Enable-AstraTrim
Get-AstraDiskHealth
'@

function Show-AstraDiskResult {
    param($R)
    $body = $Script:DiskCard.Body
    $body.Children.Clear()
    if (-not $R) { return }
    foreach ($d in @($R['Disks'])) {
        $lv = switch ($d.Level) { 'ok' { @('Saúde boa', '#4ADE80') } 'atencao' { @('Atenção', '#FACC15') } default { @('Problema', '#F87171') } }
        $badges = @(, $lv)
        if ($null -ne $d.Temp) { $badges += , @("$($d.Temp) °C", $(if ($d.Temp -ge 60) { '#FACC15' } else { '#A1A1AA' })) }
        if ($null -ne $d.Wear) { $badges += , @("Desgaste $($d.Wear)%", $(if ($d.Wear -ge 80) { '#FACC15' } else { '#A1A1AA' })) }
        if ($d.Hours) { $badges += , @("$('{0:N0}' -f $d.Hours) h ligado", '#A1A1AA') }
        $sub = "$($d.Media)  ·  $($d.SizeGb) GB  ·  $($d.Bus)$(if ($d.Drives) { "  ·  unidades $($d.Drives)" })"
        $warn = if (@($d.Issues).Count) { 'Atenção: ' + (@($d.Issues) -join '; ') + '. Faça backup dos seus arquivos importantes.' } else { '' }
        [void]$body.Children.Add((New-AstraMiniRow -Title $d.Name -Sub $sub -Badges $badges -Warn $warn))
    }
    $hasSsd = @($R['Disks'] | Where-Object { $_.Media -match 'SSD' }).Count -gt 0
    if ($hasSsd -and $R['Trim'] -eq $false) {
        $b = New-AstraDlButton 'Ativar TRIM' 'Primary' $null { Start-AstraJob -Code $Script:JobTrim -OnComplete { param($r) Show-AstraDiskResult $r } }
        [void]$body.Children.Add((New-AstraMiniRow -Title 'TRIM desligado' -Sub 'O TRIM mantém o SSD rápido com o tempo. O Windows deveria deixar ligado.' -Badges @(, @('Recomendado ligar', '#FACC15')) -Button $b))
    } elseif ($hasSsd -and $R['Trim']) {
        [void]$body.Children.Add((New-AstraMiniRow -Title 'TRIM ligado' -Sub 'O Windows avisa o SSD sobre espaço livre, o que mantém a velocidade.' -Badges @(, @('OK', '#4ADE80'))))
    }
    if (@($R['Disks']).Count -gt 0 -and @($R['Disks'] | Where-Object { $null -eq $_.Temp -and $null -eq $_.Wear }).Count -gt 0) {
        [void]$body.Children.Add((New-AstraText -Text 'Alguns discos não informam temperatura e desgaste ao Windows. Para o SMART completo, use o CrystalDiskInfo (em Baixar programas > Ferramentas).' -Size 11 -Color '#55555C' -Wrap))
    }
}

# ---- DNS ----
$Script:JobDnsTest = @'
Invoke-AstraDnsBenchmark
'@
$Script:JobDnsSet = @'
param($Servers)
Set-AstraDns -Servers $Servers
Invoke-AstraDnsBenchmark
'@
$Script:JobDnsRestore = @'
[void](Restore-AstraDns)
Invoke-AstraDnsBenchmark
'@

function Show-AstraDnsResult {
    param($R)
    $body = $Script:DnsCard.Body
    $body.Children.Clear()
    if (-not $R) { return }
    $items = @($R['Items'])
    $best = $items | Where-Object { $null -ne $_.Ms } | Select-Object -First 1
    $cur = $items | Where-Object { $_.Current } | Select-Object -First 1
    if ($best -and $cur -and $null -ne $cur.Ms -and -not $best.Current) {
        $gain = [int]$cur.Ms - [int]$best.Ms
        $txt = if ($gain -ge 5) { "O $($best.Name) respondeu $gain ms mais rápido que o seu DNS atual." } else { 'A diferença é pequena: trocar de DNS não muda quase nada aqui.' }
        [void]$body.Children.Add((New-AstraText -Text $txt -Size 12 -Color '#9AA6C0' -Wrap))
    }
    $rank = 0
    foreach ($it in $items) {
        $rank++
        $badges = @()
        if ($null -ne $it.Ms) { $badges += , @("$($it.Ms) ms", $(if ($rank -eq 1) { '#4ADE80' } else { '#A1A1AA' })) } else { $badges += , @('sem resposta', '#F87171') }
        if ($it.Current) { $badges += , @('em uso', '#93C5FD') }
        if ($rank -eq 1 -and $null -ne $it.Ms) { $badges += , @('mais rápido', '#4ADE80') }
        $b = $null
        if (-not $it.Current -and $it.Key -ne 'atual' -and $null -ne $it.Ms) {
            $b = New-AstraDlButton 'Usar este' $(if ($rank -eq 1) { 'Primary' } else { 'Ghost' }) $it {
                param($s, $e)
                $p = $s.Tag
                Show-AstraDialog -Title "Usar o DNS $($p.Name)?" -OkText 'Trocar' -Glyph 0xE774 -Text "O DNS da sua conexão passa a ser $($p.Servers -join ' e '). O DNS anterior fica salvo e você volta a ele com 1 clique aqui mesmo." -Action @{ Kind = 'dnsset'; Servers = $p.Servers }
            }
        }
        $sub = if ($it.Servers) { @($it.Servers) -join ', ' } else { '' }
        [void]$body.Children.Add((New-AstraMiniRow -Title $it.Name -Sub $sub -Badges $badges -Button $b))
    }
    Update-AstraDnsRestoreButton
}

function Update-AstraDnsRestoreButton {
    if ($Script:DnsRestoreBtn) { $Script:DnsRestoreBtn.Visibility = if (Test-Path -LiteralPath (Get-AstraDnsBackupPath)) { 'Visible' } else { 'Collapsed' } }
}

# ---- Duplicados ----
$Script:JobDup = @'
param($Root)
Find-AstraDuplicates -Root $Root
'@
$Script:JobDupRemove = @'
param($Paths)
Remove-AstraDuplicates -Paths $Paths
'@

function Request-AstraDuplicates {
    $root = Select-AstraFolder -Description 'Em qual pasta procurar arquivos duplicados? (ex.: Downloads, Documentos ou um disco inteiro)' -Start ([Environment]::GetFolderPath('UserProfile'))
    if (-not $root) { return }
    Start-AstraJob -Code $Script:JobDup -Arguments @(, $root) -OnComplete {
        param($r)
        if (-not $r -or @($r['Groups']).Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Nenhum duplicado' -Text "Não encontrei arquivos repetidos (de 1 MB ou mais) nessa pasta$(if ($r) { ". Arquivos verificados: $($r['Scanned'])" })."; return }
        $groups = @($r['Groups'] | Select-Object -First 200)
        $items = @()
        $Script:DupGroups = @{}
        $gi = 0
        foreach ($g in $groups) {
            $gi++
            $label = "Grupo $gi  ·  $(@($g.Files).Count) cópias de $(Format-AstraSize $g.Size)"
            $first = $true
            foreach ($f in @($g.Files)) {
                $Script:DupGroups[$f.Path] = $gi
                $items += @{ Key = $f.Path; Title = $f.Path; Sub = $(if ($first) { "Mais antigo ($($f.Date)): fica guardado" } else { "Cópia de $($f.Date): vai para a Lixeira" }); Group = $label; Checked = -not $first }
                $first = $false
            }
        }
        Show-AstraPick -Title "Duplicados: $(Format-AstraSize $r['Waste']) para liberar" -Sub 'Marcados vão para a Lixeira. Em cada grupo pelo menos 1 arquivo é sempre mantido, mesmo que você marque todos.' -Items $items -OkText 'Mandar para a Lixeira' -Danger -OnOk {
            param($Sel)
            # nunca apaga todas as cópias de um grupo
            $byGroup = @{}
            foreach ($p in $Script:DupGroups.Keys) { $g = $Script:DupGroups[$p]; if (-not $byGroup.ContainsKey($g)) { $byGroup[$g] = @() }; $byGroup[$g] += $p }
            $sel = @($Sel)
            foreach ($g in $byGroup.Keys) {
                $all = $byGroup[$g]
                if (@($all | Where-Object { $sel -contains $_ }).Count -eq $all.Count) { $sel = @($sel | Where-Object { $_ -ne $all[0] }) }
            }
            if ($sel.Count -eq 0) { return }
            Start-AstraJob -Code $Script:JobDupRemove -Arguments @(, [string[]]$sel) -OnComplete {
                param($x)
                if ($x) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Pronto' -Text "$($x['Ok']) arquivo(s) foram para a Lixeira ($(Format-AstraSize $x['Bytes'])). Esvazie a Lixeira para liberar o espaço de verdade." }
            }
        }
    }
}

# ---- Manutenção agendada ----
$Script:JobMaintSet = @'
param($Enabled, $Day, $Hour, $Path)
Set-AstraMaintSchedule -Enabled $Enabled -Day $Day -Hour $Hour -ScriptPath $Path
Get-AstraMaintConfig
'@

function Get-AstraDayNames { return [ordered]@{ Sunday = 'Dom'; Monday = 'Seg'; Tuesday = 'Ter'; Wednesday = 'Qua'; Thursday = 'Qui'; Friday = 'Sex'; Saturday = 'Sáb' } }

function Show-AstraMaint {
    $c = $Script:MaintCfg
    $body = $Script:MaintCard.Body
    $body.Children.Clear()
    $days = Get-AstraDayNames
    $full = @{ Sunday = 'domingo'; Monday = 'segunda'; Tuesday = 'terça'; Wednesday = 'quarta'; Thursday = 'quinta'; Friday = 'sexta'; Saturday = 'sábado' }
    $st = if ($c.Enabled) { "Ligada: toda $($full[[string]$c.Day]) às $($c.Hour)h." } else { 'Desligada.' }
    if ($c.LastRun) { $st += "  Última limpeza: $($c.LastRun), $(Format-AstraSize ([double]$c.LastFreed)) liberados." }
    $t = New-AstraText -Text $st -Size 12 -Color $(if ($c.Enabled) { '#4ADE80' } else { '#8A8A93' }) -Wrap
    $t.Margin = New-AstraThickness 0 10 0 6
    [void]$body.Children.Add($t)
    $wd = New-Object System.Windows.Controls.WrapPanel
    [void]$wd.Children.Add((New-AstraText -Text 'Dia ' -Size 12 -Color '#8A8A93'))
    foreach ($k in $days.Keys) {
        $b = New-Object System.Windows.Controls.Button
        $b.Style = $Script:Window.FindResource($(if ([string]$Script:MaintPick.Day -eq $k) { 'ChipOn' } else { 'Chip' }))
        $b.Content = $days[$k]; $b.Tag = $k; $b.Padding = New-AstraThickness 10 4 10 4; $b.Margin = New-AstraThickness 6 0 0 6
        $b.Add_Click({ param($s, $e) $Script:MaintPick.Day = [string]$s.Tag; Show-AstraMaint })
        [void]$wd.Children.Add($b)
    }
    [void]$body.Children.Add($wd)
    $wh = New-Object System.Windows.Controls.WrapPanel
    [void]$wh.Children.Add((New-AstraText -Text 'Hora' -Size 12 -Color '#8A8A93'))
    foreach ($h in 8, 10, 12, 14, 18, 20, 22) {
        $b = New-Object System.Windows.Controls.Button
        $b.Style = $Script:Window.FindResource($(if ([int]$Script:MaintPick.Hour -eq $h) { 'ChipOn' } else { 'Chip' }))
        $b.Content = "$($h)h"; $b.Tag = $h; $b.Padding = New-AstraThickness 10 4 10 4; $b.Margin = New-AstraThickness 6 0 0 6
        $b.Add_Click({ param($s, $e) $Script:MaintPick.Hour = [int]$s.Tag; Show-AstraMaint })
        [void]$wh.Children.Add($b)
    }
    [void]$body.Children.Add($wh)
    $names = @((Get-AstraCleanupTargets | Where-Object { @($c.Items) -contains $_.Id }) | ForEach-Object { $_.Name })
    $n = New-AstraText -Text ("O que é limpo: " + ($names -join ', ') + '. Roda escondido, sem abrir janela. O PC precisa estar ligado e com você conectado no horário (se estiver desligado, roda assim que ligar).') -Size 11 -Color '#55555C' -Wrap
    $n.Margin = New-AstraThickness 0 4 0 0
    [void]$body.Children.Add($n)
    $Script:MaintBtnOn.Content = if ($c.Enabled) { 'Salvar horário' } else { 'Ligar' }
    $Script:MaintBtnOff.Visibility = if ($c.Enabled) { 'Visible' } else { 'Collapsed' }
}

function Set-AstraMaint {
    param([bool]$On)
    Start-AstraJob -Code $Script:JobMaintSet -Arguments @($On, [string]$Script:MaintPick.Day, [int]$Script:MaintPick.Hour, [string]$Script:AstraScriptPath) -OnComplete {
        param($r)
        if ($r) { $Script:MaintCfg = $r; Show-AstraMaint }
    }
}

$Script:JobNetFix = @'
Repair-AstraInternet
'@

function Build-AstraToolsV10 {
    $panel = $Script:UI['ToolsPanel']
    $pos = 1
    # Reparo de internet com 1 clique
    $bNet = New-AstraDlButton 'Consertar agora' 'Primary' $null {
        Start-AstraJob -Code $Script:JobNetFix -OnComplete { param($r) Show-AstraDialog -Info -Glyph 0xE968 -OkText 'OK' -Title 'Reparo de internet' -Text $(if ($r) { [string]$r } else { 'Veja os detalhes em Atividade.' }) }
    }
    $net = New-AstraToolCard -Title 'Consertar a internet (1 clique)' -Sub 'Testa a conexão, limpa o DNS, remove proxy esquecido, renova o IP e reinicia a placa de rede. Testa de novo e diz se resolveu. Não precisa reiniciar o PC. A internet cai por alguns segundos.' -Glyph 0xE968 -Buttons @($bNet)
    $panel.Children.Insert($pos, $net.Card); $pos++
    # DNS
    $bDns = New-AstraDlButton 'Testar DNS' 'Primary' $null { Start-AstraJob -Code $Script:JobDnsTest -OnComplete { param($r) Show-AstraDnsResult $r } }
    $bDnsBack = New-AstraDlButton 'Voltar ao DNS anterior' 'Ghost' $null { Start-AstraJob -Code $Script:JobDnsRestore -OnComplete { param($r) Show-AstraDnsResult $r } }
    $Script:DnsRestoreBtn = $bDnsBack
    $Script:DnsCard = New-AstraToolCard -Title 'Teste de DNS' -Sub 'Mede Cloudflare, Google, Quad9, OpenDNS e AdGuard na sua internet e mostra qual responde mais rápido. Você escolhe se quer trocar, e pode voltar quando quiser.' -Glyph 0xE774 -Buttons @($bDnsBack, $bDns)
    $panel.Children.Insert($pos, $Script:DnsCard.Card); $pos++
    Update-AstraDnsRestoreButton
    # Saúde dos discos
    $bDisk = New-AstraDlButton 'Verificar discos' 'Primary' $null { Start-AstraJob -Code $Script:JobDisk -OnComplete { param($r) Show-AstraDiskResult $r } }
    $Script:DiskCard = New-AstraToolCard -Title 'Saúde dos discos' -Sub 'Estado do SSD/HD pelo SMART: saúde, temperatura, desgaste, horas ligado e erros de leitura. Também confere se o TRIM está ligado.' -Glyph 0xEDA2 -Buttons @($bDisk)
    $panel.Children.Insert($pos, $Script:DiskCard.Card); $pos++
    # Duplicados
    $bDup = New-AstraDlButton 'Escolher pasta' 'Primary' $null { Request-AstraDuplicates }
    $dup = New-AstraToolCard -Title 'Arquivos duplicados' -Sub 'Encontra arquivos com conteúdo idêntico (não só o mesmo nome) e manda as cópias para a Lixeira. Pastas do Windows e de programas são ignoradas.' -Glyph 0xE8C8 -Buttons @($bDup)
    $panel.Children.Insert($pos, $dup.Card); $pos++
    # Manutenção agendada
    $Script:MaintBtnOff = New-AstraDlButton 'Desligar' 'Ghost' $null { Set-AstraMaint $false }
    $Script:MaintBtnOn = New-AstraDlButton 'Ligar' 'Primary' $null { Set-AstraMaint $true }
    $Script:MaintCard = New-AstraToolCard -Title 'Manutenção agendada' -Sub 'Limpeza automática toda semana, no dia e horário que você escolher.' -Glyph 0xE823 -Buttons @($Script:MaintBtnOff, $Script:MaintBtnOn)
    $panel.Children.Insert($pos, $Script:MaintCard.Card); $pos++
    $Script:MaintCfg = Get-AstraMaintConfig
    $Script:MaintPick = @{ Day = [string]$Script:MaintCfg.Day; Hour = [int]$Script:MaintCfg.Hour }
    Show-AstraMaint
}

# ---------------- Inicialização das telas novas ----------------
function Initialize-AstraV10 {
    $Script:DlCat = 'Todos'
    $Script:DlStatus = 'all'
    $Script:DlSel = @{}
    $Script:DlMap = @{}
    $Script:DlData = $null
    $Script:DlRows = @{}
    $Script:DlSeenRev = -1
    $Script:DlLoading = $false
    $Script:DrvLoading = $false
    Build-AstraDlFilters
    Build-AstraToolsV10
    $Script:UI['NavDownloads'].Add_Checked({ Show-AstraPage 'Downloads' })
    $Script:UI['BtnDlGo'].Add_Click({ Invoke-AstraDlGo })
    $Script:UI['BtnDlRefresh'].Add_Click({ Start-AstraDlScan })
    $Script:UI['BtnDlClear'].Add_Click({ Clear-AstraDlDone })
    $Script:UI['BtnKitCreate'].Add_Click({ Request-AstraKitCreate })
    $Script:UI['BtnKitUse'].Add_Click({ Request-AstraKitUse })
    $Script:UI['BtnDlRec'].Add_Click({
        if (-not $Script:DlData) { return }
        foreach ($it in $Script:DlData) { if ($it.Rec -and $it.Status -ne 'installed' -and $it.Method -ne 'link') { $Script:DlSel[$it.Key] = $true } }
        Show-AstraDlList
    })
    $Script:UI['DlSearch'].Add_TextChanged({
        $Script:UI['DlSearchHint'].Visibility = if ($Script:UI['DlSearch'].Text) { 'Collapsed' } else { 'Visible' }
        Show-AstraDlList
    })
    Update-AstraDlSelection
}

function Invoke-AstraV10Tick {
    if ($Script:Sync.DlItems) { Update-AstraDlQueue }
    if ($Script:BadgeJob) { Receive-AstraBadgeScan }
}
