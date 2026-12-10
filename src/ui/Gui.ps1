# Astra Cleaner Optimizations - interface WPF
# O trabalho pesado roda em um runspace separado para a janela não travar.
# O log chega à interface por uma fila (ConcurrentQueue) lida por um DispatcherTimer.

# ---------------- Utilitários visuais ----------------
function New-AstraBrush {
    param([string]$Hex)
    return (New-Object System.Windows.Media.BrushConverter).ConvertFromString($Hex)
}

function New-AstraThickness {
    param([double]$L, [double]$T, [double]$R, [double]$B)
    return New-Object System.Windows.Thickness($L, $T, $R, $B)
}

function New-AstraText {
    param([string]$Text, [double]$Size = 13, [string]$Color = '#ECECEE', [switch]$Bold, [switch]$Wrap)
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $Text
    $t.FontSize = $Size
    $t.Foreground = New-AstraBrush $Color
    if ($Bold) { $t.FontWeight = [System.Windows.FontWeights]::SemiBold }
    if ($Wrap) { $t.TextWrapping = 'Wrap' }
    return $t
}

function New-AstraIconTile {
    param([int]$Glyph, [string]$Color, [double]$Size = 42)
    $b = New-Object System.Windows.Controls.Border
    $b.Width = $Size
    $b.Height = $Size
    $b.CornerRadius = New-Object System.Windows.CornerRadius(12)
    $b.Background = New-AstraBrush '#1C1C1F'
    $b.VerticalAlignment = 'Top'
    $t = New-AstraText -Text ([string][char]$Glyph) -Size 17 -Color $Color
    $t.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $t.HorizontalAlignment = 'Center'
    $t.VerticalAlignment = 'Center'
    $b.Child = $t
    return $b
}

function New-AstraBadge {
    param([string]$Text, [string]$Hex)
    $b = New-Object System.Windows.Controls.Border
    $b.CornerRadius = New-Object System.Windows.CornerRadius(6)
    $b.Padding = New-AstraThickness 8 2 8 3
    $b.Margin = New-AstraThickness 0 0 6 0
    $b.Background = New-AstraBrush '#1A1A1D'
    $b.Child = New-AstraText -Text $Text -Size 11 -Color $Hex
    return $b
}

function New-AstraCard {
    $c = New-Object System.Windows.Controls.Border
    $c.Background = New-AstraBrush '#131315'
    $c.BorderBrush = New-AstraBrush '#202023'
    $c.BorderThickness = New-AstraThickness 1 1 1 1
    $c.CornerRadius = New-Object System.Windows.CornerRadius(16)
    $c.Padding = New-AstraThickness 18 16 18 16
    $c.Margin = New-AstraThickness 0 0 12 12
    return $c
}

function Set-AstraCardSelected {
    param($Card, [bool]$Selected)
    if ($Selected) {
        $Card.BorderBrush = New-AstraBrush '#52525B'
        $Card.Background = New-AstraBrush '#19191C'
    } else {
        $Card.BorderBrush = New-AstraBrush '#202023'
        $Card.Background = New-AstraBrush '#131315'
    }
}

function New-AstraGrid {
    param([string[]]$Columns)
    $g = New-Object System.Windows.Controls.Grid
    foreach ($c in $Columns) {
        $cd = New-Object System.Windows.Controls.ColumnDefinition
        if ($c -eq 'auto') { $cd.Width = [System.Windows.GridLength]::Auto }
        elseif ($c -match '^(\d+)px$') { $cd.Width = New-Object System.Windows.GridLength([double]$Matches[1], [System.Windows.GridUnitType]::Pixel) }
        else { $cd.Width = New-Object System.Windows.GridLength([double]$c, [System.Windows.GridUnitType]::Star) }
        $g.ColumnDefinitions.Add($cd)
    }
    return $g
}

function Get-AstraCategoryMeta {
    param([string]$Category)
    switch ($Category) {
        'Desempenho'  { return @{ Color = '#A1A1AA'; Glyph = 0xE945 } }
        'Jogos'       { return @{ Color = '#A1A1AA'; Glyph = 0xE7FC } }
        'Sistema'     { return @{ Color = '#A1A1AA'; Glyph = 0xE770 } }
        'Privacidade' { return @{ Color = '#A1A1AA'; Glyph = 0xE72E } }
        'Interface'   { return @{ Color = '#A1A1AA'; Glyph = 0xE771 } }
        'Rede'        { return @{ Color = '#A1A1AA'; Glyph = 0xE701 } }
    }
    return @{ Color = '#A1A1AA'; Glyph = 0xE713 }
}

function Get-AstraLevelColor {
    param([string]$Kind, [string]$Level)
    return '#8A8A93'
}

# Desenha um arco de progresso (anel) dentro de um quadrado de $Size px
function Set-AstraArc {
    param($Path, [double]$Percent, [double]$Size, [double]$Stroke)
    $p = [math]::Max(0, [math]::Min(99.99, $Percent))
    if ($p -le 0) { $Path.Data = $null; return }
    $r = ($Size - $Stroke) / 2
    $c = $Size / 2
    $angle = 360 * $p / 100
    $rad = ($angle - 90) * [math]::PI / 180
    $ex = $c + $r * [math]::Cos($rad)
    $ey = $c + $r * [math]::Sin($rad)
    $large = if ($angle -gt 180) { 1 } else { 0 }
    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    $geo = [string]::Format($inv, 'M {0},{1} A {2},{2} 0 {3} 1 {4},{5}', $c, ($c - $r), $r, $large, $ex, $ey)
    $Path.Data = [System.Windows.Media.Geometry]::Parse($geo)
}

function Set-AstraSpark {
    param($Canvas, $Line, $Data)
    $w = $Canvas.ActualWidth
    $h = $Canvas.ActualHeight
    if ($w -le 0 -or $h -le 0) { return }
    $n = 40
    $step = $w / ($n - 1)
    $pts = New-Object System.Windows.Media.PointCollection
    $offset = $n - $Data.Count
    for ($i = 0; $i -lt $Data.Count; $i++) {
        $x = ($offset + $i) * $step
        $y = $h - 2 - ($Data[$i] / 100) * ($h - 4)
        $pts.Add((New-Object System.Windows.Point($x, $y)))
    }
    $Line.Points = $pts
}

# ---------------- Animações ----------------
function Get-AstraColor {
    param([string]$Hex)
    return [System.Windows.Media.ColorConverter]::ConvertFromString($Hex)
}

function New-AstraEase {
    param([string]$Kind = 'Cubic')
    $e = if ($Kind -eq 'Back') { New-Object System.Windows.Media.Animation.BackEase } else { New-Object System.Windows.Media.Animation.CubicEase }
    if ($Kind -eq 'Back') { $e.Amplitude = 0.35 }
    $e.EasingMode = 'EaseOut'
    return $e
}

# Faz o elemento surgir (opacidade + leve subida), com atraso opcional.
# Usa quadros-chave para o elemento ficar invisível durante o atraso e voltar ao normal no fim.
function Start-AstraFadeIn {
    param($El, [int]$DelayMs = 0, [int]$Ms = 280, [double]$Dy = 10, [double]$Dx = 0)
    if (-not $El) { return }
    $kt = { param($ms) [System.Windows.Media.Animation.KeyTime]::FromTimeSpan([TimeSpan]::FromMilliseconds($ms)) }
    $op = New-Object System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames
    [void]$op.KeyFrames.Add((New-Object System.Windows.Media.Animation.DiscreteDoubleKeyFrame(0, (& $kt 0))))
    if ($DelayMs -gt 0) { [void]$op.KeyFrames.Add((New-Object System.Windows.Media.Animation.DiscreteDoubleKeyFrame(0, (& $kt $DelayMs)))) }
    [void]$op.KeyFrames.Add((New-Object System.Windows.Media.Animation.EasingDoubleKeyFrame(1, (& $kt ($DelayMs + $Ms)), (New-AstraEase))))
    $op.FillBehavior = 'Stop'
    $El.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $op)
    if ($Dy -ne 0 -or $Dx -ne 0) {
        $tt = $El.RenderTransform
        if (-not ($tt -is [System.Windows.Media.TranslateTransform]) -or $tt.IsFrozen) {
            $tt = New-Object System.Windows.Media.TranslateTransform
            $El.RenderTransform = $tt
        }
        foreach ($pair in @(@([System.Windows.Media.TranslateTransform]::YProperty, $Dy), @([System.Windows.Media.TranslateTransform]::XProperty, $Dx))) {
            if ($pair[1] -eq 0) { continue }
            $mv = New-Object System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames
            [void]$mv.KeyFrames.Add((New-Object System.Windows.Media.Animation.DiscreteDoubleKeyFrame($pair[1], (& $kt 0))))
            if ($DelayMs -gt 0) { [void]$mv.KeyFrames.Add((New-Object System.Windows.Media.Animation.DiscreteDoubleKeyFrame($pair[1], (& $kt $DelayMs)))) }
            [void]$mv.KeyFrames.Add((New-Object System.Windows.Media.Animation.EasingDoubleKeyFrame(0, (& $kt ($DelayMs + $Ms + 80)), (New-AstraEase))))
            $mv.FillBehavior = 'Stop'
            $tt.BeginAnimation($pair[0], $mv)
        }
    }
}

# Entrada em cascata dos itens visíveis de uma lista
function Start-AstraStagger {
    param($Panel, [int]$Max = 14, [int]$StepMs = 32, [int]$StartMs = 60)
    if (-not $Panel) { return }
    $i = 0
    foreach ($c in $Panel.Children) {
        if ($c.Visibility -ne 'Visible') { continue }
        if ($i -ge $Max) { break }
        Start-AstraFadeIn -El $c -DelayMs ($StartMs + $i * $StepMs) -Ms 300 -Dy 12
        $i++
    }
}

# Barra de progresso que desliza até o novo valor
function Set-AstraBarValue {
    param($Bar, [double]$Value, [int]$Ms = 600)
    $a = New-Object System.Windows.Media.Animation.DoubleAnimation
    $a.To = [math]::Max(0, [math]::Min(100, $Value))
    $a.Duration = New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds($Ms))
    $a.EasingFunction = New-AstraEase
    $Bar.BeginAnimation([System.Windows.Controls.Primitives.RangeBase]::ValueProperty, $a)
}

# Contagem animada de um número (e do anel, se informado)
function Start-AstraCountUp {
    param($Text, [double]$To, $Arc = $null, [double]$Size = 0, [double]$Stroke = 0, [int]$Ms = 900, [double]$From = 0)
    if (-not $Script:CountUps) { $Script:CountUps = @{} }
    $key = [System.Runtime.CompilerServices.RuntimeHelpers]::GetHashCode($Text)
    $Script:CountUps[$key] = @{ Text = $Text; From = $From; To = $To; Arc = $Arc; Size = $Size; Stroke = $Stroke; Start = [DateTime]::UtcNow; Ms = $Ms }
    if (-not $Script:AnimTimer) {
        $Script:AnimTimer = New-Object System.Windows.Threading.DispatcherTimer
        $Script:AnimTimer.Interval = [TimeSpan]::FromMilliseconds(16)
        $Script:AnimTimer.Add_Tick({ Invoke-AstraAnimTick })
    }
    if (-not $Script:AnimTimer.IsEnabled) { $Script:AnimTimer.Start() }
}

function Invoke-AstraAnimTick {
    $now = [DateTime]::UtcNow
    foreach ($k in @($Script:CountUps.Keys)) {
        $c = $Script:CountUps[$k]
        $t = [math]::Min(1, ($now - $c.Start).TotalMilliseconds / $c.Ms)
        $e = 1 - [math]::Pow(1 - $t, 3)
        $v = $c.From + ($c.To - $c.From) * $e
        $c.Text.Text = [string][int][math]::Round($v)
        if ($c.Arc) { Set-AstraArc $c.Arc $v $c.Size $c.Stroke }
        if ($t -ge 1) { $Script:CountUps.Remove($k) }
    }
    if ($Script:CountUps.Count -eq 0) { $Script:AnimTimer.Stop() }
}

# Linhas: realce suave ao passar o mouse
function Add-AstraRowHover {
    param($Row, [string]$Base = '#131315', [string]$Hover = '#18181B')
    $Row.Background = New-Object System.Windows.Media.SolidColorBrush((Get-AstraColor $Base))
    $Row.Resources['AstraBase'] = $Base
    $Row.Resources['AstraHover'] = $Hover
    $Row.Add_MouseEnter({
        param($s, $e)
        $a = New-Object System.Windows.Media.Animation.ColorAnimation((Get-AstraColor $s.Resources['AstraHover']), (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(140))))
        $s.Background.BeginAnimation([System.Windows.Media.SolidColorBrush]::ColorProperty, $a)
    })
    $Row.Add_MouseLeave({
        param($s, $e)
        $a = New-Object System.Windows.Media.Animation.ColorAnimation((Get-AstraColor $s.Resources['AstraBase']), (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(260))))
        $s.Background.BeginAnimation([System.Windows.Media.SolidColorBrush]::ColorProperty, $a)
    })
}

# Pisca suave (usado no ponto de status enquanto há uma tarefa rodando)
function Set-AstraPulse {
    param($El, [bool]$On)
    if ($On) {
        $a = New-Object System.Windows.Media.Animation.DoubleAnimation(1, 0.25, (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(650))))
        $a.AutoReverse = $true
        $a.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
        $El.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $a)
    } else {
        $El.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $null)
    }
}

# ---------------- Navegação ----------------
function Show-AstraPage {
    param([string]$Page)
    $map = [ordered]@{
        Dashboard = @('PageDashboard', 'Início', 'Resumo do PC e por onde começar', '')
        Diag      = @('PageDiag', 'Verificar problemas', 'O que está errado ou atrasando, por ordem de importância', 'DiagPanel')
        Tweaks    = @('PageTweaks', 'Ajustes do Windows', 'Ligue o que quiser e clique em Aplicar. Tudo tem desfazer.', 'TweaksPanel')
        Clean     = @('PageClean', 'Limpar espaço', 'Apaga temporários e caches. Nada pessoal é tocado.', 'CleanGrid')
        Programs  = @('PagePrograms', 'Meus programas', 'Atualizar, instalar, desinstalar e tirar apps de fábrica', 'ProgPanel')
        Downloads = @('PageDownloads', 'Baixar programas', 'Direto da fonte oficial, com a assinatura conferida', 'DlPanel')
        Game      = @('PageGame', 'Jogos: FPS e lag', 'Mais FPS e menos lag. Comece pelo botão verde.', 'GamePanel')
        Monitor   = @('PageMonitor', 'O que está pesando', 'O que usa processador, memória e disco agora', 'ProcPanel')
        Startup   = @('PageStartup', 'Programas ao ligar', 'O que abre junto com o Windows. Menos = liga mais rápido.', 'StartupPanel')
        Tools     = @('PageTools', 'Ferramentas', 'Consertos de 1 clique e testes, por assunto', 'ToolsPanel')
        Fixs      = @('PageFixs', 'FIXS', 'Conserta jogos que não abrem. A começar pelo Minecraft Bedrock.', 'FixsPanel')
        Compat    = @('PageCompat', 'Compatibilidade', 'Anti-cheat, TPM, Secure Boot e Windows 11, item por item', 'CompatPanel')
        History   = @('PageHistory', 'Desfazer mudanças', 'Desfaça qualquer mudança e volte como era', 'HistoryPanel')
        Risk      = @('PageRisk', 'Avançado (cuidado)', 'Trocam segurança por desempenho. Leia os avisos.', 'RiskPanel')
    }
    $changed = $Script:CurrentPage -ne $Page
    $Script:CurrentPage = $Page
    foreach ($k in $map.Keys) {
        $Script:UI[$map[$k][0]].Visibility = if ($k -eq $Page) { 'Visible' } else { 'Collapsed' }
    }
    $Script:UI['PageTitle'].Text = $map[$Page][1]
    $Script:UI['PageSubtitle'].Text = $map[$Page][2]
    $nav = $Script:UI["Nav$Page"]
    if (-not $nav.IsChecked) { $nav.IsChecked = $true }
    if ($changed) {
        Start-AstraFadeIn -El $Script:UI['PageTitle'] -Ms 260 -Dy 0 -Dx -10
        Start-AstraFadeIn -El $Script:UI['PageSubtitle'] -DelayMs 50 -Ms 260 -Dy 0 -Dx -10
        $pg = $Script:UI[$map[$Page][0]]
        Start-AstraFadeIn -El $pg -Ms 240 -Dy 0
        if ($map[$Page][3]) { Start-AstraStagger $Script:UI[$map[$Page][3]] }
        elseif ($pg.Content -is [System.Windows.Controls.Panel]) { Start-AstraStagger $pg.Content -Max 8 -StepMs 45 }
    }
    if ($Page -eq 'Diag' -and -not $Script:DiagRan -and -not $Script:Job) { Start-AstraDiag }
    if ($Page -eq 'Startup' -and -not $Script:StartupLoaded -and -not $Script:Job) { Start-AstraStartupLoad }
    if ($Page -eq 'Programs' -and -not $Script:ProgInit) { $Script:ProgInit = $true; Set-AstraProgTab $Script:ProgTab }
    $Script:Sync.ProcOn = ($Page -eq 'Monitor')
    if ($Page -eq 'Monitor') { Start-AstraProcMonitor; $Script:ProcSeen = $null }
    if ($Page -eq 'Compat' -and -not $Script:CompatLoading -and -not $Script:Job) { Start-AstraCompatCheck }
    if ($Page -eq 'Fixs' -and -not $Script:FixsData -and -not $Script:FixsLoading -and -not $Script:Job) { Start-AstraBedrockCheck }
    if ($Page -eq 'Game' -and -not $Script:GameData -and -not $Script:GameLoading -and -not $Script:Job) { Start-AstraGameCheck }
    if ($Page -eq 'Downloads') {
        Build-AstraDlFilters
        if ($changed) { Show-AstraDlList }
        Update-AstraDlQueue -Force
        if (-not $Script:DlData -and $Script:BadgeJob) { $Script:DlLoading = $true; Show-AstraDlList }
        elseif (-not $Script:DlData -and -not $Script:DlLoading -and -not $Script:Job) { Start-AstraDlScan }
    }
}

# ---------------- Preferências ----------------
function Get-AstraUiSettings {
    $p = Join-Path (Get-AstraDataPath) 'settings.json'
    try { if (Test-Path -LiteralPath $p) { return (Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json) } } catch { }
    return $null
}

function Save-AstraUiSettings {
    $p = Join-Path (Get-AstraDataPath) 'settings.json'
    try { (@{ restorePoint = [bool]$Script:RestorePref } | ConvertTo-Json) | Set-Content -LiteralPath $p -Encoding UTF8 } catch { }
}

# ---------------- Diálogo ----------------
function Show-AstraDialog {
    param([string]$Title, [string]$Text, [string]$OkText = 'Confirmar', [int]$Glyph = 0xE945, $Action = $null, [switch]$Info)
    $Script:DialogAction = $Action
    $Script:UI['DialogTitle'].Text = $Title
    $Script:UI['DialogText'].Text = $Text
    $Script:UI['DialogIcon'].Text = [string][char]$Glyph
    $Script:UI['DialogOk'].Content = $OkText
    $Script:UI['DialogCancel'].Visibility = if ($Info) { 'Collapsed' } else { 'Visible' }
    $wantsRp = $Action -and ($Action -is [hashtable]) -and $Action.ContainsKey('RestorePoint') -and (@($Action.Ids) + @($Action.ApplyIds) | Where-Object { $_ }).Count -gt 0
    $Script:UI['DialogRestoreBox'].Visibility = if ($wantsRp) { 'Visible' } else { 'Collapsed' }
    if ($wantsRp) { $Script:UI['DialogRestore'].IsChecked = [bool]$Script:RestorePref }
    $Script:UI['DialogOverlay'].Visibility = 'Visible'
    Start-AstraFadeIn -El $Script:UI['DialogOverlay'] -Ms 180 -Dy 0
    $sc = $Script:UI['DialogCard'].RenderTransform
    $pop = New-Object System.Windows.Media.Animation.DoubleAnimation(0.92, 1, (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(300))))
    $pop.EasingFunction = New-AstraEase 'Back'
    $sc.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleXProperty, $pop)
    $sc.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleYProperty, $pop)
}

function Invoke-AstraDialogAction {
    param($Action)
    # Modo anti-cheat: não deixa aplicar o que pode bloquear Valorant/FACEIT
    if ($Action.Kind -in 'apply', 'changes' -and (Get-AstraAntiCheatMode)) {
        $bad = @($Script:AllTweaks | Where-Object { $_.anticheat } | ForEach-Object { $_.id })
        $key = if ($Action.Kind -eq 'apply') { 'Ids' } else { 'ApplyIds' }
        $blocked = @(@($Action[$key]) | Where-Object { $bad -contains $_ })
        if ($blocked.Count) {
            $Action[$key] = @(@($Action[$key]) | Where-Object { $bad -notcontains $_ })
            $names = (@($Script:AllTweaks | Where-Object { $blocked -contains $_.id } | ForEach-Object { $_.name }) -join ', ')
            Show-AstraDialog -Info -Glyph 0xE72E -OkText 'Entendi' -Title 'Bloqueado pela Compatibilidade' -Text "Não apliquei: $names. Isso pode impedir o Valorant, o LoL ou o FACEIT de abrir. Para aplicar mesmo assim, desligue a proteção na página Compatibilidade."
            if (@($Action[$key]).Count -eq 0 -and ($Action.Kind -eq 'apply' -or @($Action.UndoIds).Count -eq 0)) { Start-AstraStatusRefresh; return }
        }
    }
    switch ($Action.Kind) {
        'apply' {
            $Script:DiagStale = $true
            $Script:NeedsReboot = @($Script:AllTweaks | Where-Object { $Action.Ids -contains $_.id -and $_.reboot }).Count -gt 0
            Start-AstraJob -Code $Script:JobApply -Arguments @([string[]]$Action.Ids, [bool]$Action.RestorePoint) -OnComplete {
                Build-AstraHistory
                Start-AstraStatusRefresh
                if ($Script:NeedsReboot) {
                    Show-AstraDialog -Info -Glyph 0xE777 -OkText 'Entendi' -Title 'Reinicie quando puder' -Text 'Algumas otimizações só terão efeito completo depois de reiniciar o computador.'
                }
            }
        }
        'changes' {
            $Script:DiagStale = $true
            $Script:NeedsReboot = @($Script:AllTweaks | Where-Object { (@($Action.ApplyIds) + @($Action.UndoIds)) -contains $_.id -and $_.reboot }).Count -gt 0
            Start-AstraJob -Code $Script:JobChanges -Arguments @([string[]]$Action.ApplyIds, [string[]]$Action.UndoIds, [bool]$Action.RestorePoint) -OnComplete {
                Build-AstraHistory
                Start-AstraStatusRefresh
                if ($Script:NeedsReboot) {
                    Show-AstraDialog -Info -Glyph 0xE777 -OkText 'Entendi' -Title 'Reinicie quando puder' -Text 'Algumas alterações só terão efeito completo depois de reiniciar o computador.'
                }
            }
        }
        'tool' {
            Start-AstraJob -Code $Script:JobTool -Arguments @(, [string]$Action.Id) -OnComplete {
                param($r)
                $msg = if ($r) { [string]$r } else { 'Concluído. Veja os detalhes em Atividade.' }
                Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Ferramenta concluída' -Text $msg
            }
        }
        'winget' {
            $Script:WingetUpgrade = [bool]$Action.Upgrade
            Start-AstraJob -Code $Script:JobWingetRun -Arguments @([string[]]$Action.Ids, [bool]$Action.Upgrade) -OnComplete {
                param($r)
                $ok = if ($r) { $r['Ok'] } else { 0 }; $fail = if ($r) { $r['Fail'] } else { 0 }
                $msg = "$ok concluído(s)."
                if ($fail) { $msg += " $fail com problema: veja os detalhes em Atividade (às vezes o programa estava aberto ou pede instalação manual)." }
                Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title $(if ($Script:WingetUpgrade) { 'Atualização concluída' } else { 'Instalação concluída' }) -Text $msg
                if ($Script:WingetUpgrade) { $Script:ProgData['update'] = $null; Start-AstraProgScan 'update' }
                elseif ($Script:ProgTab -eq 'runtimes') { Start-AstraProgScan 'runtimes' }
                else { foreach ($t in $Script:ProgToggles) { $t.IsChecked = $false }; Update-AstraProgSelection }
            }
        }
        'bloat' {
            Start-AstraJob -Code $Script:JobBloatRemove -Arguments @(, [string[]]$Action.Pkgs) -OnComplete {
                param($r)
                if ($r) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Apps removidos' -Text "$($r['Ok']) app(s) removido(s)$(if ($r['Fail']) { ", $($r['Fail']) com problema (veja Atividade)" }). Se sentir falta de algum, reinstale pela Microsoft Store." }
                Start-AstraProgScan 'bloat'
            }
        }
        'uninstall' {
            $Script:UninstallProg = $Action.Program
            Start-AstraJob -Code $Script:JobUninstall -Arguments @(, $Action.Program) -OnComplete {
                param($r)
                if (-not $r -or -not $r['Ran']) { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não foi possível desinstalar' -Text 'O desinstalador não abriu. Veja os detalhes em Atividade.'; return }
                $left = @($r['Left'])
                if ($left.Count -gt 0) { Show-AstraLeftovers $Script:UninstallProg $left }
                else { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Nenhum resto encontrado' -Text "Não sobrou nada de $($Script:UninstallProg.Name) nas pastas e no registro."; Start-AstraProgScan 'installed' }
            }
        }
        'wingetinstall' {
            Start-AstraJob -Code $Script:JobWingetInstall -OnComplete {
                param($r)
                $Script:WingetState = Test-AstraWinget
                if ($Script:WingetState.State -eq 'ok') {
                    Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'winget pronto' -Text $(if ($r) { [string]$r } else { "winget $($Script:WingetState.Version) funcionando." })
                } else {
                    Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não deu certo' -Text 'Veja o motivo em Atividade. Se o pacote foi instalado, reinicie o PC e abra a aba Programas de novo.'
                }
                Set-AstraProgTab $Script:ProgTab
            }
        }
        'bench' {
            Start-AstraJob -Code $Script:JobBench -OnComplete {
                param($r)
                if ($r) { Update-AstraBenchTable @($r['History']) }
            }
        }
        'benchreset' { Clear-AstraBenchHistory; Update-AstraBenchTable @() }
        'custom' { & $Action.Run $Action }
        'queue' {
            $names = @{}
            foreach ($u in @($Script:ProgData['update']) + @($Script:ProgData['search']) + @(Get-AstraWingetCatalog)) { if ($u -and $u.Id) { $names[$u.Id] = $u.Name } }
            foreach ($id in @($Action.Ids)) { [void](Add-AstraDownload -Item @{ Key = $id; Name = $(if ($names.ContainsKey($id)) { $names[$id] } else { $id }); Method = 'winget'; Winget = $id; Cat = 'Programas' } -Upgrade:([bool]$Action.Upgrade)) }
            foreach ($t in $Script:ProgToggles) { $t.IsChecked = $false }
            Update-AstraProgSelection
            Show-AstraPage 'Downloads'
        }
        'wuinstall' {
            Start-AstraJob -Code $Script:JobWuInstall -Arguments @(, [string[]]$Action.Ids) -OnComplete {
                param($r)
                if ($r) {
                    $t = "$($r['Ok']) atualização(ões) instalada(s)$(if ($r['Fail']) { ", $($r['Fail']) com problema (veja Atividade)" })."
                    if ($r['Reboot']) { $t += ' Reinicie o PC para terminar.' }
                    Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Windows Update' -Text $t
                } else { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não deu certo' -Text 'Veja o motivo em Atividade.' }
                $Script:ProgData['wu'] = $null
                Start-AstraProgScan 'wu'
            }
        }
        'dnsset' {
            Start-AstraJob -Code $Script:JobDnsSet -Arguments @(, [string[]]$Action.Servers) -OnComplete { param($r) Show-AstraDnsResult $r }
        }
        'undo' {
            $Script:DiagStale = $true
            Start-AstraJob -Code $Script:JobUndo -Arguments @(, [string[]]$Action.Ids) -OnComplete {
                Build-AstraHistory
                Start-AstraStatusRefresh
            }
        }
        'clean' {
            Start-AstraJob -Code $Script:JobClean -Arguments @(, [string[]]$Action.Ids) -OnComplete {
                param($r)
                if ($r) {
                    $Script:UI['CleanTotal'].Text = "$(Format-AstraSize ([int64]$r['Freed'])) liberados"
                    $Script:UI['CleanSub'].Text = 'Limpeza concluída. Clique em Analisar para ver o que sobrou.'
                    Update-AstraStatsView $r['Stats']
                }
                foreach ($id in @($Script:CleanItems.Keys)) { $Script:CleanItems[$id].Size.Text = '—'; $Script:CleanItems[$id].Bytes = -1 }
            }
        }
    }
}

# ---------------- Otimizações ----------------
function Get-AstraTone {
    param([string]$Tone)
    switch ($Tone) {
        'problem' { return @{ Bg = '#0F1830'; Hover = '#13203F'; Border = '#1E3363' } }
        'improve' { return @{ Bg = '#111522'; Hover = '#161C2E'; Border = '#1C2438' } }
        'risk'    { return @{ Bg = '#141012'; Hover = '#1B1416'; Border = '#3A2A2C' } }
    }
    return @{ Bg = '#131315'; Hover = '#18181B'; Border = '#1C1C1F' }
}

function New-AstraRow {
    param([string]$Tone = 'normal')
    $c = Get-AstraTone $Tone
    $row = New-Object System.Windows.Controls.Border
    $row.BorderBrush = New-AstraBrush $c.Border
    $row.BorderThickness = New-AstraThickness 1 1 1 1
    $row.CornerRadius = New-Object System.Windows.CornerRadius(12)
    $row.Padding = New-AstraThickness 18 12 18 12
    $row.Margin = New-AstraThickness 0 0 0 6
    Add-AstraRowHover $row $c.Bg $c.Hover
    return $row
}

# Selo vermelho com "!" para destacar problemas e riscos
function New-AstraAlertBadge {
    param([double]$Size = 26)
    $b = New-Object System.Windows.Controls.Border
    $b.Width = $Size; $b.Height = $Size
    $b.CornerRadius = New-Object System.Windows.CornerRadius($Size / 2)
    $b.Background = New-AstraBrush '#DC2626'
    $b.VerticalAlignment = 'Top'
    $b.Margin = New-AstraThickness 0 1 14 0
    $t = New-AstraText -Text '!' -Size ($Size * 0.58) -Color '#FFFFFF' -Bold
    $t.FontWeight = [System.Windows.FontWeights]::Black
    $t.HorizontalAlignment = 'Center'
    $t.VerticalAlignment = 'Center'
    $b.Child = $t
    return $b
}

# Selo pequeno (pílula) para o card de otimização: fundo levemente tingido + texto colorido.
function New-AstraMetaPill {
    param([string]$Text, [string]$Fg, [string]$Bg = '#1A1A1D')
    $b = New-Object System.Windows.Controls.Border
    $b.CornerRadius = New-Object System.Windows.CornerRadius(6)
    $b.Padding = New-AstraThickness 8 2 8 3
    $b.Margin = New-AstraThickness 8 0 0 0
    $b.VerticalAlignment = 'Center'
    $b.Background = New-AstraBrush $Bg
    $t = New-AstraText -Text $Text -Size 11 -Bold -Color $Fg
    $b.Child = $t
    return @{ Border = $b; Text = $t }
}

# Ícone (Segoe MDL2) por categoria, para dar identidade visual a cada card.
function Get-AstraCategoryGlyph {
    param([string]$Cat)
    switch ($Cat) {
        'Desempenho' { return 0xE945 }
        'Jogos' { return 0xE7FC }
        'Sistema' { return 0xE770 }
        'Privacidade' { return 0xE72E }
        'Interface' { return 0xE790 }
        'Rede' { return 0xE774 }
        'Cuidado' { return 0xE7BA }
        default { return 0xE713 }
    }
}

function New-AstraTweakRow {
    param($T, [switch]$Risk)
    $tone = 'normal'
    $row = New-AstraRow -Tone $tone
    $row.Cursor = [System.Windows.Input.Cursors]::Hand
    $row.Padding = if ($Script:Density -eq 'compact') { New-AstraThickness 16 8 16 8 } else { New-AstraThickness 18 12 18 12 }

    # Barra de destaque à esquerda: verde = ativo, âmbar = vai mudar, invisível = normal.
    $outer = New-AstraGrid @('auto', '1')
    $accent = New-Object System.Windows.Controls.Border
    $accent.Width = 3
    $accent.CornerRadius = New-Object System.Windows.CornerRadius(2)
    $accent.Margin = New-AstraThickness 0 0 14 0
    $accent.VerticalAlignment = 'Stretch'
    $accent.Background = New-AstraBrush '#00000000'
    [System.Windows.Controls.Grid]::SetColumn($accent, 0)
    [void]$outer.Children.Add($accent)

    $g = New-AstraGrid @('auto', '1', 'auto')
    [System.Windows.Controls.Grid]::SetColumn($g, 1)
    $ic = New-AstraIconTile -Glyph (Get-AstraCategoryGlyph $T.category) -Color $(if ($Risk) { '#D1A0A0' } else { '#A1A1AA' }) -Size 34
    $ic.VerticalAlignment = 'Center'
    $ic.Margin = New-AstraThickness 0 0 14 0
    [System.Windows.Controls.Grid]::SetColumn($ic, 0)
    [void]$g.Children.Add($ic)
    $mid = New-Object System.Windows.Controls.StackPanel
    $mid.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($mid, 1)
    $line = New-Object System.Windows.Controls.WrapPanel
    $nm = New-AstraText -Text $T.name -Size 14 -Bold
    $nm.VerticalAlignment = 'Center'
    [void]$line.Children.Add($nm)
    if ($T.risk -ne 'Baixo') { [void]$line.Children.Add((New-AstraMetaPill -Text "Risco $($T.risk.ToLower())" -Fg '#FBBF24').Border) }
    if ($T.reboot) { [void]$line.Children.Add((New-AstraMetaPill -Text 'Requer reinício' -Fg '#93C5FD').Border) }
    # Pílula de estado (Ativo / Será ligada / Será desligada)
    $pill = New-AstraMetaPill -Text '' -Fg '#4ADE80' -Bg '#13251A'
    $pill.Border.Visibility = 'Collapsed'
    [void]$line.Children.Add($pill.Border)
    [void]$mid.Children.Add($line)
    $desc = New-AstraText -Text $T.description -Size 12 -Color '#8A8A93' -Wrap
    $desc.Margin = New-AstraThickness 0 4 0 0
    if (-not $Risk) {
        $desc.MaxHeight = 36
        $desc.TextTrimming = 'WordEllipsis'
        $desc.ToolTip = $T.description
    }
    [void]$mid.Children.Add($desc)
    $axis = New-AstraTweakAxisPanel $T.id
    [void]$mid.Children.Add($axis)
    if ($Risk -and $T.danger) {
        $dg = New-AstraText -Text ("Atenção: " + $T.danger) -Size 12 -Color '#A1A1AA' -Wrap
        $dg.Margin = New-AstraThickness 0 6 0 0
        [void]$mid.Children.Add($dg)
    }
    if ($Script:Density -eq 'compact') { $desc.Visibility = 'Collapsed'; $axis.Visibility = 'Collapsed' }
    [void]$g.Children.Add($mid)

    $tg = New-AstraToggle
    $tg.Tag = $T.id
    $tg.Add_Click({ param($s, $e) Set-AstraPendingFromToggle $s })
    [System.Windows.Controls.Grid]::SetColumn($tg, 2)
    [void]$g.Children.Add($tg)
    [void]$outer.Children.Add($g)
    $row.Child = $outer
    $row.Tag = $tg
    $row.Add_MouseLeftButtonUp({ param($s, $e) if (-not $s.Tag.IsEnabled) { return }; $s.Tag.IsChecked = -not [bool]$s.Tag.IsChecked; Set-AstraPendingFromToggle $s.Tag })
    $Script:TweakItems[$T.id] = @{ Row = $row; Toggle = $tg; State = @{ Pill = $pill.Border; Text = $pill.Text; Accent = $accent }; Desc = $desc; Axis = $axis; Tweak = $T; Risk = [bool]$Risk; Border = (Get-AstraTone $tone).Border; Search = ("$($T.name) $($T.description) $($T.category)").ToLowerInvariant() }
    return $row
}

# Alterna a densidade dos cards de otimização (normal x compacto).
function Set-AstraDensity {
    param([string]$Mode)
    $Script:Density = $Mode
    $compact = $Mode -eq 'compact'
    foreach ($it in $Script:TweakItems.Values) {
        $it.Row.Padding = if ($compact) { New-AstraThickness 16 8 16 8 } else { New-AstraThickness 18 12 18 12 }
        if ($it.Desc) { $it.Desc.Visibility = if ($compact) { 'Collapsed' } else { 'Visible' } }
        if ($it.Axis) { $it.Axis.Visibility = if ($compact) { 'Collapsed' } else { 'Visible' } }
    }
    if ($Script:UI['BtnDensity']) { $Script:UI['BtnDensity'].Style = $Script:Window.FindResource($(if ($compact) { 'ChipOn' } else { 'Chip' })) }
}

function Build-AstraTweakList {
    $Script:TweakItems = @{}
    $Script:Pending = @{}
    $Script:Sections = New-Object System.Collections.Generic.List[object]
    $panel = $Script:UI['TweaksPanel']
    $panel.Children.Clear()
    foreach ($cat in $Script:Categories) {
        $items = @($Script:Tweaks | Where-Object { $_.category -eq $cat })
        if ($items.Count -eq 0) { continue }
        $header = New-Object System.Windows.Controls.DockPanel
        $header.Margin = New-AstraThickness 4 14 4 8
        $hc = New-AstraText -Text '' -Size 12 -Color '#55555C'
        $hc.VerticalAlignment = 'Center'
        [System.Windows.Controls.DockPanel]::SetDock($hc, 'Right')
        [void]$header.Children.Add($hc)
        [void]$header.Children.Add((New-AstraText -Text $cat -Size 15 -Bold))
        $list = New-Object System.Windows.Controls.StackPanel
        [void]$panel.Children.Add($header)
        [void]$panel.Children.Add($list)
        $Script:Sections.Add(@{ Header = $header; List = $list; Count = $hc; Ids = @($items | ForEach-Object { $_.id }) })
        foreach ($t in $items) { [void]$list.Children.Add((New-AstraTweakRow $t)) }
    }
    # Lista plana (modo "Mais desempenho"): os cards ficam aqui, ordenados pelo ganho, com os títulos de categoria escondidos.
    $fh = New-Object System.Windows.Controls.DockPanel
    $fh.Margin = New-AstraThickness 4 4 4 8
    $fh.Visibility = 'Collapsed'
    $fc = New-AstraText -Text '' -Size 12 -Color '#55555C'
    $fc.VerticalAlignment = 'Center'
    [System.Windows.Controls.DockPanel]::SetDock($fc, 'Right')
    [void]$fh.Children.Add($fc)
    [void]$fh.Children.Add((New-AstraText -Text 'Do que mais acelera para o que menos acelera' -Size 15 -Bold))
    $fl = New-Object System.Windows.Controls.StackPanel
    $fl.Visibility = 'Collapsed'
    [void]$panel.Children.Add($fh)
    [void]$panel.Children.Add($fl)
    $Script:TweakFlatHeader = $fh; $Script:TweakFlatList = $fl; $Script:TweakFlatCount = $fc
    # Estado vazio (busca/filtro sem resultado)
    $empty = New-Object System.Windows.Controls.StackPanel
    $empty.HorizontalAlignment = 'Center'
    $empty.Margin = New-AstraThickness 0 48 0 0
    $empty.Visibility = 'Collapsed'
    $ei = New-AstraText -Text ([string][char]0xE721) -Size 30 -Color '#3A3A41'
    $ei.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $ei.HorizontalAlignment = 'Center'
    [void]$empty.Children.Add($ei)
    $et = New-AstraText -Text 'Nenhuma otimização encontrada' -Size 14 -Bold
    $et.HorizontalAlignment = 'Center'; $et.Margin = New-AstraThickness 0 10 0 0
    [void]$empty.Children.Add($et)
    $es = New-AstraText -Text 'Tente outra palavra na busca ou troque o filtro de categoria.' -Size 12 -Color '#8A8A93'
    $es.HorizontalAlignment = 'Center'; $es.Margin = New-AstraThickness 0 4 0 0
    [void]$empty.Children.Add($es)
    [void]$panel.Children.Add($empty)
    $Script:TweakEmpty = $empty
    $Script:TweakFlatIds = @($Script:Tweaks | Where-Object { $_.category -in $Script:Categories } | Sort-Object @{ Expression = { (Get-AstraTweakAxes $_.id).Perf }; Descending = $true }, @{ Expression = { $_.name } } | ForEach-Object { $_.id })
    $rp = $Script:UI['RiskPanel']
    $rp.Children.Clear()
    foreach ($t in @($Script:RiskTweaks)) { [void]$rp.Children.Add((New-AstraTweakRow $t -Risk)) }
    Update-AstraTweakLayout
    Update-AstraPendingSummary
}

# Alterna entre agrupar por categoria e ordenar pelo ganho de desempenho, movendo os cards de painel.
function Set-AstraTweakSort {
    param([string]$Mode)
    if ($Mode -eq $Script:TweakSort) { return }
    $Script:TweakSort = $Mode
    if ($Mode -eq 'perf') {
        foreach ($sec in $Script:Sections) { $sec.Header.Visibility = 'Collapsed'; $sec.List.Visibility = 'Collapsed' }
        $Script:TweakFlatList.Children.Clear()
        foreach ($id in $Script:TweakFlatIds) {
            $row = $Script:TweakItems[$id].Row
            if ($row.Parent -and $row.Parent.Children) { [void]$row.Parent.Children.Remove($row) }
            [void]$Script:TweakFlatList.Children.Add($row)
        }
        $Script:TweakFlatHeader.Visibility = 'Visible'; $Script:TweakFlatList.Visibility = 'Visible'
    } else {
        $Script:TweakFlatList.Children.Clear()
        foreach ($sec in $Script:Sections) {
            foreach ($id in $sec.Ids) {
                $row = $Script:TweakItems[$id].Row
                if ($row.Parent -and $row.Parent.Children) { [void]$row.Parent.Children.Remove($row) }
                [void]$sec.List.Children.Add($row)
            }
        }
        $Script:TweakFlatHeader.Visibility = 'Collapsed'; $Script:TweakFlatList.Visibility = 'Collapsed'
    }
    Update-AstraSortStyles
    Update-AstraTweakLayout
}

function Update-AstraSortStyles {
    if (-not $Script:UI['BtnSortDefault']) { return }
    $Script:UI['BtnSortDefault'].Style = $Script:Window.FindResource($(if ($Script:TweakSort -eq 'perf') { 'Chip' } else { 'ChipOn' }))
    $Script:UI['BtnSortPerf'].Style = $Script:Window.FindResource($(if ($Script:TweakSort -eq 'perf') { 'ChipOn' } else { 'Chip' }))
}

function Update-AstraRowVisual {
    param([string]$Id)
    $it = $Script:TweakItems[$Id]
    $st = $it.State
    if ($Script:Pending.ContainsKey($Id)) {
        $it.Row.BorderBrush = New-AstraBrush '#8A8A93'
        $st.Accent.Background = New-AstraBrush '#FBBF24'
        $st.Pill.Background = New-AstraBrush '#2A2411'
        $st.Pill.Visibility = 'Visible'
        $st.Text.Text = if ($Script:Pending[$Id]) { 'Será ligada' } else { 'Será desligada' }
        $st.Text.Foreground = New-AstraBrush '#FBBF24'
    } elseif ([bool]($Script:LastStatus -and $Script:LastStatus[$Id])) {
        $it.Row.BorderBrush = New-AstraBrush '#24352A'
        $st.Accent.Background = New-AstraBrush '#4ADE80'
        $st.Pill.Background = New-AstraBrush '#13251A'
        $st.Pill.Visibility = 'Visible'
        $st.Text.Text = 'Ativo'
        $st.Text.Foreground = New-AstraBrush '#4ADE80'
    } else {
        $it.Row.BorderBrush = New-AstraBrush $it.Border
        $st.Accent.Background = New-AstraBrush '#00000000'
        $st.Pill.Visibility = 'Collapsed'
    }
}

function Update-AstraPendingSummary {
    if (-not $Script:Pending) { $Script:Pending = @{} }
    $on = @($Script:Pending.Keys | Where-Object { $Script:Pending[$_] }).Count
    $off = $Script:Pending.Count - $on
    if ($Script:Pending.Count -eq 0) {
        $txt = 'Nenhuma alteração'
        $Script:UI['SelHint'].Text = 'Interruptor ligado = otimização ativa. Mude o que quiser e clique em Aplicar.'
    } else {
        $parts = @()
        if ($on) { $parts += "$on para ligar" }
        if ($off) { $parts += "$off para desligar" }
        $txt = ($parts -join ' e ')
        $Script:UI['SelHint'].Text = 'Desligar desfaz a otimização e volta ao estado anterior do seu PC.'
    }
    $Script:UI['SelCount'].Text = $txt
    $Script:UI['RiskSelCount'].Text = $txt
    $selBrush = New-AstraBrush $(if ($Script:Pending.Count -gt 0) { '#FBBF24' } else { '#F4F4F5' })
    $Script:UI['SelCount'].Foreground = $selBrush
    $Script:UI['RiskSelCount'].Foreground = $selBrush
    $vis = if ($Script:Pending.Count -gt 0) { 'Visible' } else { 'Collapsed' }
    $Script:UI['BtnDiscard'].Visibility = $vis
    $Script:UI['BtnRiskDiscard'].Visibility = $vis
    $en = ($Script:Pending.Count -gt 0) -and -not $Script:Job
    $Script:UI['BtnApply'].IsEnabled = $en
    $Script:UI['BtnRiskApply'].IsEnabled = $en
}

function Invoke-AstraApplyPending {
    $apply = @($Script:Pending.Keys | Where-Object { $Script:Pending[$_] })
    $undo = @($Script:Pending.Keys | Where-Object { -not $Script:Pending[$_] })
    if (($apply.Count + $undo.Count) -eq 0) { return }
    $rp = [bool]$Script:RestorePref
    $parts = @()
    if ($apply.Count) { $parts += "ligar $($apply.Count)" }
    if ($undo.Count) { $parts += "desligar $($undo.Count)" }
    $risky = @($apply | Where-Object { $Script:TweakItems[$_].Risk } | ForEach-Object { $Script:TweakItems[$_].Tweak.name })
    $txt = 'O estado atual de cada item é salvo antes, para você poder voltar depois.'
    if ($undo.Count) { $txt += ' Desligar restaura o valor que existia antes no seu PC.' }
    $glyph = 0xE945
    if ($risky.Count) {
        $txt = "Atenção: você vai ligar opções que reduzem a segurança do PC ($($risky -join '; ')). " + $txt
        $glyph = 0xE7BA
    }
    $title = ($parts -join ' e ')
    $title = $title.Substring(0, 1).ToUpper() + $title.Substring(1)
    Show-AstraDialog -Title "$title item(ns)?" -OkText 'Aplicar' -Glyph $glyph -Text $txt -Action @{ Kind = 'changes'; ApplyIds = $apply; UndoIds = $undo; RestorePoint = $rp }
}

function Clear-AstraPending {
    foreach ($id in @($Script:Pending.Keys)) {
        $Script:TweakItems[$id].Toggle.IsChecked = [bool]($Script:LastStatus -and $Script:LastStatus[$id])
    }
    $Script:Pending = @{}
    foreach ($id in $Script:TweakItems.Keys) { Update-AstraRowVisual $id }
    Update-AstraPendingSummary
}

function Show-AstraDiagResult {
    param($R)
    $Script:DiagRan = $true
    Update-AstraTweakStatus $R['Status']
    $findings = @($R['Findings'])
    $okList = @($R['Ok'])
    $Script:LastHealth = [int]$R['Score']
    Update-AstraScore

    $groups = @(
        @{ Label = 'Problemas encontrados'; Sub = 'Configurações que estão prejudicando o PC ou riscos importantes. Marque o que quiser corrigir.'; Items = @($findings | Where-Object { $_.Harmful -or $_.Severity -eq 'alta' }); Open = $true; Tone = 'problem'; Alert = $true }
        @{ Label = 'Melhorias recomendadas'; Sub = 'Ajustes que fazem diferença para este PC.'; Items = @($findings | Where-Object { -not $_.Harmful -and $_.Severity -eq 'media' }); Open = $true; Tone = 'improve'; Alert = $false }
        @{ Label = 'Opcionais'; Sub = 'Ganhos pequenos ou que dependem do seu uso.'; Items = @($findings | Where-Object { -not $_.Harmful -and $_.Severity -eq 'baixa' }); Open = $false; Tone = 'normal'; Alert = $false }
        @{ Label = 'Para saber'; Sub = 'Informações sobre o seu PC que não dependem do Astra.'; Items = @($findings | Where-Object { -not $_.Harmful -and $_.Severity -eq 'info' }); Open = $true; Tone = 'normal'; Alert = $false }
    )
    $prob = $groups[0].Items.Count
    $rec = $groups[1].Items.Count
    $Script:LastFindings = $findings
    if ($prob -gt 0) { Set-AstraNavBadge 'Diag' ([string]$prob) -Bg '#7F1D1D' -Fg '#FECACA' -Tip "$prob problema(s) e $rec melhoria(s)" }
    elseif ($rec -gt 0) { Set-AstraNavBadge 'Diag' ([string]$rec) -Tip "$rec melhoria(s) recomendada(s)" }
    else { Set-AstraNavBadge 'Diag' '' }
    if ($findings.Count -eq 0) {
        $Script:UI['DiagTitle'].Text = 'Tudo certo com o seu PC'
        $Script:UI['DiagSub'].Text = "Nada para corrigir. Análise feita às $($R['Time'])."
    } else {
        $p1 = if ($prob -eq 1) { '1 problema' } else { "$prob problemas" }
        $p2 = if ($rec -eq 1) { '1 melhoria' } else { "$rec melhorias" }
        $Script:UI['DiagTitle'].Text = "Encontramos $p1 e $p2"
        $Script:UI['DiagSub'].Text = 'Nada vem marcado: ligue o que você quer corrigir e clique em Corrigir selecionados. Tudo pode ser desfeito em Desfazer mudanças.'
    }

    $facts = $Script:UI['DiagFacts']
    $facts.Children.Clear()
    foreach ($k in $R['Facts'].Keys) {
        $b = New-Object System.Windows.Controls.Border
        $b.Background = New-AstraBrush '#111522'
        $b.BorderBrush = New-AstraBrush '#1C2438'
        $b.BorderThickness = New-AstraThickness 1 1 1 1
        $b.CornerRadius = New-Object System.Windows.CornerRadius(10)
        $b.Padding = New-AstraThickness 12 7 12 8
        $b.Margin = New-AstraThickness 0 0 8 8
        $sp = New-Object System.Windows.Controls.StackPanel
        [void]$sp.Children.Add((New-AstraText -Text ([string]$k).ToUpper() -Size 10 -Color '#6B7FA8' -Bold))
        [void]$sp.Children.Add((New-AstraText -Text ([string]$R['Facts'][$k]) -Size 12 -Color '#D4D4D8'))
        $b.Child = $sp
        [void]$facts.Children.Add($b)
    }

    $panel = $Script:UI['DiagPanel']
    $panel.Children.Clear()
    $Script:DiagChecks = @{}
    $Script:DiagButtons = @()
    foreach ($grp in $groups) {
        if ($grp.Items.Count -eq 0) { continue }
        $list = New-Object System.Windows.Controls.StackPanel
        $list.Visibility = if ($grp.Open) { 'Visible' } else { 'Collapsed' }
        $groupToggles = New-Object System.Collections.Generic.List[object]
        $hasT = @($grp.Items | Where-Object { $_.Action -eq 'tweak' }).Count -gt 0
        $hdr = if ($hasT) { New-AstraGroupHeader -Label $grp.Label -Sub $grp.Sub -Count $grp.Items.Count -Body $list -Open $grp.Open -Alert $grp.Alert -Toggles $groupToggles }
               else { New-AstraGroupHeader -Label $grp.Label -Sub $grp.Sub -Count $grp.Items.Count -Body $list -Open $grp.Open -Alert $grp.Alert }
        [void]$panel.Children.Add($hdr)
        foreach ($fd in $grp.Items) {
            $row = New-AstraRow -Tone $grp.Tone
            $g = New-AstraGrid @('auto', '1', 'auto')
            if ($grp.Alert) { [void]$g.Children.Add((New-AstraAlertBadge 24)) }
            $mid = New-Object System.Windows.Controls.StackPanel
            [System.Windows.Controls.Grid]::SetColumn($mid, 1)
            [void]$mid.Children.Add((New-AstraText -Text $fd.Title -Size 14 -Bold -Wrap))
            $rs = New-AstraText -Text $fd.Reason -Size 12 -Color $(if ($grp.Tone -eq 'normal') { '#8A8A93' } else { '#9AA6C0' }) -Wrap
            $rs.Margin = New-AstraThickness 0 3 0 0
            [void]$mid.Children.Add($rs)
            $detail = New-Object System.Windows.Controls.StackPanel
            $detail.Visibility = 'Collapsed'
            $detail.Margin = New-AstraThickness 0 10 0 0
            [void]$mid.Children.Add($detail)
            [void]$g.Children.Add($mid)
            if ($fd.Action -eq 'tweak') {
                $tg = New-AstraToggle
                $tg.IsChecked = $false
                $tg.Tag = $fd.Target
                $tg.Add_Click({ Update-AstraDiagSelection })
                [System.Windows.Controls.Grid]::SetColumn($tg, 2)
                [void]$g.Children.Add($tg)
                $Script:DiagChecks[$fd.Target] = $tg
                $groupToggles.Add($tg)
                $row.Cursor = [System.Windows.Input.Cursors]::Hand
                $row.Tag = $tg
                $row.Add_MouseLeftButtonUp({ param($s, $e) if (-not $s.Tag.IsEnabled) { return }; $s.Tag.IsChecked = -not [bool]$s.Tag.IsChecked; Update-AstraDiagSelection })
            } elseif ($fd.Action -ne 'none') {
                $btn = New-Object System.Windows.Controls.Button
                $btn.Style = $Script:Window.FindResource('Ghost')
                $btn.Content = $fd.ActionLabel
                $btn.Padding = New-AstraThickness 14 7 14 7
                $btn.Margin = New-AstraThickness 16 0 0 0
                $btn.VerticalAlignment = 'Center'
                $btn.Tag = @{ Finding = $fd; Detail = $detail }
                $btn.Add_Click({ param($s, $e) Invoke-AstraFindingAction $s.Tag.Finding $s.Tag.Detail $s })
                [System.Windows.Controls.Grid]::SetColumn($btn, 2)
                [void]$g.Children.Add($btn)
                $Script:DiagButtons += $btn
            }
            $row.Child = $g
            [void]$list.Children.Add($row)
        }
        [void]$panel.Children.Add($list)
    }

    if ($okList.Count -gt 0) {
        $list = New-Object System.Windows.Controls.StackPanel
        $list.Visibility = 'Collapsed'
        [void]$panel.Children.Add((New-AstraGroupHeader -Label 'Em ordem' -Sub 'O que o Astra verificou e já está certo.' -Count $okList.Count -Body $list -Open $false))
        $card = New-AstraRow
        $sp = New-Object System.Windows.Controls.StackPanel
        foreach ($o in $okList) {
            $line = New-Object System.Windows.Controls.DockPanel
            $line.Margin = New-AstraThickness 0 3 0 3
            $ic = New-AstraText -Text ([string][char]0xE73E) -Size 11 -Color '#4ADE80'
            $ic.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
            $ic.Width = 24
            $ic.VerticalAlignment = 'Top'
            $ic.Margin = New-AstraThickness 0 3 0 0
            [void]$line.Children.Add($ic)
            [void]$line.Children.Add((New-AstraText -Text $o -Size 13 -Color '#A1A1AA' -Wrap))
            [void]$sp.Children.Add($line)
        }
        $card.Child = $sp
        [void]$list.Children.Add($card)
        [void]$panel.Children.Add($list)
    }
    Update-AstraDiagSelection
    if ($Script:CurrentPage -eq 'Diag') { Start-AstraStagger $panel }
}

function New-AstraGroupHeader {
    param([string]$Label, [string]$Sub, [int]$Count, $Body, [bool]$Open, [bool]$Alert = $false, $Toggles = $null)
    $h = New-Object System.Windows.Controls.Border
    $h.Background = [System.Windows.Media.Brushes]::Transparent
    $h.Cursor = [System.Windows.Input.Cursors]::Hand
    $h.Padding = New-AstraThickness 4 14 4 8
    $dp = New-Object System.Windows.Controls.DockPanel
    $chev = New-AstraText -Text ([string][char]$(if ($Open) { 0xE70D } else { 0xE76C })) -Size 11 -Color '#8A8A93'
    $chev.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $chev.Width = 22
    $chev.VerticalAlignment = 'Center'
    [void]$dp.Children.Add($chev)
    if ($null -ne $Toggles) {
        $all = New-Object System.Windows.Controls.Button
        $all.Style = $Script:Window.FindResource('Chip')
        $all.Content = 'Marcar todos'
        $all.Margin = New-AstraThickness 0 0 0 0
        $all.VerticalAlignment = 'Center'
        $all.Tag = $Toggles
        $all.Add_Click({
            param($s, $e)
            $list = @($s.Tag)
            $turnOn = @($list | Where-Object { -not $_.IsChecked }).Count -gt 0
            foreach ($t in $list) { $t.IsChecked = $turnOn }
            $s.Content = if ($turnOn) { 'Desmarcar todos' } else { 'Marcar todos' }
            Update-AstraDiagSelection
            $e.Handled = $true
        })
        [System.Windows.Controls.DockPanel]::SetDock($all, 'Right')
        [void]$dp.Children.Add($all)
        $Script:DiagButtons += $all
    }
    $sp = New-Object System.Windows.Controls.StackPanel
    $l1 = New-Object System.Windows.Controls.StackPanel
    $l1.Orientation = 'Horizontal'
    if ($Alert) {
        $badge = New-AstraAlertBadge 20
        $badge.Margin = New-AstraThickness 0 0 8 0
        $badge.VerticalAlignment = 'Center'
        [void]$l1.Children.Add($badge)
    }
    [void]$l1.Children.Add((New-AstraText -Text $Label -Size 15 -Bold -Color $(if ($Alert) { '#F4F4F5' } else { '#ECECEE' })))
    $cb = New-Object System.Windows.Controls.Border
    $cb.CornerRadius = New-Object System.Windows.CornerRadius(8)
    $cb.Background = New-AstraBrush $(if ($Alert) { '#3B1215' } else { '#172033' })
    $cb.Padding = New-AstraThickness 7 1 7 2
    $cb.Margin = New-AstraThickness 8 0 0 0
    $cb.VerticalAlignment = 'Center'
    $cb.Child = New-AstraText -Text "$Count" -Size 11 -Bold -Color $(if ($Alert) { '#FCA5A5' } else { '#93A4C8' })
    [void]$l1.Children.Add($cb)
    [void]$sp.Children.Add($l1)
    [void]$sp.Children.Add((New-AstraText -Text $Sub -Size 12 -Color '#71717A'))
    [void]$dp.Children.Add($sp)
    $h.Child = $dp
    $h.Tag = @{ Body = $Body; Chevron = $chev }
    $h.Add_MouseLeftButtonUp({
        param($s, $e)
        $b = $s.Tag.Body
        $open = $b.Visibility -ne 'Visible'
        $b.Visibility = if ($open) { 'Visible' } else { 'Collapsed' }
        $s.Tag.Chevron.Text = [string][char]$(if ($open) { 0xE70D } else { 0xE76C })
        if ($open) { Start-AstraStagger $b -Max 10 -StepMs 28 -StartMs 0 }
    })
    return $h
}

function Update-AstraDiagSelection {
    if (-not $Script:DiagChecks) { $Script:DiagChecks = @{} }
    $n = @($Script:DiagChecks.Values | Where-Object { $_.IsChecked }).Count
    $total = $Script:DiagChecks.Count
    $Script:UI['BtnDiagApply'].Content = if ($n -gt 0) { "Corrigir selecionados ($n)" } else { 'Corrigir selecionados' }
    $Script:UI['BtnDiagApply'].IsEnabled = ($n -gt 0) -and -not $Script:Job
    $Script:UI['DiagSelCount'].Text = if ($total -gt 0) { "$n de $total marcados" } else { '' }
}

# ---------------- Análise de desligamentos ----------------
$Script:JobEvents = @'
Get-AstraShutdownAnalysis -Days 30
'@

function Start-AstraEventAnalysis {
    param($Detail, $Button)
    $Detail.Children.Clear()
    $Detail.Visibility = 'Visible'
    [void]$Detail.Children.Add((New-AstraText -Text 'Lendo os registros do Windows...' -Size 12 -Color '#93A4C8'))
    $Script:EventDetail = $Detail
    $Script:EventButton = $Button
    Start-AstraJob -Code $Script:JobEvents -OnComplete {
        param($r)
        if ($r) { Show-AstraEventAnalysis $Script:EventDetail $r }
        if ($Script:EventButton) { $Script:EventButton.Content = 'Analisar de novo' }
    }
}

function Show-AstraEventAnalysis {
    param($Detail, $R)
    $Detail.Children.Clear()
    $box = New-Object System.Windows.Controls.Border
    $box.Background = New-AstraBrush '#0B1222'
    $box.BorderBrush = New-AstraBrush '#1E3363'
    $box.BorderThickness = New-AstraThickness 1 1 1 1
    $box.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $box.Padding = New-AstraThickness 14 12 14 12
    $sp = New-Object System.Windows.Controls.StackPanel
    [void]$sp.Children.Add((New-AstraText -Text 'O QUE O ASTRA ENCONTROU' -Size 10 -Bold -Color '#6B7FA8'))
    $sum = New-AstraText -Text ([string]$R['Summary']) -Size 13 -Bold -Wrap
    $sum.Margin = New-AstraThickness 0 4 0 8
    [void]$sp.Children.Add($sum)
    # Agrupa quedas com a mesma causa: uma linha por causa, com as datas juntas
    $groups = [ordered]@{}
    foreach ($it in @($R['Items'])) {
        $k = "$($it['Cause'])|$($it['Detail'])"
        if (-not $groups.Contains($k)) { $groups[$k] = @{ Cause = [string]$it['Cause']; Detail = [string]$it['Detail']; Times = @(); Before = @() } }
        $groups[$k].Times += (([string]$it['Time']) -replace '\s*\(ao religar\)', '')
        if ($it['Before']) { $groups[$k].Before += [string]$it['Before'] }
    }
    foreach ($g in $groups.Values) {
        $card = New-Object System.Windows.Controls.Border
        $card.Background = New-AstraBrush '#0F1830'
        $card.CornerRadius = New-Object System.Windows.CornerRadius(8)
        $card.Padding = New-AstraThickness 12 10 12 10
        $card.Margin = New-AstraThickness 0 4 0 4
        $col = New-Object System.Windows.Controls.StackPanel
        $hd = New-Object System.Windows.Controls.WrapPanel
        [void]$hd.Children.Add((New-AstraText -Text $g.Cause -Size 13 -Bold -Color '#ECECEE'))
        $cnt = New-AstraBadge -Text $(if ($g.Times.Count -eq 1) { '1 vez' } else { "$($g.Times.Count) vezes" }) -Hex '#93A4C8'
        $cnt.Margin = New-AstraThickness 8 1 0 0
        [void]$hd.Children.Add($cnt)
        [void]$col.Children.Add($hd)
        $tm = New-AstraText -Text ($g.Times -join '   ·   ') -Size 11.5 -Color '#7D8BA8' -Wrap
        $tm.Margin = New-AstraThickness 0 3 0 4
        [void]$col.Children.Add($tm)
        [void]$col.Children.Add((New-AstraText -Text $g.Detail -Size 12 -Color '#AEB8CF' -Wrap))
        $bfx = @($g.Before | Select-Object -Unique)
        if ($bfx.Count) {
            $bf = New-AstraText -Text ("Erros do Windows logo antes: " + ($bfx -join ' / ')) -Size 11 -Color '#5F6E8E' -Wrap
            $bf.Margin = New-AstraThickness 0 4 0 0
            [void]$col.Children.Add($bf)
        }
        $card.Child = $col
        [void]$sp.Children.Add($card)
    }
    if (@($R['Advice']).Count -gt 0) {
        $h = New-AstraText -Text 'O QUE FAZER' -Size 10 -Bold -Color '#6B7FA8'
        $h.Margin = New-AstraThickness 0 10 0 4
        [void]$sp.Children.Add($h)
        foreach ($a in @($R['Advice'])) {
            $t = New-AstraText -Text ("•  " + $a) -Size 12 -Color '#D4D4D8' -Wrap
            $t.Margin = New-AstraThickness 0 2 0 2
            [void]$sp.Children.Add($t)
        }
    }
    $ackRow = New-Object System.Windows.Controls.DockPanel
    $ackRow.Margin = New-AstraThickness 0 12 0 0
    $ackB = New-Object System.Windows.Controls.Button
    $ackB.Style = $Script:Window.FindResource('Ghost')
    $ackB.Content = 'Já sei, parar de avisar'
    [System.Windows.Controls.DockPanel]::SetDock($ackB, 'Right')
    $ackB.Add_Click({
        Set-AstraShutdownAck
        Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Combinado' -Text 'O Astra não vai mais avisar sobre essas quedas. Se o PC desligar sozinho de novo a partir de agora, ele volta a avisar.'
        if (-not $Script:Job) { Start-AstraDiag }
    })
    [void]$ackRow.Children.Add($ackB)
    $ackT = New-AstraText -Text 'Se você sabe o motivo (ex.: desligou no botão ou na tomada), marque como visto. Só quedas novas voltam a aparecer.' -Size 11.5 -Color '#7D8BA8' -Wrap
    $ackT.VerticalAlignment = 'Center'
    $ackT.Margin = New-AstraThickness 0 0 12 0
    [void]$ackRow.Children.Add($ackT)
    [void]$sp.Children.Add($ackRow)
    $box.Child = $sp
    [void]$Detail.Children.Add($box)
    Start-AstraFadeIn -El $box -Ms 320 -Dy 8
}

function New-AstraToggle {
    $t = New-Object System.Windows.Controls.CheckBox
    $t.Style = $Script:Window.FindResource('Toggle')
    $t.VerticalAlignment = 'Center'
    $t.Margin = New-AstraThickness 16 0 0 0
    return $t
}


function Update-AstraTweakLayout {
    $q = ''
    if ($Script:UI['SearchBox'].Text) { $q = $Script:UI['SearchBox'].Text.Trim().ToLowerInvariant() }
    $cat = $Script:ActiveCategory
    if ($Script:TweakSort -eq 'perf') {
        $vis = 0
        foreach ($id in $Script:TweakFlatIds) {
            $it = $Script:TweakItems[$id]
            $show = ((-not $cat) -or $it.Tweak.category -eq $cat) -and ((-not $q) -or $it.Search.Contains($q))
            $it.Row.Visibility = if ($show) { 'Visible' } else { 'Collapsed' }
            if ($show) { $vis++ }
        }
        $Script:TweakFlatCount.Text = "$vis otimizaç$(if ($vis -eq 1) { 'ão' } else { 'ões' })"
        $v = if ($vis -gt 0) { 'Visible' } else { 'Collapsed' }
        $Script:TweakFlatHeader.Visibility = $v
        $Script:TweakFlatList.Visibility = $v
        foreach ($sec in $Script:Sections) { $sec.Header.Visibility = 'Collapsed'; $sec.List.Visibility = 'Collapsed' }
        if ($Script:TweakEmpty) { $Script:TweakEmpty.Visibility = if ($vis -gt 0) { 'Collapsed' } else { 'Visible' } }
        return
    }
    $totalVis = 0
    foreach ($sec in $Script:Sections) {
        $vis = 0
        foreach ($id in $sec.Ids) {
            $it = $Script:TweakItems[$id]
            $show = ((-not $cat) -or $it.Tweak.category -eq $cat) -and ((-not $q) -or $it.Search.Contains($q))
            $it.Row.Visibility = if ($show) { 'Visible' } else { 'Collapsed' }
            if ($show) { $vis++ }
        }
        $totalVis += $vis
        $v = if ($vis -gt 0) { 'Visible' } else { 'Collapsed' }
        $sec.Header.Visibility = $v
        $sec.List.Visibility = $v
    }
    if ($Script:TweakFlatHeader) { $Script:TweakFlatHeader.Visibility = 'Collapsed'; $Script:TweakFlatList.Visibility = 'Collapsed' }
    if ($Script:TweakEmpty) { $Script:TweakEmpty.Visibility = if ($totalVis -gt 0) { 'Collapsed' } else { 'Visible' } }
}

function Update-AstraSectionCounts {
    foreach ($sec in $Script:Sections) {
        $on = @($sec.Ids | Where-Object { $Script:LastStatus -and $Script:LastStatus[$_] }).Count
        $sec.Count.Text = "$on de $($sec.Ids.Count) ligadas"
    }
}

function Update-AstraTweakSummary {
    if (-not $Script:UI['TweakSummary']) { return }
    $main = @($Script:Tweaks | Where-Object { $_.category -in $Script:Categories })
    $total = $main.Count
    $on = @($main | Where-Object { $Script:LastStatus -and $Script:LastStatus[$_.id] }).Count
    $recMissing = @($main | Where-Object { (@($_.presets) -contains 'recomendado') -and -not ($Script:LastStatus -and $Script:LastStatus[$_.id]) }).Count
    $txt = "$on de $total otimizações ligadas"
    if ($recMissing -gt 0) { $txt += "  ·  $recMissing recomendada$(if ($recMissing -ne 1) { 's' }) ainda desligada$(if ($recMissing -ne 1) { 's' })" }
    $Script:UI['TweakSummary'].Text = $txt
}

function Set-AstraPendingFromToggle {
    param($Toggle)
    $id = [string]$Toggle.Tag
    $want = [bool]$Toggle.IsChecked
    $cur = [bool]($Script:LastStatus -and $Script:LastStatus[$id])
    if ($want -eq $cur) { [void]$Script:Pending.Remove($id) }
    elseif (-not $want -and (@($Script:AppliedIds) -notcontains $id)) {
        $Toggle.IsChecked = $true
        Show-AstraDialog -Info -Glyph 0xE946 -OkText 'Entendi' -Title 'Isso já estava assim no seu Windows' -Text 'Esta configuração já estava ativa antes de você usar o Astra, então não existe um estado anterior salvo para voltar.'
        return
    } else { $Script:Pending[$id] = $want }
    Update-AstraRowVisual $id
    Update-AstraPendingSummary
}



function Set-AstraPreset {
    param([string]$Preset)
    foreach ($it in $Script:TweakItems.Values) {
        if ((@($it.Tweak.presets) -contains $Preset) -and -not $it.Toggle.IsChecked) {
            $it.Toggle.IsChecked = $true
            Set-AstraPendingFromToggle $it.Toggle
        }
    }
}

function Update-AstraTweakStatus {
    param($StatusTable)
    $Script:LastStatus = $StatusTable
    $Script:AppliedIds = @((Get-AstraState).applied | ForEach-Object { $_.id })
    $Script:Pending = @{}
    foreach ($id in $Script:TweakItems.Keys) {
        $Script:TweakItems[$id].Toggle.IsChecked = [bool]($StatusTable.ContainsKey($id) -and $StatusTable[$id])
        Update-AstraRowVisual $id
    }
    Update-AstraPendingSummary
    Update-AstraSectionCounts
    Update-AstraTweakSummary
    Update-AstraScore
    Update-AstraExtremeCard
    if ($Script:CurrentPage -eq 'Game' -and $Script:GameData) { Show-AstraGameCheck $Script:GameData }
}


function Build-AstraCategoryChips {
    $wrap = $Script:UI['CategoryChips']
    $wrap.Children.Clear()
    $Script:ChipButtons = @()
    foreach ($c in @('') + @($Script:Categories)) {
        $b = New-Object System.Windows.Controls.Button
        $b.Content = if ($c) { $c } else { 'Todas' }
        $b.Tag = $c
        $b.Margin = New-AstraThickness 0 0 6 0
        $b.Add_Click({ param($s, $e) $Script:ActiveCategory = [string]$s.Tag; Update-AstraChipStyles; Update-AstraTweakLayout })
        [void]$wrap.Children.Add($b)
        $Script:ChipButtons += $b
    }
    Update-AstraChipStyles
}

function Update-AstraChipStyles {
    foreach ($b in $Script:ChipButtons) {
        $key = if ([string]$b.Tag -eq [string]$Script:ActiveCategory) { 'ChipOn' } else { 'Chip' }
        $b.Style = $Script:Window.FindResource($key)
        $b.Margin = New-AstraThickness 0 0 6 0
    }
}




function Get-AstraWeight {
    param([string]$Impact)
    switch ($Impact) { 'Alto' { return 3 } 'Médio' { return 2 } }
    return 1
}

function Update-AstraScore {
    $st = $Script:LastStatus
    if (-not $st) { return }
    $eligible = @($Script:Tweaks | Where-Object { @($_.presets).Count -gt 0 })
    $total = 0; $got = 0; $missing = 0
    foreach ($t in $eligible) {
        $w = Get-AstraWeight $t.impact
        $total += $w
        if ($st[$t.id]) { $got += $w } elseif (@($t.presets) -contains 'recomendado') { $missing++ }
    }
    $opt = if ($total -gt 0) { [int][math]::Round(100 * $got / $total) } else { 0 }
    $Script:LastOpt = $opt
    # Nota única do PC: metade otimizações aplicadas, metade problemas encontrados pela verificação
    $score = if ($null -ne $Script:LastHealth) { [int][math]::Round(($opt + [int]$Script:LastHealth) / 2) } else { $opt }
    $prev = if ($Script:LastScore -ne $null) { [double]$Script:LastScore } else { 0 }
    $Script:LastScore = $score
    Start-AstraCountUp -Text $Script:UI['ScoreText'] -From $prev -To $score -Arc $Script:UI['ScoreArc'] -Size 150 -Stroke 12 -Ms 1100
    Start-AstraCountUp -Text $Script:UI['MiniScore'] -From $prev -To $score -Arc $Script:UI['MiniArc'] -Size 44 -Stroke 5 -Ms 1100
    # Cor da nota por faixa: verde (bom), âmbar (médio), vermelho (atenção)
    $scoreHex = if ($score -ge 80) { '#4ADE80' } elseif ($score -ge 50) { '#FACC15' } else { '#F87171' }
    $scoreBrush = New-AstraBrush $scoreHex
    foreach ($n in 'ScoreArc', 'MiniArc', 'DiagArc') { if ($Script:UI[$n]) { $Script:UI[$n].Stroke = $scoreBrush } }
    foreach ($n in 'ScoreText', 'MiniScore', 'DiagScore') { if ($Script:UI[$n]) { $Script:UI[$n].Foreground = $scoreBrush } }

    if ($score -ge 80) {
        $title = 'Seu PC está excelente'; $label = 'excelente'
        $sub = 'As principais otimizações já estão ativas. Use a Limpeza de vez em quando para manter espaço livre.'
    } elseif ($score -ge 50) {
        $title = 'Bom, mas dá para melhorar'; $label = 'bom'
        $sub = if ($missing -gt 0) { "Ainda faltam $missing otimizações recomendadas. Clique em Otimizar agora para aplicá-las com segurança." } else { 'As otimizações recomendadas já estão ativas. O que falta está em Verificar problemas e em Jogos: FPS e lag.' }
    } else {
        $title = 'Seu PC precisa de atenção'; $label = 'precisa de atenção'
        $sub = "Há $missing otimizações recomendadas desligadas. Otimizar agora aplica todas e salva o estado atual para você poder desfazer."
    }
    $Script:UI['ScoreTitle'].Text = $title
    if ($null -ne $Script:LastHealth) {
        $sub = "Nota $score = otimizações $opt/100 e problemas $([int]$Script:LastHealth)/100. " + $sub
        if ([int]$Script:LastHealth -lt 80) { $sub += ' Veja os problemas em Verificar problemas.' }
    }
    $Script:UI['ScoreSub'].Text = $sub
    $tip = if ($null -ne $Script:LastHealth) { "Otimizações aplicadas: $opt/100`nProblemas encontrados: $([int]$Script:LastHealth)/100 (cada problema tira pontos)`nNota do PC: média das duas" } else { "Otimizações aplicadas: $opt/100`nRode Verificar problemas para a nota completa." }
    foreach ($n in 'ScoreText', 'MiniScore', 'DiagScore') { if ($Script:UI[$n]) { $Script:UI[$n].ToolTip = $tip } }
    if ($Script:UI['DiagScore'] -and $Script:DiagRan) { Start-AstraCountUp -Text $Script:UI['DiagScore'] -To $score -Arc $Script:UI['DiagArc'] -Size 96 -Stroke 8 -Ms 800 }
    $Script:UI['MiniScoreLabel'].Text = $label

    $normal = @($Script:Tweaks | Where-Object { $_.category -ne 'Cuidado' })
    $active = @($normal | Where-Object { $st[$_.id] }).Count
    $Script:UI['AppliedText'].Text = "$active de $($normal.Count)"
    Set-AstraBarValue $Script:UI['AppliedBar'] (100 * $active / [math]::Max(1, $normal.Count))

    $Script:SuppressToggle = $true
    $Script:UI['TogglePower'].IsChecked = [bool]$st['power-ultimate']
    $Script:SuppressToggle = $false
}

function Update-AstraStatsView {
    param($Stats)
    if (-not $Stats) { return }
    $Script:UI['FreedText'].Text = Format-AstraSize ([double]$Stats['TotalFreed'])
    if ($Stats['LastClean']) {
        $Script:UI['FreedSub'].Text = 'Última limpeza: ' + ([datetime]$Stats['LastClean']).ToString('dd/MM/yyyy HH:mm')
    }
}

# ---------------- Limpeza ----------------
function Get-AstraCleanGlyph {
    param([string]$Id)
    switch ($Id) {
        'wu-cache' { return 0xE895 } 'do-cache' { return 0xE896 } 'thumbs' { return 0xE91B }
        'crash' { return 0xE7BA } 'browsers' { return 0xE774 } 'recycle' { return 0xE74D } 'winsxs' { return 0xE713 }
    }
    return 0xE8B7
}

function Build-AstraCleanList {
    $Script:CleanItems = [ordered]@{}
    $grid = $Script:UI['CleanGrid']
    $grid.Children.Clear()
    $grid.ColumnDefinitions.Clear()
    $grid.RowDefinitions.Clear()
    foreach ($w in 1, 1) {
        $cd = New-Object System.Windows.Controls.ColumnDefinition
        $cd.Width = New-Object System.Windows.GridLength(1, [System.Windows.GridUnitType]::Star)
        $grid.ColumnDefinitions.Add($cd)
    }
    $i = 0
    foreach ($c in (Get-AstraCleanupTargets)) {
        if ($i % 2 -eq 0) {
            $rd = New-Object System.Windows.Controls.RowDefinition
            $rd.Height = [System.Windows.GridLength]::Auto
            $grid.RowDefinitions.Add($rd)
        }
        $card = New-AstraCard
        $card.Cursor = [System.Windows.Input.Cursors]::Hand
        $g = New-AstraGrid @('auto', '1', 'auto', 'auto')
        [void]$g.Children.Add((New-AstraIconTile -Glyph (Get-AstraCleanGlyph $c.Id) -Color '#A1A1AA'))

        $mid = New-Object System.Windows.Controls.StackPanel
        $mid.Margin = New-AstraThickness 14 0 12 0
        [System.Windows.Controls.Grid]::SetColumn($mid, 1)
        [void]$mid.Children.Add((New-AstraText -Text $c.Name -Size 14 -Bold -Wrap))
        $d = New-AstraText -Text $c.Desc -Size 12 -Color '#8A8A93' -Wrap
        $d.Margin = New-AstraThickness 0 4 0 0
        [void]$mid.Children.Add($d)
        [void]$g.Children.Add($mid)

        $size = New-AstraText -Text '—' -Size 16 -Bold
        $size.VerticalAlignment = 'Center'
        $size.Margin = New-AstraThickness 0 0 14 0
        [System.Windows.Controls.Grid]::SetColumn($size, 2)
        [void]$g.Children.Add($size)

        $cb = New-Object System.Windows.Controls.CheckBox
        $cb.Style = $Script:Window.FindResource('CardCheck')
        $cb.VerticalAlignment = 'Center'
        $cb.IsChecked = [bool]$c.Default
        $cb.Add_Checked({ Update-AstraCleanSelection })
        $cb.Add_Unchecked({ Update-AstraCleanSelection })
        [System.Windows.Controls.Grid]::SetColumn($cb, 3)
        [void]$g.Children.Add($cb)

        $card.Child = $g
        $card.Tag = $cb
        $card.Add_MouseLeftButtonUp({ param($s, $e) if (-not $s.Tag.IsEnabled) { return }; $s.Tag.IsChecked = -not [bool]$s.Tag.IsChecked })
        [System.Windows.Controls.Grid]::SetRow($card, [int][math]::Floor($i / 2))
        [System.Windows.Controls.Grid]::SetColumn($card, $i % 2)
        [void]$grid.Children.Add($card)
        $Script:CleanItems[$c.Id] = @{ Card = $card; Check = $cb; Size = $size; Bytes = [int64]-1 }
        $i++
    }
    Update-AstraCleanSelection
}

function Update-AstraCleanSelection {
    $total = [int64]0; $known = $false
    foreach ($it in $Script:CleanItems.Values) {
        $sel = [bool]$it.Check.IsChecked
        Set-AstraCardSelected $it.Card $sel
        if ($sel -and $it.Bytes -ge 0) { $total += $it.Bytes; $known = $true }
    }
    if ($known) { $Script:UI['CleanTotal'].Text = "~$(Format-AstraSize $total)" }
}

# ---------------- Histórico ----------------
function Build-AstraHistory {
    $panel = $Script:UI['HistoryPanel']
    $panel.Children.Clear()
    $Script:UndoButtons = @()
    $applied = @((Get-AstraState).applied)
    if ($applied.Count -eq 0) {
        $card = New-AstraCard
        $sp = New-Object System.Windows.Controls.StackPanel
        $sp.HorizontalAlignment = 'Center'
        $sp.Margin = New-AstraThickness 0 30 0 30
        $ic = New-AstraIconTile -Glyph 0xE81C -Color '#A1A1AA' -Size 56
        $ic.HorizontalAlignment = 'Center'
        [void]$sp.Children.Add($ic)
        $t = New-AstraText -Text 'Nada aplicado ainda' -Size 16 -Bold
        $t.HorizontalAlignment = 'Center'; $t.Margin = New-AstraThickness 0 14 0 0
        [void]$sp.Children.Add($t)
        $s = New-AstraText -Text 'Quando você aplicar otimizações, elas aparecem aqui com o estado anterior salvo.' -Size 12 -Color '#8A8A93'
        $s.HorizontalAlignment = 'Center'
        [void]$sp.Children.Add($s)
        $card.Child = $sp
        $card.Margin = New-AstraThickness 0 0 0 0
        [void]$panel.Children.Add($card)
        return
    }
    foreach ($e in ($applied | Sort-Object appliedAt -Descending)) {
        $tw = $Script:AllTweaks | Where-Object { $_.id -eq $e.id } | Select-Object -First 1
        $meta = Get-AstraCategoryMeta $(if ($tw) { $tw.category } else { '' })
        $card = New-AstraCard
        $card.Margin = New-AstraThickness 0 0 0 10
        $g = New-AstraGrid @('auto', '1', 'auto')
        $icon = New-AstraIconTile -Glyph $meta.Glyph -Color $meta.Color
        $icon.VerticalAlignment = 'Center'
        [void]$g.Children.Add($icon)
        $mid = New-Object System.Windows.Controls.StackPanel
        $mid.Margin = New-AstraThickness 14 0 12 0
        $mid.VerticalAlignment = 'Center'
        [System.Windows.Controls.Grid]::SetColumn($mid, 1)
        [void]$mid.Children.Add((New-AstraText -Text $e.name -Size 14 -Bold))
        $when = 'Aplicado em ' + ([datetime]$e.appliedAt).ToString('dd/MM/yyyy HH:mm') + '  ·  ' + (Get-AstraSnapshotSummary $e.original)
        $w = New-AstraText -Text $when -Size 12 -Color '#8A8A93' -Wrap
        $w.Margin = New-AstraThickness 0 3 0 0
        [void]$mid.Children.Add($w)
        [void]$g.Children.Add($mid)
        $btn = New-Object System.Windows.Controls.Button
        $btn.Style = $Script:Window.FindResource('Ghost')
        $btn.Content = 'Desfazer'
        $btn.Margin = New-AstraThickness 0 0 0 0
        $btn.VerticalAlignment = 'Center'
        $btn.Tag = $e.id
        $btn.Add_Click({
            param($s, $a)
            Show-AstraDialog -Title 'Desfazer esta otimização?' -Text 'O valor que existia antes no seu PC será restaurado.' -OkText 'Desfazer' -Glyph 0xE7A7 -Action @{ Kind = 'undo'; Ids = @([string]$s.Tag) }
        })
        [System.Windows.Controls.Grid]::SetColumn($btn, 2)
        [void]$g.Children.Add($btn)
        $card.Child = $g
        [void]$panel.Children.Add($card)
        $Script:UndoButtons += $btn
    }
}

function Get-AstraSnapshotSummary {
    param($Original)
    $parts = @()
    $r = @($Original.registry | Where-Object { $_ }).Count
    $s = @($Original.services | Where-Object { $_ }).Count
    $t = @($Original.tasks | Where-Object { $_ }).Count
    if ($r) { $parts += "$r valor(es) de registro" }
    if ($s) { $parts += "$s serviço(s)" }
    if ($t) { $parts += "$t tarefa(s)" }
    if ($Original.powerplan) { $parts += 'plano de energia' }
    if ($null -ne $Original.hibernate) { $parts += 'hibernação' }
    return 'estado salvo: ' + ($parts -join ', ')
}

# ---------------- Uso ao vivo ----------------
function Initialize-AstraNative {
    if ('AstraNative' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class AstraNative {
    [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out long idle, out long kernel, out long user);
    [DllImport("kernel32.dll")] public static extern ulong GetTickCount64();
    [StructLayout(LayoutKind.Sequential)]
    public class MEMORYSTATUSEX {
        public uint dwLength = (uint)Marshal.SizeOf(typeof(MEMORYSTATUSEX));
        public uint dwMemoryLoad; public ulong ullTotalPhys; public ulong ullAvailPhys;
        public ulong ullTotalPageFile; public ulong ullAvailPageFile; public ulong ullTotalVirtual;
        public ulong ullAvailVirtual; public ulong ullAvailExtendedVirtual;
    }
    [DllImport("kernel32.dll")] [return: MarshalAs(UnmanagedType.Bool)]
    static extern bool GlobalMemoryStatusEx([In, Out] MEMORYSTATUSEX m);
    static long pIdle, pTotal;
    public static double CpuPercent() {
        long i, k, u;
        if (!GetSystemTimes(out i, out k, out u)) return 0;
        long total = k + u; long dI = i - pIdle; long dT = total - pTotal;
        pIdle = i; pTotal = total;
        if (dT <= 0) return 0;
        return Math.Max(0, Math.Min(100, 100.0 * (dT - dI) / dT));
    }
    public static double[] Memory() {
        var m = new MEMORYSTATUSEX();
        GlobalMemoryStatusEx(m);
        return new double[] { m.ullTotalPhys, m.ullTotalPhys - m.ullAvailPhys };
    }
}
'@
}

function Update-AstraLiveStats {
    if (-not $Script:HasNative) { return }
    try {
        $cpu = [AstraNative]::CpuPercent()
        $mem = [AstraNative]::Memory()
        $ramPct = if ($mem[0] -gt 0) { 100 * $mem[1] / $mem[0] } else { 0 }
        $Script:CpuHist.Add([double]$cpu)
        $Script:RamHist.Add([double]$ramPct)
        while ($Script:CpuHist.Count -gt 40) { $Script:CpuHist.RemoveAt(0) }
        while ($Script:RamHist.Count -gt 40) { $Script:RamHist.RemoveAt(0) }
        $Script:UI['CpuText'].Text = '{0:N0}%' -f $cpu
        $Script:UI['RamText'].Text = '{0:N0}%' -f $ramPct
        $Script:UI['LiveCpu'].Text = 'CPU {0:N0}%' -f $cpu
        $Script:UI['LiveRam'].Text = 'RAM {0:N0}%' -f $ramPct
        $hot = if ($cpu -ge 85 -or $ramPct -ge 90) { '#FACC15' } else { '#4ADE80' }
        if ($Script:LiveHot -ne $hot) { $Script:LiveHot = $hot; $Script:UI['LiveDot'].Fill = New-AstraBrush $hot }
        $Script:UI['RamSub'].Text = '{0} de {1} em uso' -f (Format-AstraSize $mem[1]), (Format-AstraSize $mem[0])
        Set-AstraSpark $Script:UI['CpuSpark'] $Script:UI['CpuLine'] $Script:CpuHist
        Set-AstraSpark $Script:UI['RamSpark'] $Script:UI['RamLine'] $Script:RamHist

        $Script:LiveTick++
        if ($Script:LiveTick % 5 -eq 1) {
            $d = New-Object System.IO.DriveInfo($env:SystemDrive)
            $used = $d.TotalSize - $d.TotalFreeSpace
            $Script:UI['DiskLabel'].Text = "DISCO $($env:SystemDrive)"
            $Script:UI['DiskText'].Text = '{0:N0}%' -f (100 * $used / $d.TotalSize)
            $Script:UI['DiskSub'].Text = '{0} livres de {1}' -f (Format-AstraSize $d.TotalFreeSpace), (Format-AstraSize $d.TotalSize)
            Set-AstraBarValue $Script:UI['DiskBar'] (100 * $used / $d.TotalSize) 900
            $up = [TimeSpan]::FromMilliseconds([double][AstraNative]::GetTickCount64())
            $Script:UI['InfoUptime'].Text = if ($up.Days -gt 0) { '{0}d {1}h {2}min' -f $up.Days, $up.Hours, $up.Minutes } else { '{0}h {1}min' -f $up.Hours, $up.Minutes }
            $Script:UI['InfoProcs'].Text = [string]([System.Diagnostics.Process]::GetProcesses().Length)
        }
    } catch { }
}

# ---------------- Jobs em segundo plano ----------------
function Set-AstraBusy {
    param([bool]$Busy)
    $Script:UI['BusyBar'].Visibility = if ($Busy) { 'Visible' } else { 'Collapsed' }
    $Script:UI['BusyBar'].IsIndeterminate = $Busy
    $Script:UI['StatusDot'].Fill = New-AstraBrush $(if ($Busy) { '#FACC15' } else { '#4ADE80' })
    Set-AstraPulse $Script:UI['StatusDot'] $Busy
    foreach ($n in 'BtnDiagRun', 'BtnDiagApply', 'BtnApply', 'BtnDiscard', 'BtnScan', 'BtnClean', 'BtnUndoAll', 'BtnQuickOptimize', 'BtnQuickClean', 'TogglePower', 'BtnStartupRefresh', 'BtnPresetRec', 'BtnPresetGamer', 'BtnRiskApply', 'BtnRiskDiscard') {
        if ($Script:UI[$n]) { $Script:UI[$n].IsEnabled = -not $Busy }
    }
    foreach ($b in @($Script:UndoButtons) + @($Script:DiagButtons) + @($Script:ToolButtons) + @($Script:StartupToggles)) { if ($b) { $b.IsEnabled = -not $Busy } }
    if ($Script:TweakItems) { foreach ($it in $Script:TweakItems.Values) { $it.Toggle.IsEnabled = -not $Busy } }
    foreach ($b in @($Script:ProgButtons) + @($Script:ProgToggles)) { if ($b) { $b.IsEnabled = -not $Busy } }
    if ($Script:UI['BtnProgAction']) { $Script:UI['BtnProgAction'].IsEnabled = -not $Busy }
    if (-not $Busy -and $null -ne $Script:ProgToggles) { Update-AstraProgSelection }
    if (-not $Busy) {
        if ($Script:TweakItems) { Update-AstraPendingSummary }
        if ($Script:DiagChecks) { Update-AstraDiagSelection }
    }
}

function Start-AstraJob {
    param([Parameter(Mandatory)][string]$Code, [object[]]$Arguments = @(), [scriptblock]$OnComplete)
    if ($Script:Job) {
        Show-AstraDialog -Info -Glyph 0xE916 -OkText 'OK' -Title 'Aguarde um instante' -Text 'Ainda estou terminando a tarefa anterior.'
        return
    }
    $iss = [System.Management.Automation.Runspaces.InitialSessionState]::CreateDefault()
    foreach ($fn in (Get-ChildItem function: | Where-Object { $_.Name -match 'Astra' })) {
        $iss.Commands.Add((New-Object System.Management.Automation.Runspaces.SessionStateFunctionEntry -ArgumentList $fn.Name, $fn.Definition))
    }
    $iss.Variables.Add((New-Object System.Management.Automation.Runspaces.SessionStateVariableEntry -ArgumentList 'AstraSync', $Script:Sync, ''))
    $iss.Variables.Add((New-Object System.Management.Automation.Runspaces.SessionStateVariableEntry -ArgumentList 'AstraTweaks', $Script:AllTweaks, ''))
    $iss.Variables.Add((New-Object System.Management.Automation.Runspaces.SessionStateVariableEntry -ArgumentList 'AstraVersion', $AstraVersion, ''))
    $rs = [runspacefactory]::CreateRunspace($iss)
    $rs.ApartmentState = 'STA'
    $rs.Open()
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($Code)
    foreach ($a in $Arguments) { [void]$ps.AddArgument($a) }
    Set-AstraBusy $true
    $Script:Job = @{ PS = $ps; RS = $rs; Handle = $ps.BeginInvoke(); OnComplete = $OnComplete }
}

# Texto da barra de status: mensagens técnicas viram uma frase simples (o detalhe fica em Atividade)
function Get-AstraFriendlyStatus {
    param([string]$Line)
    $msg = $Line -replace '^\[[^\]]+\]\s+\S+\s+', ''
    if ($Line -match '^\[[^\]]+\]\s+ERRO') {
        if ($msg -match '^Falha na tarefa|Erro na interface|Argument|Exception|ScriptBlock|linha:') { return 'Algo não saiu como esperado. Clique em Atividade para ver os detalhes.' }
        if ($msg.Length -gt 110) { return $msg.Substring(0, 107) + '... (veja em Atividade)' }
    }
    if ($msg.Length -gt 140) { return $msg.Substring(0, 137) + '...' }
    return $msg
}

function Invoke-AstraUiTick {
    $sb = New-Object System.Text.StringBuilder
    $line = $null
    $last = $null
    while ($Script:Sync.LogQueue.TryDequeue([ref]$line)) { [void]$sb.AppendLine($line); $last = $line; Update-AstraSplashFromLog $line }
    if ($sb.Length -gt 0) {
        $Script:UI['LogBox'].AppendText($sb.ToString())
        $Script:UI['LogBox'].ScrollToEnd()
        $Script:UI['LastLog'].Text = Get-AstraFriendlyStatus $last
    }
    $job = $Script:Job
    if ($job -and $job.Handle.IsCompleted) {
        $Script:Job = $null
        $result = $null
        try { $result = $job.PS.EndInvoke($job.Handle) }
        catch {
            $m = $_.Exception.Message
            if ($_.Exception.InnerException) { $m = $_.Exception.InnerException.Message }
            Write-AstraLog "Falha na tarefa: $m" 'ERRO'
        }
        foreach ($err in $job.PS.Streams.Error) {
            $where = ''
            try {
                $ii = $err.InvocationInfo
                if ($ii -and $ii.Line) { $where = " | linha: $($ii.Line.Trim())" }
                if ($err.ScriptStackTrace) { $where += " | em: " + (($err.ScriptStackTrace -split "`n" | Select-Object -First 2) -join ' <- ') }
            } catch { }
            Write-AstraLog "$err$where" 'ERRO'
        }
        $job.PS.Dispose()
        $job.RS.Dispose()
        Set-AstraBusy $false
        if ($job.OnComplete) {
            $value = $null
            if ($result -and $result.Count -gt 0) { $value = $result[$result.Count - 1]; if ($value -is [psobject]) { $value = $value.PSObject.BaseObject } }
            try { & $job.OnComplete $value } catch { Write-AstraLog "Erro na interface: $($_.Exception.Message)" 'ERRO' }
        }
    }
}

# Scripts executados nos runspaces (as funções Astra são copiadas para lá)
$Script:JobStatus = @'
$h = @{}
foreach ($t in $AstraTweaks) {
    try { $h[$t.id] = [bool](Test-AstraTweak -Tweak $t) } catch { $h[$t.id] = $false }
}
@{ Status = $h; Sys = (Get-AstraSystemInfo); Stats = (Get-AstraStats) }
'@

$Script:JobApply = @'
param($Ids, $RestorePoint)
if ($RestorePoint) { Write-AstraLog 'Criando ponto de restauração (pode levar 1 minuto)...'; [void](New-AstraRestorePoint) }
$ok = 0; $fail = 0
foreach ($id in $Ids) {
    $t = $AstraTweaks | Where-Object { $_.id -eq $id } | Select-Object -First 1
    if (-not $t) { continue }
    Write-AstraLog "Aplicando: $($t.name)..."
    try { if (Invoke-AstraTweak -Tweak $t) { $ok++ } else { $fail++ } }
    catch { $fail++; Write-AstraLog "$($t.name): $($_.Exception.Message)" 'ERRO' }
}
Write-AstraLog "Concluído: $ok aplicada(s) sem erros, $fail com problemas." 'OK'
'@

$Script:JobChanges = @'
param($ApplyIds, $UndoIds, $RestorePoint)
if ($RestorePoint -and @($ApplyIds).Count -gt 0) { Write-AstraLog 'Criando ponto de restauração (pode levar 1 minuto)...'; [void](New-AstraRestorePoint) }
$ok = 0; $fail = 0
foreach ($id in @($ApplyIds)) {
    if (-not $id) { continue }
    $t = $AstraTweaks | Where-Object { $_.id -eq $id } | Select-Object -First 1
    if (-not $t) { continue }
    Write-AstraLog "Ligando: $($t.name)..."
    try { if (Invoke-AstraTweak -Tweak $t) { $ok++ } else { $fail++ } }
    catch { $fail++; Write-AstraLog "$($t.name): $($_.Exception.Message)" 'ERRO' }
}
foreach ($id in @($UndoIds)) {
    if (-not $id) { continue }
    Write-AstraLog "Desligando (restaurando estado anterior): $id..."
    try { if (Undo-AstraTweak -Id $id) { $ok++ } else { $fail++ } }
    catch { $fail++; Write-AstraLog "$id : $($_.Exception.Message)" 'ERRO' }
}
Write-AstraLog "Concluído: $ok alteração(ões) sem erros, $fail com problemas." 'OK'
'@

$Script:JobUndo = @'
param($Ids)
$ok = 0; $fail = 0
foreach ($id in $Ids) {
    try { if (Undo-AstraTweak -Id $id) { $ok++ } else { $fail++ } }
    catch { $fail++; Write-AstraLog "$id : $($_.Exception.Message)" 'ERRO' }
}
Write-AstraLog "Desfazer concluído: $ok restaurada(s), $fail com problemas." 'OK'
'@

$Script:JobScan = @'
$h = @{}
foreach ($c in (Get-AstraCleanupTargets)) {
    if ($c.Id -eq 'winsxs') { $h[$c.Id] = -1; continue }
    Write-AstraLog "Analisando: $($c.Name)..."
    $h[$c.Id] = [int64](Measure-AstraCleanupTarget -Target $c)
}
Write-AstraLog 'Análise concluída.' 'OK'
@{ Sizes = $h }
'@

$Script:JobClean = @'
param($Ids)
$total = [int64]0
foreach ($c in (Get-AstraCleanupTargets | Where-Object { $Ids -contains $_.Id })) {
    Write-AstraLog "Limpando: $($c.Name)..."
    try { $total += [int64](Invoke-AstraCleanupTarget -Target $c) }
    catch { Write-AstraLog "$($c.Name): $($_.Exception.Message)" 'ERRO' }
}
Add-AstraFreed -Bytes $total
Write-AstraLog "Limpeza concluída. Total liberado: $(Format-AstraSize $total)" 'OK'
@{ Freed = $total; Stats = (Get-AstraStats) }
'@

function Start-AstraStatusRefresh {
    Start-AstraJob -Code $Script:JobStatus -OnComplete {
        param($r)
        if (-not $r) { return }
        Update-AstraTweakStatus $r['Status']
        $sys = $r['Sys']
        $Script:UI['InfoOs'].Text = $sys['Os']
        $Script:UI['InfoCpu'].Text = $sys['Cpu']
        $Script:UI['InfoGpu'].Text = $sys['Gpu']
        $Script:UI['InfoRam'].Text = "$($sys['RamGb']) GB"
        $Script:UI['CpuSub'].Text = $sys['Cpu']
        $Script:UI['PlanText'].Text = $sys['Plan']
        Update-AstraStatsView $r['Stats']
        if ($Script:DiagRan -and $Script:DiagStale) { $Script:DiagStale = $false; Start-AstraDiag }
    }
}

function Start-AstraScan {
    foreach ($it in $Script:CleanItems.Values) { $it.Size.Text = '...' }
    $Script:UI['CleanTotal'].Text = 'Analisando...'
    Start-AstraJob -Code $Script:JobScan -OnComplete {
        param($r)
        if (-not $r) { return }
        $sizes = $r['Sizes']
        $all = [int64]0
        foreach ($id in $sizes.Keys) {
            $v = [int64]$sizes[$id]
            $it = $Script:CleanItems[$id]
            $it.Bytes = $v
            if ($v -lt 0) { $it.Size.Text = 'n/d' } else { $it.Size.Text = Format-AstraSize $v; $all += $v }
        }
        $Script:UI['CleanSub'].Text = "Total encontrado: $(Format-AstraSize $all). O valor grande acima soma só os itens selecionados."
        Update-AstraCleanSelection
    }
}


# ---------------- Diagnóstico ----------------
$Script:JobDiag = @'
Invoke-AstraDiagnostics -Tweaks $AstraTweaks
'@

function Start-AstraDiag {
    $Script:UI['DiagTitle'].Text = 'Analisando o seu PC...'
    $Script:UI['DiagSub'].Text = 'Lendo hardware, configurações, inicialização e registros de eventos. Leva alguns segundos.'
    $Script:UI['DiagScore'].Text = '..'
    Start-AstraJob -Code $Script:JobDiag -OnComplete {
        param($r)
        if ($r) { Show-AstraDiagResult $r }
    }
}

function Get-AstraSeverityMeta {
    param([string]$Severity)
    switch ($Severity) {
        'alta'  { return @{ Label = 'Importante'; Color = '#F87171' } }
        'media' { return @{ Label = 'Recomendado'; Color = '#E4E4E7' } }
        'baixa' { return @{ Label = 'Opcional'; Color = '#71717A' } }
    }
    return @{ Label = 'Para saber'; Color = '#A1A1AA' }
}





function Invoke-AstraFindingAction {
    param($Finding, $Detail = $null, $Button = $null)
    switch ($Finding.Action) {
        'tweak' {
            $t = $Script:AllTweaks | Where-Object { $_.id -eq $Finding.Target } | Select-Object -First 1
            $rp = [bool]$Script:RestorePref
            Show-AstraDialog -Title "$(if ($t.fix) { 'Corrigir' } else { 'Aplicar' }): $($t.name)?" -OkText $(if ($t.fix) { 'Corrigir' } else { 'Aplicar' }) -Text 'O estado atual será salvo para você poder desfazer depois em Desfazer mudanças.' -Action @{ Kind = 'apply'; Ids = @($Finding.Target); RestorePoint = $rp }
        }
        'undo' {
            Show-AstraDialog -Title 'Desfazer esta otimização?' -Text 'O valor que existia antes no seu PC será restaurado.' -OkText 'Desfazer' -Glyph 0xE7A7 -Action @{ Kind = 'undo'; Ids = @($Finding.Target) }
        }
        'clean' { Show-AstraPage 'Clean'; Start-AstraScan }
        'page' { Show-AstraPage $Finding.Target }
        'analyze' { if ($Detail) { Start-AstraEventAnalysis $Detail $Button } }
        'run' {
            try { Start-Process $Finding.Target } catch { Write-AstraLog "Não foi possível abrir $($Finding.Target): $($_.Exception.Message)" 'ERRO' }
        }
    }
}


# ---------------- Ferramentas ----------------
$Script:JobTool = @'
param($Id)
Invoke-AstraTool -Id $Id
'@

function Get-AstraToolDefs {
    return @(
        @{ Id = 'repair'; Glyph = 0xE90F; Title = 'Reparar arquivos do Windows'; Desc = 'Roda o DISM e o SFC para encontrar e consertar arquivos corrompidos do sistema. Resolve erros estranhos, travamentos e programas que não abrem.'; Time = '15 a 30 minutos'; Confirm = $true }
        @{ Id = 'winupdate'; Glyph = 0xE895; Title = 'Reativar o Windows Update'; Desc = 'Liga de uma vez tudo o que o Windows Update precisa: os serviços, as políticas de bloqueio, as pausas e as tarefas agendadas. Não deixa pela metade. Use quando o Update foi desligado por outro otimizador ou por um "Windows Update Blocker".'; Time = 'menos de 1 minuto'; Confirm = $true }
        @{ Id = 'network'; Glyph = 0xE968; Title = 'Resetar a rede'; Desc = 'Reseta o Winsock, o TCP/IP e o cache de DNS. Use quando a internet estiver estranha, sites não abrirem ou o ping estiver instável. Pede reinício.'; Time = 'menos de 1 minuto'; Confirm = $true }
        @{ Id = 'dns'; Glyph = 0xE774; Title = 'Limpar cache de DNS'; Desc = 'Resolve sites que não carregam ou abrem uma versão antiga depois de mudanças no provedor.'; Time = 'instantâneo'; Confirm = $false }
        @{ Id = 'explorer'; Glyph = 0xE72C; Title = 'Reiniciar o Explorer'; Desc = 'Recarrega a barra de tarefas, o Menu Iniciar e a área de trabalho. Útil quando algo some ou trava, e para aplicar o menu de contexto clássico.'; Time = 'alguns segundos'; Confirm = $false }
        @{ Id = 'restorepoint'; Glyph = 0xE777; Title = 'Criar ponto de restauração'; Desc = 'Salva uma cópia das configurações do Windows para você voltar no tempo se algo der errado.'; Time = 'cerca de 1 minuto'; Confirm = $false }
    )
}

function Build-AstraTools {
    $panel = $Script:UI['ToolsPanel']
    $panel.Children.Clear()
    $Script:ToolButtons = @()
    [void]$panel.Children.Add((Build-AstraBenchCard))
    foreach ($t in (Get-AstraToolDefs)) {
        $row = New-AstraRow
        $row.Padding = New-AstraThickness 18 16 18 16
        $row.Margin = New-AstraThickness 0 0 0 8
        $g = New-AstraGrid @('auto', '1', 'auto')
        $icon = New-AstraIconTile -Glyph $t.Glyph -Color '#D4D4D8'
        $icon.VerticalAlignment = 'Center'
        [void]$g.Children.Add($icon)
        $mid = New-Object System.Windows.Controls.StackPanel
        $mid.Margin = New-AstraThickness 16 0 16 0
        $mid.VerticalAlignment = 'Center'
        [System.Windows.Controls.Grid]::SetColumn($mid, 1)
        [void]$mid.Children.Add((New-AstraText -Text $t.Title -Size 14 -Bold))
        $d = New-AstraText -Text $t.Desc -Size 12 -Color '#8A8A93' -Wrap
        $d.Margin = New-AstraThickness 0 3 0 0
        [void]$mid.Children.Add($d)
        $tm = New-AstraText -Text "Tempo: $($t.Time)" -Size 11 -Color '#55555C'
        $tm.Margin = New-AstraThickness 0 4 0 0
        [void]$mid.Children.Add($tm)
        [void]$g.Children.Add($mid)
        $btn = New-Object System.Windows.Controls.Button
        $btn.Style = $Script:Window.FindResource('Ghost')
        $btn.Content = 'Executar'
        $btn.Margin = New-AstraThickness 0 0 0 0
        $btn.VerticalAlignment = 'Center'
        $btn.Tag = $t
        $btn.Add_Click({
            param($s, $e)
            $t = $s.Tag
            if ($t.Confirm) {
                Show-AstraDialog -Title "$($t.Title)?" -OkText 'Executar' -Glyph $t.Glyph -Text "$($t.Desc) Tempo estimado: $($t.Time). Você pode continuar usando o PC enquanto isso." -Action @{ Kind = 'tool'; Id = $t.Id }
            } else { Invoke-AstraDialogAction @{ Kind = 'tool'; Id = $t.Id } }
        })
        [System.Windows.Controls.Grid]::SetColumn($btn, 2)
        [void]$g.Children.Add($btn)
        $row.Child = $g
        [void]$panel.Children.Add($row)
        $Script:ToolButtons += $btn
    }
}

# ---------------- Janela de seleção (lista com interruptores) ----------------
function Show-AstraPick {
    param([string]$Title, [string]$Sub, [object[]]$Items, [string]$OkText = 'OK', [scriptblock]$OnOk, [switch]$Danger)
    $Script:UI['PickTitle'].Text = $Title
    $Script:UI['PickSub'].Text = $Sub
    $Script:UI['PickOk'].Content = $OkText
    $Script:UI['PickOk'].Style = $Script:Window.FindResource($(if ($Danger) { 'Danger' } else { 'Primary' }))
    $panel = $Script:UI['PickPanel']
    $panel.Children.Clear()
    $Script:PickToggles = @()
    $lastGroup = $null
    foreach ($it in $Items) {
        if ($it.Group -and $it.Group -ne $lastGroup) {
            $lastGroup = $it.Group
            $h = New-AstraText -Text ([string]$it.Group).ToUpper() -Size 10 -Bold -Color '#6B7FA8'
            $h.Margin = New-AstraThickness 2 10 0 6
            [void]$panel.Children.Add($h)
        }
        $row = New-AstraRow -Tone $(if ($it.Danger) { 'risk' } else { 'normal' })
        $row.Padding = New-AstraThickness 14 9 14 9
        $row.Margin = New-AstraThickness 0 0 0 4
        $row.Cursor = [System.Windows.Input.Cursors]::Hand
        $g = New-AstraGrid @('1', 'auto')
        $mid = New-Object System.Windows.Controls.StackPanel
        $t1 = New-AstraText -Text ([string]$it.Title) -Size 13 -Bold
        $t1.TextTrimming = 'CharacterEllipsis'
        $t1.ToolTip = [string]$it.Title
        [void]$mid.Children.Add($t1)
        if ($it.Sub) { [void]$mid.Children.Add((New-AstraText -Text ([string]$it.Sub) -Size 11 -Color $(if ($it.Danger) { '#F87171' } else { '#8A8A93' }) -Wrap)) }
        [void]$g.Children.Add($mid)
        $tg = New-AstraToggle
        $tg.IsChecked = [bool]$it.Checked
        $tg.Tag = $it.Key
        [System.Windows.Controls.Grid]::SetColumn($tg, 1)
        [void]$g.Children.Add($tg)
        $row.Child = $g
        $row.Tag = $tg
        $row.Add_MouseLeftButtonUp({ param($s, $e) $s.Tag.IsChecked = -not [bool]$s.Tag.IsChecked })
        [void]$panel.Children.Add($row)
        $Script:PickToggles += $tg
    }
    $Script:PickOnOk = $OnOk
    $Script:UI['PickOverlay'].Visibility = 'Visible'
    Start-AstraFadeIn -El $Script:UI['PickOverlay'] -Ms 180 -Dy 0
    Start-AstraFadeIn -El $Script:UI['PickCard'] -Ms 260 -Dy 14
}

function Close-AstraPick { $Script:UI['PickOverlay'].Visibility = 'Collapsed' }

# ---------------- Exportar / importar configuração ----------------
function Export-AstraConfig {
    $items = @()
    foreach ($t in @($Script:Tweaks | Sort-Object { if ($_.category -eq 'Cuidado') { 1 } else { 0 } }, category)) {
        $items += @{ Key = $t.id; Title = $t.name; Group = $t.category; Checked = [bool]($Script:LastStatus -and $Script:LastStatus[$t.id]); Danger = ($t.category -eq 'Cuidado') }
    }
    Show-AstraPick -Title 'Exportar configuração' -Sub 'Escolha o que vai no arquivo. Já vem marcado o que está ligado neste PC. Depois é só importar no outro PC por Desfazer mudanças > Importar config.' -Items $items -OkText 'Salvar arquivo' -OnOk {
        param($Sel)
        if (@($Sel).Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE946 -OkText 'OK' -Title 'Nada selecionado' -Text 'Marque pelo menos uma otimização.'; return }
        $dlg = New-Object Microsoft.Win32.SaveFileDialog
        $dlg.Filter = 'Configuração do Astra (*.astra)|*.astra|JSON (*.json)|*.json'
        $dlg.FileName = 'astra-config-' + (Get-Date).ToString('yyyy-MM-dd') + '.astra'
        if (-not $dlg.ShowDialog($Script:Window)) { return }
        $cfg = [ordered]@{ format = 'astra-config'; version = 1; app = $AstraVersion; created = (Get-Date).ToString('s'); tweaks = @($Sel) }
        try {
            ($cfg | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath $dlg.FileName -Encoding UTF8
            Write-AstraLog "Configuração exportada ($(@($Sel).Count) itens): $($dlg.FileName)" 'OK'
            Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Configuração salva' -Text "$(@($Sel).Count) otimização(ões) salvas em $($dlg.FileName). Copie o arquivo para o outro PC e use Desfazer mudanças > Importar config."
        } catch { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não foi possível salvar' -Text $_.Exception.Message }
    }
}

function Import-AstraConfig {
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Filter = 'Configuração do Astra (*.astra;*.json)|*.astra;*.json|Todos os arquivos|*.*'
    if (-not $dlg.ShowDialog($Script:Window)) { return }
    try {
        $cfg = Get-Content -LiteralPath $dlg.FileName -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($cfg.format -ne 'astra-config') { throw 'Este arquivo não é uma configuração do Astra.' }
    } catch { Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Arquivo inválido' -Text $_.Exception.Message; return }
    $ids = @($cfg.tweaks | ForEach-Object { [string]$_ })
    $items = @()
    $unknown = 0
    foreach ($id in $ids) {
        $it = $Script:TweakItems[$id]
        if (-not $it) { $unknown++; continue }
        $active = [bool]($Script:LastStatus -and $Script:LastStatus[$id])
        $items += @{ Key = $id; Title = $it.Tweak.name; Group = $it.Tweak.category; Checked = (-not $active); Danger = $it.Risk; Sub = $(if ($active) { 'Já está ligada neste PC' } else { '' }) }
    }
    if ($items.Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE946 -OkText 'OK' -Title 'Nada para importar' -Text 'O arquivo não tem otimizações conhecidas por esta versão do Astra.'; return }
    $extra = if ($unknown) { " $unknown item(ns) do arquivo não existem nesta versão e foram ignorados." } else { '' }
    Show-AstraPick -Title 'Importar configuração' -Sub ("Arquivo criado em $($cfg.created) (Astra $($cfg.app)). Os itens marcados vão para a lista de Otimizações como alterações pendentes; nada é aplicado sem você clicar em Aplicar." + $extra) -Items $items -OkText 'Carregar' -OnOk {
        param($Sel)
        $n = 0; $risk = 0
        foreach ($id in @($Sel)) {
            $it = $Script:TweakItems[$id]
            if (-not $it -or $it.Toggle.IsChecked) { continue }
            $it.Toggle.IsChecked = $true
            Set-AstraPendingFromToggle $it.Toggle
            $n++
            if ($it.Risk) { $risk++ }
        }
        Show-AstraPage 'Tweaks'
        $txt = "$n alteração(ões) carregadas como pendentes. Revise e clique em Aplicar alterações."
        if ($risk) { $txt += " $risk delas estão na aba Cuidado e também precisam ser aplicadas lá (ou pelo mesmo botão)." }
        Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Configuração carregada' -Text $txt
    }
}

# ---------------- Programas ----------------
$Script:JobWingetScan = @'
@{ Items = @(Get-AstraWingetUpgrades) }
'@
$Script:JobWingetSearch = @'
param($Q)
@{ Items = @(Get-AstraWingetSearch -Query $Q) }
'@
$Script:JobWingetRun = @'
param($Ids, $Upgrade)
if ($Upgrade) { Invoke-AstraWingetInstall -Ids $Ids -Upgrade } else { Invoke-AstraWingetInstall -Ids $Ids }
'@
$Script:JobBloatScan = @'
@{ Items = @(Get-AstraBloatInstalled) }
'@
$Script:JobBloatRemove = @'
param($Pkgs)
Remove-AstraBloat -Packages $Pkgs
'@
$Script:JobInstalledScan = @'
@{ Items = @(Get-AstraInstalledPrograms) }
'@
$Script:JobUninstall = @'
param($Program)
$r = Invoke-AstraUninstall -Program $Program
$left = @()
if ($r.Ran) { $left = @(Find-AstraLeftovers -Program $Program) }
@{ Ran = $r.Ran; Still = $r.StillInstalled; Left = $left }
'@
$Script:JobRuntimes = @'
@{ Items = @(Get-AstraRuntimeStatus) }
'@
$Script:JobDrivers = @'
@{ Items = @(Get-AstraDriverReport) }
'@
$Script:JobLeftovers = @'
param($Items)
Remove-AstraLeftovers -Items $Items
'@

function Get-AstraProgTabDefs {
    return @(
        @{ Key = 'update'; Label = 'Atualizar' }
        @{ Key = 'install'; Label = 'Instalar' }
        @{ Key = 'bloat'; Label = 'Apps do Windows' }
        @{ Key = 'installed'; Label = 'Desinstalar' }
        @{ Key = 'wu'; Label = 'Windows Update' }
    )
}

function Build-AstraProgTabs {
    $wp = $Script:UI['ProgTabs']
    $wp.Children.Clear()
    $Script:ProgTabButtons = @{}
    foreach ($t in (Get-AstraProgTabDefs)) {
        $b = New-Object System.Windows.Controls.Button
        $b.Content = $t.Label
        $b.Tag = $t.Key
        $b.Style = $Script:Window.FindResource('Chip')
        $b.Add_Click({ param($s, $e) Set-AstraProgTab $s.Tag })
        [void]$wp.Children.Add($b)
        $Script:ProgTabButtons[$t.Key] = $b
    }
}

function New-AstraSmallButton {
    param([string]$Text, [string]$Style = 'Ghost', [scriptblock]$OnClick)
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $Script:Window.FindResource($Style)
    $b.Content = $Text
    $b.Padding = New-AstraThickness 14 8 14 8
    $b.Margin = New-AstraThickness 8 0 0 0
    $b.Add_Click($OnClick)
    $Script:ProgButtons += $b
    return $b
}

function Set-AstraProgTab {
    param([string]$Tab)
    $Script:ProgTab = $Tab
    foreach ($k in $Script:ProgTabButtons.Keys) { $Script:ProgTabButtons[$k].Style = $Script:Window.FindResource($(if ($k -eq $Tab) { 'ChipOn' } else { 'Chip' })) }
    $top = $Script:UI['ProgTopActions']
    $top.Children.Clear()
    $Script:ProgButtons = @()
    $Script:UI['ProgSearch'].Text = ''
    if (-not $Script:WingetState -or $Script:WingetState.State -ne 'ok') { $Script:WingetState = Test-AstraWinget }
    $hasWinget = $Script:WingetState.State -eq 'ok'
    switch ($Tab) {
        'update' {
            $Script:UI['ProgTitle'].Text = 'Atualizar programas'
            $Script:UI['ProgSub'].Text = 'Usa o winget, o gerenciador de pacotes oficial da Microsoft. Os programas são baixados do site de cada fabricante.'
            $Script:UI['ProgSearchBox'].Visibility = 'Collapsed'
            [void]$top.Children.Add((New-AstraSmallButton 'Procurar atualizações' 'Ghost' { Start-AstraProgScan 'update' }))
            $Script:UI['BtnProgAction'].Content = 'Atualizar selecionados'
        }
        'install' {
            $Script:UI['ProgTitle'].Text = 'Instalar programas'
            $Script:UI['ProgSub'].Text = 'Marque o que quiser e instale tudo de uma vez, sem abrir sites. Pesquise para achar qualquer outro programa do winget (Enter).'
            $Script:UI['ProgSearchBox'].Visibility = 'Visible'
            $Script:UI['ProgSearchHint'].Text = 'Buscar no winget e apertar Enter...'
            $Script:UI['BtnProgAction'].Content = 'Instalar selecionados'
        }
        'bloat' {
            $Script:UI['ProgTitle'].Text = 'Apps que vêm com o Windows'
            $Script:UI['ProgSub'].Text = 'Remove para todos os usuários, apaga os dados locais do app e impede que volte em contas novas. Dá para reinstalar pela Microsoft Store.'
            $Script:UI['ProgSearchBox'].Visibility = 'Collapsed'
            [void]$top.Children.Add((New-AstraSmallButton 'Marcar recomendados' 'Ghost' {
                $rec = @{}
                foreach ($it in @($Script:ProgData['bloat'])) { if ($it.Rec -eq 'alta') { $rec[$it.Pkg] = $true } }
                foreach ($t in $Script:ProgToggles) { $t.IsChecked = $rec.ContainsKey([string]$t.Tag) }
                Update-AstraProgSelection
            }))
            [void]$top.Children.Add((New-AstraSmallButton 'Verificar de novo' 'Ghost' { Start-AstraProgScan 'bloat' }))
            $Script:UI['BtnProgAction'].Content = 'Remover selecionados'
        }
        'installed' {
            $Script:UI['ProgTitle'].Text = 'Desinstalar e limpar restos'
            $Script:UI['ProgSub'].Text = 'Roda o desinstalador do programa e depois procura pastas, atalhos e chaves de registro que ficaram para trás. Você escolhe o que apagar: pastas vão para a Lixeira e o registro ganha um backup.'
            $Script:UI['ProgSearchBox'].Visibility = 'Visible'
            $Script:UI['ProgSearchHint'].Text = 'Filtrar programas...'
            [void]$top.Children.Add((New-AstraSmallButton 'Atualizar lista' 'Ghost' { Start-AstraProgScan 'installed' }))
        }
        'runtimes' {
            $Script:UI['ProgTitle'].Text = 'Componentes para jogos e programas'
            $Script:UI['ProgSub'].Text = 'Visual C++, DirectX, .NET e outros que jogos e programas pedem para abrir (erros como "VCRUNTIME140.dll não encontrado" ou "d3dx9_43.dll"). Vem marcado o que é recomendado e ainda falta. Instalado pelo winget, direto da Microsoft.'
            $Script:UI['ProgSearchBox'].Visibility = 'Collapsed'
            [void]$top.Children.Add((New-AstraSmallButton 'Verificar de novo' 'Ghost' { Start-AstraProgScan 'runtimes' }))
            $Script:UI['BtnProgAction'].Content = 'Instalar selecionados'
        }
        'wu' {
            $Script:UI['ProgTitle'].Text = 'Windows Update manual'
            $Script:UI['ProgSub'].Text = 'Escolha quais atualizações do Windows instalar, mesmo com o Windows Update desligado. O serviço liga só durante a busca e a instalação e volta a ficar como estava.'
            $Script:UI['ProgSearchBox'].Visibility = 'Collapsed'
            [void]$top.Children.Add((New-AstraSmallButton 'Procurar atualizações do Windows' 'Ghost' { Start-AstraProgScan 'wu' }))
            $Script:UI['BtnProgAction'].Content = 'Instalar selecionadas'
        }
        'drivers' {
            $Script:UI['ProgTitle'].Text = 'Drivers'
            $Script:UI['ProgSub'].Text = 'Mostra dispositivos com problema e a versão e idade dos drivers principais. Cada um tem o link oficial do fabricante para baixar a versão mais nova.'
            $Script:UI['ProgSearchBox'].Visibility = 'Collapsed'
            [void]$top.Children.Add((New-AstraSmallButton 'Verificar de novo' 'Ghost' { Start-AstraProgScan 'drivers' }))
            [void]$top.Children.Add((New-AstraSmallButton 'Gerenciador de Dispositivos' 'Ghost' { Start-Process devmgmt.msc }))
        }
    }
    $Script:UI['ProgBar'].Visibility = if ($Tab -in 'installed', 'drivers') { 'Collapsed' } else { 'Visible' }
    if ($Tab -in 'update', 'install', 'runtimes') {
        if (-not $hasWinget) {
            $Script:UI['ProgSub'].Text = $(if ($Script:WingetState.State -eq 'broken') { 'O winget está instalado, mas não está funcionando. O Astra pode reparar ou reinstalar direto do GitHub oficial da Microsoft, sem a Store e sem o Windows Update.' } else { 'O winget não foi encontrado. O Astra baixa e instala direto do GitHub oficial da Microsoft, sem precisar da Store nem do Windows Update.' })
            [void]$top.Children.Add((New-AstraSmallButton $(if ($Script:WingetState.State -eq 'broken') { 'Reparar winget' } else { 'Instalar winget' }) 'Primary' { Request-AstraWingetInstall }))
        } elseif ($Tab -eq 'update') {
            [void]$top.Children.Add((New-AstraSmallButton 'Reparar winget' 'Ghost' { Request-AstraWingetInstall }))
        }
    }
    Show-AstraProgList
    if (-not $Script:Job -and $Tab -in 'update', 'bloat', 'installed', 'runtimes', 'drivers' -and $null -eq $Script:ProgData[$Tab] -and ($hasWinget -or $Tab -ne 'update')) { Start-AstraProgScan $Tab }
    Set-AstraBusy ([bool]$Script:Job)
}

$Script:JobWingetInstall = @'
Install-AstraWinget
'@

function Request-AstraWingetInstall {
    Show-AstraDialog -Title 'Instalar ou reparar o winget?' -OkText 'Continuar' -Glyph 0xE896 -Text 'O Astra baixa o App Installer e as dependências direto do GitHub oficial da Microsoft (cerca de 230 MB) e instala sem usar a Store nem o Windows Update. Se o winget só estiver quebrado, ele tenta reparar primeiro, o que é bem mais rápido.' -Action @{ Kind = 'wingetinstall' }
}

function Start-AstraProgScan {
    param([string]$Tab)
    $code = switch ($Tab) { 'wu' { $Script:JobWuScan } 'update' { $Script:JobWingetScan } 'bloat' { $Script:JobBloatScan } 'installed' { $Script:JobInstalledScan } 'runtimes' { $Script:JobRuntimes } 'drivers' { $Script:JobDrivers } }
    $Script:ProgScanTab = $Tab
    $Script:ProgLoading = $Tab
    Show-AstraProgList
    Start-AstraJob -Code $code -OnComplete {
        param($r)
        $Script:ProgLoading = $null
        if ($r) { $Script:ProgData[$Script:ProgScanTab] = @($r['Items']) } else { $Script:ProgData[$Script:ProgScanTab] = @() }
        if ($r -and $Script:ProgScanTab -eq 'update' -and $Script:WingetState.State -ne 'ok') { $Script:WingetState = @{ State = 'ok'; Version = '' }; Set-AstraProgTab $Script:ProgTab; return }
        if ($Script:ProgTab -eq $Script:ProgScanTab) { Show-AstraProgList }
        Update-AstraNavBadges
    }
}

function New-AstraProgRow {
    param([string]$Title, [string]$Sub, [string]$Sub2 = '', $Key = $null, [bool]$Checked = $false, [string]$Warn = '', $Button = $null, $Badges = $null)
    $row = New-AstraRow
    $row.Padding = New-AstraThickness 16 10 16 10
    $g = New-AstraGrid @('1', 'auto')
    $mid = New-Object System.Windows.Controls.StackPanel
    $t1 = New-AstraText -Text $Title -Size 14 -Bold
    $t1.TextTrimming = 'CharacterEllipsis'
    if ($Badges) {
        $wl = New-Object System.Windows.Controls.WrapPanel
        [void]$wl.Children.Add($t1)
        foreach ($bg in $Badges) {
            $bd = New-AstraBadge -Text $bg[0] -Hex $bg[1]
            $bd.Margin = New-AstraThickness 8 1 0 0
            $bd.VerticalAlignment = 'Center'
            if ($bg.Count -gt 2) { $bd.ToolTip = $bg[2] }
            [void]$wl.Children.Add($bd)
        }
        [void]$mid.Children.Add($wl)
    } else { [void]$mid.Children.Add($t1) }
    if ($Sub) { [void]$mid.Children.Add((New-AstraText -Text $Sub -Size 12 -Color '#8A8A93' -Wrap)) }
    if ($Sub2) { $s2 = New-AstraText -Text $Sub2 -Size 11 -Color '#55555C'; $s2.TextTrimming = 'CharacterEllipsis'; [void]$mid.Children.Add($s2) }
    if ($Warn) { $w = New-AstraText -Text $Warn -Size 12 -Color '#FACC15' -Wrap; $w.Margin = New-AstraThickness 0 3 0 0; [void]$mid.Children.Add($w) }
    [void]$g.Children.Add($mid)
    if ($null -ne $Key) {
        $tg = New-AstraToggle
        $tg.IsChecked = $Checked
        $tg.Tag = $Key
        $tg.Add_Click({ Update-AstraProgSelection })
        [System.Windows.Controls.Grid]::SetColumn($tg, 1)
        [void]$g.Children.Add($tg)
        $row.Cursor = [System.Windows.Input.Cursors]::Hand
        $row.Tag = $tg
        $row.Add_MouseLeftButtonUp({ param($s, $e) if (-not $s.Tag.IsEnabled) { return }; $s.Tag.IsChecked = -not [bool]$s.Tag.IsChecked; Update-AstraProgSelection })
        $Script:ProgToggles += $tg
    } elseif ($Button) {
        [System.Windows.Controls.Grid]::SetColumn($Button, 1)
        [void]$g.Children.Add($Button)
    }
    $row.Child = $g
    return $row
}

function Add-AstraProgHeader {
    param([string]$Text)
    $h = New-AstraText -Text $Text.ToUpper() -Size 10 -Bold -Color '#6B7FA8'
    $h.Margin = New-AstraThickness 4 12 0 6
    [void]$Script:UI['ProgPanel'].Children.Add($h)
}

function Add-AstraProgNote {
    param([string]$Text)
    $row = New-AstraRow
    $row.Child = New-AstraText -Text $Text -Color '#8A8A93' -Wrap
    [void]$Script:UI['ProgPanel'].Children.Add($row)
}

function Show-AstraProgList {
    $panel = $Script:UI['ProgPanel']
    $panel.Children.Clear()
    $Script:ProgToggles = @()
    $tab = $Script:ProgTab
    if ($Script:ProgLoading -eq $tab) {
        $msg = switch ($tab) { 'wu' { 'Procurando atualizações do Windows (pode levar alguns minutos)...' } 'update' { 'Procurando atualizações pelo winget (pode levar até 1 minuto)...' } 'bloat' { 'Verificando apps instalados...' } 'runtimes' { 'Verificando componentes instalados...' } 'drivers' { 'Lendo dispositivos e drivers...' } default { 'Lendo programas instalados...' } }
        Add-AstraProgNote $msg
        Update-AstraProgSelection
        return
    }
    switch ($tab) {
        'wu' { Show-AstraWuList $panel }
        'update' {
            $items = $Script:ProgData['update']
            if ($null -eq $items) { Add-AstraProgNote 'Clique em Procurar atualizações.' }
            elseif (@($items).Count -eq 0) { Add-AstraProgNote 'Tudo atualizado. Nenhum programa com versão nova no winget.' }
            else { foreach ($it in $items) { [void]$panel.Children.Add((New-AstraProgRow -Title $it.Name -Sub "$($it.Version)  →  $($it.Available)" -Sub2 $it.Id -Key $it.Id -Checked $true)) } }
        }
        'install' {
            if (@($Script:ProgData['search']).Count -gt 0) {
                Add-AstraProgHeader 'Resultados da busca'
                foreach ($it in $Script:ProgData['search']) { [void]$panel.Children.Add((New-AstraProgRow -Title $it.Name -Sub "versão $($it.Version)" -Sub2 $it.Id -Key $it.Id)) }
            }
            $last = ''
            foreach ($it in (Get-AstraWingetCatalog)) {
                if ($it.Group -ne $last) { $last = $it.Group; Add-AstraProgHeader $it.Group }
                [void]$panel.Children.Add((New-AstraProgRow -Title $it.Name -Sub2 $it.Id -Key $it.Id))
            }
        }
        'bloat' {
            $items = $Script:ProgData['bloat']
            if ($null -eq $items) { Add-AstraProgNote 'Clique em Verificar.' }
            elseif (@($items).Count -eq 0) { Add-AstraProgNote 'Nenhum app da lista está instalado. Seu Windows já está limpo.' }
            else {
                Add-AstraProgNote 'Sobre desempenho: a maioria desses apps não roda sozinha, então remover libera espaço e limpa o Menu Iniciar, mas muda pouco a velocidade. O ganho real vem dos que ficam em segundo plano, marcados com impacto médio.'
                $recMeta = @{ alta = @('Remover: recomendado', '#4ADE80'); media = @('Remover: se não usa', '#E4E4E7'); baixa = @('Remover: opcional', '#A1A1AA'); nao = @('Remover: não recomendo', '#F87171') }
                $perfMeta = @{ nenhum = @('Desempenho: sem efeito', '#71717A', 'Não roda em segundo plano. Remover só libera espaço e limpa o menu.'); baixo = @('Desempenho: ganho pequeno', '#A1A1AA', 'Às vezes atualiza dados em segundo plano.'); medio = @('Desempenho: ganho perceptível', '#FACC15', 'Abre com o Windows ou fica rodando em segundo plano, usando RAM e CPU.') }
                $last = ''
                $groupNames = @{ alta = 'Recomendo remover'; media = 'Remova se não usa'; baixa = 'Opcional'; nao = 'Melhor manter' }
                foreach ($it in $items) {
                    $rk = if ($it.Rec) { [string]$it.Rec } else { 'media' }
                    $pk = if ($it.Perf) { [string]$it.Perf } else { 'nenhum' }
                    if ($rk -ne $last) { $last = $rk; Add-AstraProgHeader $groupNames[$rk] }
                    $warn = if (-not $it.Safe) { 'Atenção: ' + $it.Note } else { '' }
                    $sub = if ($it.Safe) { $it.Note } else { '' }
                    $badges = @(, @($recMeta[$rk][0], $recMeta[$rk][1])) + @(, @($perfMeta[$pk][0], $perfMeta[$pk][1], $perfMeta[$pk][2]))
                    [void]$panel.Children.Add((New-AstraProgRow -Title $it.Name -Sub $sub -Sub2 $it.Pkg -Key $it.Pkg -Warn $warn -Badges $badges))
                }
            }
        }
        'runtimes' {
            $items = $Script:ProgData['runtimes']
            if ($null -eq $items) { Add-AstraProgNote 'Clique em Verificar de novo.' }
            else {
                $last = ''
                foreach ($it in $items) {
                    if ($it.Group -ne $last) { $last = $it.Group; Add-AstraProgHeader $it.Group }
                    $sub = if ($it.Installed) { 'Já instalado (marque para reinstalar ou reparar)' } elseif ($it.Rec) { 'Falta instalar · recomendado' } else { 'Não instalado · opcional' }
                    [void]$panel.Children.Add((New-AstraProgRow -Title $it.Name -Sub $sub -Sub2 $it.Id -Key $it.Id -Checked ([bool]($it.Rec -and -not $it.Installed))))
                }
            }
        }
        'drivers' {
            $rep = @($Script:ProgData['drivers']) | Select-Object -First 1
            if ($null -eq $rep) { Add-AstraProgNote 'Clique em Verificar de novo.' }
            else {
                if ($rep['WuOff']) { Add-AstraProgNote 'O Windows Update está desativado, então o Windows não instala nem atualiza drivers sozinho. Use os links abaixo ou religue o Windows Update.' }
                if (@($rep['Problems']).Count -gt 0) {
                    Add-AstraProgHeader 'Dispositivos com problema'
                    foreach ($d in $rep['Problems']) {
                        $b = New-Object System.Windows.Controls.Button
                        $b.Style = $Script:Window.FindResource('Ghost'); $b.Content = 'Baixar driver'; $b.Padding = New-AstraThickness 14 7 14 7; $b.Margin = New-AstraThickness 12 0 0 0; $b.VerticalAlignment = 'Center'
                        $b.Tag = $d.Link
                        $b.Add_Click({ param($s, $e) Start-Process $s.Tag })
                        [void]$panel.Children.Add((New-AstraProgRow -Title $d.Name -Warn ('Problema: ' + $d.Why) -Button $b))
                    }
                } else { Add-AstraProgHeader 'Nenhum dispositivo com problema' }
                if ($rep['Board']) {
                    Add-AstraProgHeader 'Placa-mãe'
                    $b = New-Object System.Windows.Controls.Button
                    $b.Style = $Script:Window.FindResource('Ghost'); $b.Content = 'Drivers da placa-mãe'; $b.Padding = New-AstraThickness 14 7 14 7; $b.Margin = New-AstraThickness 12 0 0 0; $b.VerticalAlignment = 'Center'
                    $b.Tag = $rep['BoardLink']
                    $b.Add_Click({ param($s, $e) Start-Process $s.Tag })
                    [void]$panel.Children.Add((New-AstraProgRow -Title $rep['Board'] -Sub 'Chipset, áudio e rede da placa-mãe costumam estar no site do fabricante dela.' -Button $b))
                }
                if (@($rep['Main'] | Where-Object { $_.Kind -eq 'SYSTEM' }).Count) { Add-AstraProgNote 'Chipset: datas antigas (2015, 2016...) são normais. A AMD e a Intel reaproveitam esses arquivos mesmo no pacote mais novo, então a data não indica que está desatualizado.' }
                $last = ''
                foreach ($d in @($rep['Main'])) {
                    if ($d.Class -ne $last) { $last = $d.Class; Add-AstraProgHeader $d.Class }
                    $b = New-Object System.Windows.Controls.Button
                    $b.Style = $Script:Window.FindResource('Ghost'); $b.Content = 'Site do fabricante'; $b.Padding = New-AstraThickness 14 7 14 7; $b.Margin = New-AstraThickness 12 0 0 0; $b.VerticalAlignment = 'Center'
                    $b.Tag = $d.Link
                    $b.Add_Click({ param($s, $e) Start-Process $s.Tag })
                    # Chipset da AMD/Intel reaproveita arquivos com datas antigas mesmo no pacote mais novo
                    $warn = if ($d.Kind -ne 'SYSTEM' -and $d.Age -gt 365) { "Driver com $([int]($d.Age / 30)) meses: vale procurar uma versão nova." } else { '' }
                    $sub = "$($d.Provider)  ·  versão $($d.Version)$(if ($d.Date) { "  ·  $($d.Date)" })"
                    [void]$panel.Children.Add((New-AstraProgRow -Title $d.Name -Sub $sub -Warn $warn -Button $b))
                }
            }
        }
        'installed' {
            $items = $Script:ProgData['installed']
            if ($null -eq $items) { Add-AstraProgNote 'Clique em Atualizar lista.' }
            else {
                $q = $Script:UI['ProgSearch'].Text.Trim().ToLowerInvariant()
                $shown = 0
                foreach ($it in $items) {
                    if ($q -and -not ("$($it.Name) $($it.Publisher)".ToLowerInvariant().Contains($q))) { continue }
                    $shown++
                    if ($shown -gt 250) { break }
                    $btn = New-Object System.Windows.Controls.Button
                    $btn.Style = $Script:Window.FindResource('Ghost')
                    $btn.Content = 'Desinstalar'
                    $btn.Padding = New-AstraThickness 14 7 14 7
                    $btn.Margin = New-AstraThickness 12 0 0 0
                    $btn.VerticalAlignment = 'Center'
                    $btn.Tag = $it
                    $btn.Add_Click({ param($s, $e) Request-AstraUninstall $s.Tag })
                    $Script:ProgButtons += $btn
                    $parts = @()
                    if ($it.Publisher) { $parts += $it.Publisher }
                    if ($it.Version) { $parts += "v$($it.Version)" }
                    if ($it.Size -gt 0) { $parts += (Format-AstraSize $it.Size) }
                    [void]$panel.Children.Add((New-AstraProgRow -Title $it.Name -Sub ($parts -join '  ·  ') -Button $btn))
                }
                if ($shown -eq 0) { Add-AstraProgNote 'Nenhum programa encontrado com esse nome.' }
            }
        }
    }
    Update-AstraProgSelection
    Start-AstraStagger $panel -Max 10 -StepMs 25 -StartMs 0
}

function Update-AstraProgSelection {
    $n = @($Script:ProgToggles | Where-Object { $_.IsChecked }).Count
    $Script:UI['ProgSelCount'].Text = if (@($Script:ProgToggles).Count -eq 0) { '' } elseif ($n -eq 1) { '1 selecionado' } else { "$n selecionados" }
    $Script:UI['BtnProgAction'].IsEnabled = ($n -gt 0) -and -not $Script:Job
}

function Invoke-AstraProgAction {
    $sel = @($Script:ProgToggles | Where-Object { $_.IsChecked } | ForEach-Object { [string]$_.Tag })
    if ($sel.Count -eq 0) { return }
    switch ($Script:ProgTab) {
        'wu' { Show-AstraDialog -Title "Instalar $($sel.Count) atualização(ões) do Windows?" -OkText 'Instalar' -Glyph 0xE895 -Text 'O Astra liga o serviço do Windows Update, baixa e instala só as escolhidas, e depois deixa o serviço como estava. Pode levar vários minutos e algumas pedem reinício.' -Action @{ Kind = 'wuinstall'; Ids = $sel } }
        'update' { Show-AstraDialog -Title "Atualizar $($sel.Count) programa(s)?" -OkText 'Atualizar' -Glyph 0xE895 -Text 'Vão para a fila de downloads: o winget baixa a versão nova do site oficial (com o SHA-256 conferido) e instala em modo silencioso. Você acompanha o progresso em Baixar programas. Feche os programas que serão atualizados.' -Action @{ Kind = 'queue'; Ids = $sel; Upgrade = $true } }
        'runtimes' { Show-AstraDialog -Title "Instalar $($sel.Count) componente(s)?" -OkText 'Instalar' -Glyph 0xE896 -Text 'O winget baixa cada componente direto da Microsoft (ou do fabricante) e instala em modo silencioso. Pode levar alguns minutos.' -Action @{ Kind = 'winget'; Ids = $sel; Upgrade = $false } }
        'install' { Show-AstraDialog -Title "Instalar $($sel.Count) programa(s)?" -OkText 'Instalar' -Glyph 0xE896 -Text 'Vão para a fila de downloads: o winget baixa cada programa do site oficial (com o SHA-256 conferido) e instala em modo silencioso. Você acompanha o progresso em Baixar programas.' -Action @{ Kind = 'queue'; Ids = $sel; Upgrade = $false } }
        'bloat' { Show-AstraDialog -Title "Remover $($sel.Count) app(s) do Windows?" -OkText 'Remover' -Glyph 0xE74D -Text 'Os apps saem para todos os usuários e os dados locais deles vão para a Lixeira. Se sentir falta, reinstale pela Microsoft Store.' -Action @{ Kind = 'bloat'; Pkgs = $sel } }
    }
}

function Request-AstraUninstall {
    param($Program)
    Show-AstraDialog -Title "Desinstalar $($Program.Name)?" -OkText 'Desinstalar' -Glyph 0xE74D -Text 'O desinstalador do próprio programa vai abrir: siga os passos dele. Quando terminar, o Astra procura pastas, atalhos e registros que ficaram para trás e mostra a lista para você escolher o que apagar.' -Action @{ Kind = 'uninstall'; Program = $Program }
}

function Show-AstraLeftovers {
    param($Program, $Left)
    $items = @()
    foreach ($l in @($Left)) {
        $type = switch ($l.Type) { 'reg' { 'Registro' } 'file' { 'Atalho/arquivo' } default { 'Pasta' } }
        $sub = $type
        if ($l.Size -gt 0) { $sub += '  ·  ' + (Format-AstraSize $l.Size) }
        if ($l.Note) { $sub += '  ·  ' + $l.Note }
        elseif (-not $l.Exact) { $sub += '  ·  confira se é mesmo deste programa' }
        $items += @{ Key = $l.Path; Title = $l.Path; Sub = $sub; Checked = [bool]$l.Exact; Data = $l }
    }
    $Script:LeftoverMap = @{}
    foreach ($l in @($Left)) { $Script:LeftoverMap[$l.Path] = $l }
    Show-AstraPick -Title "Restos de $($Program.Name)" -Sub 'Marcados = nome igual ao do programa. Pastas vão para a Lixeira; chaves de registro são exportadas para um backup .reg antes de apagar.' -Items $items -OkText 'Apagar selecionados' -Danger -OnOk {
        param($Sel)
        $chosen = @($Sel | ForEach-Object { $Script:LeftoverMap[$_] } | Where-Object { $_ })
        if ($chosen.Count -eq 0) { return }
        Start-AstraJob -Code $Script:JobLeftovers -Arguments @(, [object[]]$chosen) -OnComplete {
            param($r)
            if ($r) { Show-AstraDialog -Info -Glyph 0xE73E -OkText 'OK' -Title 'Limpeza concluída' -Text "$($r['Ok']) item(ns) removido(s). Pastas estão na Lixeira e o backup do registro em $($r['Backup'])." }
            Start-AstraProgScan 'installed'
        }
    }
}

# ---------------- Inicialização avançada ----------------
$Script:JobStartup = @'
@{ Items = @(Get-AstraAutoruns); Boot = (Get-AstraBootImpact) }
'@

function Start-AstraStartupLoad {
    $Script:UI['StartupTitle'].Text = 'Lendo tudo o que roda sozinho (pode levar alguns segundos)...'
    Start-AstraJob -Code $Script:JobStartup -OnComplete {
        param($r)
        if ($r) { $Script:StartupLoaded = $true; $Script:AutorunItems = @($r['Items']); $Script:BootImpact = $r['Boot']; Build-AstraStartupChips; Show-AstraStartupList }
    }
}

function Get-AstraAutorunKinds {
    return @(
        @{ Key = ''; Label = 'Tudo'; Glyph = 0xE71D }
        @{ Key = 'program'; Label = 'Programas'; Glyph = 0xE7E8 }
        @{ Key = 'task'; Label = 'Tarefas agendadas'; Glyph = 0xE823 }
        @{ Key = 'service'; Label = 'Serviços'; Glyph = 0xE912 }
        @{ Key = 'driver'; Label = 'Drivers'; Glyph = 0xE964 }
        @{ Key = 'advanced'; Label = 'Avançado'; Glyph = 0xE7BA }
    )
}

function Get-AstraVisibleAutoruns {
    $hide = [bool]$Script:UI['ChkHideMs'].IsChecked
    return @($Script:AutorunItems | Where-Object { -not ($hide -and $_.Microsoft -and -not $_.Suspicious) })
}

function Build-AstraStartupChips {
    $wp = $Script:UI['StartupChips']
    $wp.Children.Clear()
    $Script:StartupChipButtons = @{}
    $vis = Get-AstraVisibleAutoruns
    foreach ($k in (Get-AstraAutorunKinds)) {
        $n = if ($k.Key) { @($vis | Where-Object { $_.Kind -eq $k.Key }).Count } else { $vis.Count }
        if ($k.Key -and $n -eq 0) { continue }
        $b = New-Object System.Windows.Controls.Button
        $b.Content = "$($k.Label)  $n"
        $b.Tag = $k.Key
        $b.Style = $Script:Window.FindResource($(if ($k.Key -eq [string]$Script:StartupKind) { 'ChipOn' } else { 'Chip' }))
        $b.Margin = New-AstraThickness 0 0 8 6
        $b.Add_Click({ param($s, $e) $Script:StartupKind = [string]$s.Tag; Build-AstraStartupChips; Show-AstraStartupList })
        [void]$wp.Children.Add($b)
    }
}

function Show-AstraStartupList {
    $panel = $Script:UI['StartupPanel']
    $panel.Children.Clear()
    $Script:StartupToggles = @()
    $all = Get-AstraVisibleAutoruns
    $items = @($all | Where-Object { -not $Script:StartupKind -or $_.Kind -eq $Script:StartupKind } | Sort-Object { -not $_.Suspicious }, { $_.Kind }, { $_.Name })
    $on = @($all | Where-Object { $_.Enabled -and $_.Kind -in 'program', 'task', 'service' }).Count
    $Script:UI['StartupTitle'].Text = "$on itens ligados rodam sozinhos no seu PC"
    if ($Script:BootImpact -and $Script:BootImpact['Boot']) { $Script:UI['StartupTitle'].Text += "  ·  último boot medido pelo Windows: $('{0:N1}' -f ($Script:BootImpact['Boot'].Ms / 1000)) s" }
    if ($items.Count -eq 0) {
        $row = New-AstraRow
        $row.Child = New-AstraText -Text 'Nada nesta categoria.' -Color '#8A8A93'
        [void]$panel.Children.Add($row)
        return
    }
    $glyphs = @{}
    foreach ($k in (Get-AstraAutorunKinds)) { $glyphs[$k.Key] = $k.Glyph }
    foreach ($it in $items) {
        $tone = if ($it.Suspicious) { 'risk' } else { 'normal' }
        $row = New-AstraRow -Tone $tone
        $row.Padding = New-AstraThickness 16 10 16 10
        $g = New-AstraGrid @('auto', '1', 'auto')
        $ic = New-AstraIconTile -Glyph $glyphs[$it.Kind] -Color $(if ($it.Suspicious) { '#F87171' } else { '#A1A1AA' }) -Size 34
        $ic.Margin = New-AstraThickness 0 0 14 0
        [void]$g.Children.Add($ic)
        $mid = New-Object System.Windows.Controls.StackPanel
        [System.Windows.Controls.Grid]::SetColumn($mid, 1)
        $line = New-Object System.Windows.Controls.WrapPanel
        [void]$line.Children.Add((New-AstraText -Text $it.Name -Size 14 -Bold))
        $tags = @()
        if ($it.Suspicious) { $tags += , @('verificar', '#F87171') }
        if ($it.Path -and -not $it.Exists -and $it.Kind -ne 'advanced') { $tags += , @('arquivo não existe', '#F87171') }
        elseif ($it.Exists -and $it.Signed -eq $false) { $tags += , @('sem assinatura', '#FACC15') }
        if ($it.Microsoft) { $tags += , @('Microsoft', '#71717A') }
        $bi = Get-AstraBootImpactFor $it
        if ($bi -and $bi.Avg -gt 0) { $tags += , @("atrasa o boot ~$('{0:N1}' -f ($bi.Avg / 1000)) s", $(if ($bi.Avg -ge 1000) { '#FACC15' } else { '#A1A1AA' })) }
        if (-not $it.CanToggle) { $tags += , @('somente leitura', '#71717A') }
        foreach ($tg0 in $tags) {
            $bd = New-AstraBadge -Text $tg0[0] -Hex $tg0[1]
            $bd.Margin = New-AstraThickness 8 1 0 0
            [void]$line.Children.Add($bd)
        }
        [void]$mid.Children.Add($line)
        $who = if ($it.Signer) { $it.Signer } elseif ($it.Company) { $it.Company } else { 'Fabricante desconhecido' }
        [void]$mid.Children.Add((New-AstraText -Text "$who  ·  $($it.Location)" -Size 12 -Color '#8A8A93' -Wrap))
        $cmd = New-AstraText -Text $it.Command -Size 11 -Color '#55555C'
        $cmd.TextTrimming = 'CharacterEllipsis'
        $cmd.ToolTip = $it.Command
        [void]$mid.Children.Add($cmd)
        if ($it.Note) { $nt = New-AstraText -Text $it.Note -Size 11 -Color $(if ($it.Suspicious) { '#FCA5A5' } else { '#71717A' }) -Wrap; $nt.Margin = New-AstraThickness 0 3 0 0; [void]$mid.Children.Add($nt) }
        [void]$g.Children.Add($mid)
        if ($it.CanToggle) {
            $tg = New-AstraToggle
            $tg.IsChecked = [bool]$it.Enabled
            $tg.Tag = $it
            $tg.Add_Click({
                param($sender, $e)
                $item = $sender.Tag
                $want = [bool]$sender.IsChecked
                try {
                    [void](Set-AstraAutorunEnabled -Item $item -Enabled $want)
                    $item.Enabled = $want
                    Write-AstraLog ("Inicialização: {0} {1}." -f $item.Name, $(if ($want) { 'religado' } else { 'desligado' })) 'OK'
                } catch {
                    $sender.IsChecked = -not $want
                    Write-AstraLog "Inicialização: não foi possível alterar $($item.Name): $($_.Exception.Message)" 'ERRO'
                    Show-AstraDialog -Info -Glyph 0xE783 -OkText 'OK' -Title 'Não foi possível alterar' -Text $_.Exception.Message
                }
            })
            [System.Windows.Controls.Grid]::SetColumn($tg, 2)
            [void]$g.Children.Add($tg)
            $Script:StartupToggles += $tg
        }
        $row.Child = $g
        [void]$panel.Children.Add($row)
    }
    Start-AstraStagger $panel -Max 10 -StepMs 25 -StartMs 0
}

# ---------------- Teste antes e depois ----------------
$Script:JobBench = @'
Invoke-AstraBenchmark
'@

function Build-AstraBenchCard {
    $card = New-AstraRow -Tone 'improve'
    $card.Padding = New-AstraThickness 20 18 20 18
    $card.Margin = New-AstraThickness 0 0 0 14
    $sp = New-Object System.Windows.Controls.StackPanel
    $hd = New-Object System.Windows.Controls.DockPanel
    $btns = New-Object System.Windows.Controls.StackPanel
    $btns.Orientation = 'Horizontal'
    [System.Windows.Controls.DockPanel]::SetDock($btns, 'Right')
    $b1 = New-Object System.Windows.Controls.Button
    $b1.Style = $Script:Window.FindResource('Ghost'); $b1.Content = 'Recomeçar'
    $b1.Add_Click({ Show-AstraDialog -Title 'Apagar os testes anteriores?' -OkText 'Recomeçar' -Glyph 0xE72C -Text 'O próximo teste vira o novo "Antes".' -Action @{ Kind = 'benchreset' } })
    $b2 = New-Object System.Windows.Controls.Button
    $b2.Style = $Script:Window.FindResource('Primary'); $b2.Content = 'Medir agora'; $b2.Margin = New-AstraThickness 0 0 0 0
    $b2.Add_Click({
        Show-AstraDialog -Title 'Medir o desempenho agora?' -OkText 'Medir' -Glyph 0xE9D9 -Text 'Leva cerca de 20 segundos. Para comparar de forma justa, feche jogos e programas pesados e meça sempre nas mesmas condições (de preferência logo depois de reiniciar).' -Action @{ Kind = 'bench' }
    })
    [void]$btns.Children.Add($b1); [void]$btns.Children.Add($b2)
    $Script:ToolButtons += $b1; $Script:ToolButtons += $b2
    [void]$hd.Children.Add($btns)
    $tx = New-Object System.Windows.Controls.StackPanel
    [void]$tx.Children.Add((New-AstraText -Text 'Teste antes e depois' -Size 16 -Bold))
    $sub = New-AstraText -Text 'Meça agora (Antes), otimize, reinicie e meça de novo (Depois). O Astra compara os números.' -Size 12 -Color '#9AA6C0' -Wrap
    $sub.Margin = New-AstraThickness 0 4 16 0
    [void]$tx.Children.Add($sub)
    [void]$hd.Children.Add($tx)
    [void]$sp.Children.Add($hd)
    $tbl = New-Object System.Windows.Controls.StackPanel
    $tbl.Margin = New-AstraThickness 0 14 0 0
    $Script:BenchTable = $tbl
    [void]$sp.Children.Add($tbl)
    $card.Child = $sp
    Update-AstraBenchTable @(Get-AstraBenchHistory)
    return $card
}

function Format-AstraBenchValue {
    param($V, [string]$Unit)
    if ($null -eq $V) { return 'n/d' }
    $s = if ([double]$V -ge 100) { '{0:N0}' -f [double]$V } else { '{0:N1}' -f [double]$V }
    if ($Unit) { return "$s $Unit" }
    return $s
}

function Update-AstraBenchTable {
    param($History)
    $tbl = $Script:BenchTable
    if (-not $tbl) { return }
    $tbl.Children.Clear()
    $h = @($History | Where-Object { $_ })
    if ($h.Count -eq 0) {
        [void]$tbl.Children.Add((New-AstraText -Text 'Nenhum teste ainda.' -Size 12 -Color '#71717A'))
        return
    }
    $first = $h[0]; $last = $h[$h.Count - 1]
    $two = $h.Count -gt 1
    $cols = if ($two) { @('2', '1', '1', '1') } else { @('2', '1') }
    $hdr = New-AstraGrid $cols
    $labels = if ($two) { @('', "Antes ($(([datetime]$first.time).ToString('dd/MM HH:mm')))", "Agora ($(([datetime]$last.time).ToString('dd/MM HH:mm')))", 'Diferença') } else { @('', "Antes ($(([datetime]$first.time).ToString('dd/MM HH:mm')))") }
    for ($i = 0; $i -lt $labels.Count; $i++) {
        $t = New-AstraText -Text $labels[$i] -Size 10 -Bold -Color '#6B7FA8'
        [System.Windows.Controls.Grid]::SetColumn($t, $i)
        [void]$hdr.Children.Add($t)
    }
    $hdr.Margin = New-AstraThickness 0 0 0 6
    [void]$tbl.Children.Add($hdr)
    foreach ($m in (Get-AstraBenchMetrics)) {
        $a = $first.m.($m.Key); $b = $last.m.($m.Key)
        $row = New-AstraGrid $cols
        $row.Margin = New-AstraThickness 0 3 0 3
        $c0 = New-AstraText -Text $m.Label -Size 12 -Color '#D4D4D8'
        [void]$row.Children.Add($c0)
        $c1 = New-AstraText -Text (Format-AstraBenchValue $a $m.Unit) -Size 12 -Color '#A1A1AA'
        [System.Windows.Controls.Grid]::SetColumn($c1, 1); [void]$row.Children.Add($c1)
        if ($two) {
            $c2 = New-AstraText -Text (Format-AstraBenchValue $b $m.Unit) -Size 12 -Bold
            [System.Windows.Controls.Grid]::SetColumn($c2, 2); [void]$row.Children.Add($c2)
            $dtxt = '—'; $dcol = '#71717A'
            if ($null -ne $a -and $null -ne $b -and [double]$a -ne 0) {
                $pct = 100 * ([double]$b - [double]$a) / [double]$a
                $better = if ($m.Lower) { $pct -lt 0 } else { $pct -gt 0 }
                if ([math]::Abs($pct) -lt 2) { $dtxt = 'igual'; $dcol = '#71717A' }
                else {
                    $dtxt = ('{0}{1:N0}%' -f $(if ($pct -gt 0) { '+' } else { '' }), $pct) + $(if ($better) { '  melhor' } else { '  pior' })
                    $dcol = if ($better) { '#4ADE80' } else { '#F87171' }
                }
            }
            $c3 = New-AstraText -Text $dtxt -Size 12 -Bold -Color $dcol
            [System.Windows.Controls.Grid]::SetColumn($c3, 3); [void]$row.Children.Add($c3)
        }
        [void]$tbl.Children.Add($row)
    }
    if (-not $two) {
        $n = New-AstraText -Text 'Agora otimize, reinicie o PC e clique em Medir agora de novo para ver a comparação.' -Size 12 -Color '#9AA6C0' -Wrap
        $n.Margin = New-AstraThickness 0 10 0 0
        [void]$tbl.Children.Add($n)
    }
}

# ---------------- Temperaturas ----------------
function Update-AstraTemps {
    $t = $Script:Sync.Temps
    if (-not $t) { return }
    $fmt = { param($v) if ($null -eq $v) { '--' } else { "$v°" } }
    $col = { param($v) if ($null -eq $v) { '#ECECEE' } elseif ($v -ge 85) { '#F87171' } elseif ($v -ge 75) { '#FACC15' } else { '#ECECEE' } }
    $Script:UI['TempGpuText'].Text = & $fmt $t.Gpu
    $Script:UI['TempGpuText'].Foreground = New-AstraBrush (& $col $t.Gpu)
    $Script:UI['TempCpuText'].Text = & $fmt $t.Cpu
    $Script:UI['TempCpuText'].Foreground = New-AstraBrush (& $col $t.Cpu)
    $notes = @()
    if ($null -ne $t.GpuLoad) { $notes += "GPU em $($t.GpuLoad)% de uso" }
    if (-not $t.HasSmi) { $notes += 'GPU: leitura direta só em placas NVIDIA' }
    if ($null -eq $t.Cpu) { $notes += 'CPU: a placa-mãe não informa a temperatura ao Windows; para ver, instale o HWiNFO na aba Programas' }
    $Script:UI['TempSub'].Text = ($notes -join '. ')
    if ($null -ne $t.Gpu -or $null -ne $t.Cpu) {
        $parts = @()
        if ($null -ne $t.Gpu) { $parts += "GPU $($t.Gpu)°C" }
        if ($null -ne $t.Cpu) { $parts += "CPU $($t.Cpu)°C" }
        $Script:UI['LiveTemp'].Text = $parts -join ' · '
        $Script:UI['LiveTemp'].Visibility = 'Visible'
        $Script:UI['LiveTempSep'].Visibility = 'Visible'
    }
}

# ---------------- Tela de carregamento ----------------
$Script:JobBoot = @'
Write-AstraLog 'Inicialização: lendo informações do sistema...'
$sys = Get-AstraSystemInfo
$stats = Get-AstraStats
$diag = Invoke-AstraDiagnostics -Tweaks $AstraTweaks
@{ Sys = $sys; Stats = $stats; Diag = $diag }
'@

function Get-AstraSplashSteps {
    return @(
        @{ Key = 'informações do sistema'; Label = 'Lendo informações do sistema' }
        @{ Key = 'lendo status'; Label = 'Conferindo otimizações já ativas' }
        @{ Key = 'analisando hardware'; Label = 'Identificando hardware (disco, RAM, GPU)' }
        @{ Key = 'medindo arquivos'; Label = 'Medindo arquivos temporários' }
        @{ Key = 'programas de inicialização'; Label = 'Verificando programas de inicialização' }
        @{ Key = 'saúde do sistema'; Label = 'Checando atualizações, travamentos e antivírus' }
        @{ Key = 'configurações prejudiciais'; Label = 'Procurando configurações prejudiciais' }
    )
}

function Initialize-AstraSplash {
    $Script:SplashSteps = Get-AstraSplashSteps
    $Script:SplashRows = @()
    $Script:SplashIndex = -1
    $panel = $Script:UI['SplashSteps']
    $panel.Children.Clear()
    foreach ($s in $Script:SplashSteps) {
        $row = New-Object System.Windows.Controls.DockPanel
        $row.Margin = New-AstraThickness 0 4 0 4
        $ic = New-AstraText -Text ([string][char]0xE91F) -Size 10 -Color '#3A3A3F'
        $ic.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
        $ic.Width = 22
        $ic.VerticalAlignment = 'Center'
        [void]$row.Children.Add($ic)
        $tx = New-AstraText -Text $s.Label -Size 13 -Color '#55555C'
        [void]$row.Children.Add($tx)
        [void]$panel.Children.Add($row)
        $Script:SplashRows += @{ Icon = $ic; Text = $tx }
    }
    $anim = New-Object System.Windows.Media.Animation.DoubleAnimation(0, 360, (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(1100))))
    $anim.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
    $rot = $Script:UI['SplashSpinner'].RenderTransform
    $rot.BeginAnimation([System.Windows.Media.RotateTransform]::AngleProperty, $anim)
}

function Set-AstraSplashStep {
    param([int]$Index)
    if ($Index -le $Script:SplashIndex) { return }
    for ($i = 0; $i -lt $Script:SplashRows.Count; $i++) {
        $r = $Script:SplashRows[$i]
        if ($i -lt $Index) {
            $r.Icon.Text = [string][char]0xE73E; $r.Icon.Foreground = New-AstraBrush '#4ADE80'
            $r.Text.Foreground = New-AstraBrush '#8A8A93'
        } elseif ($i -eq $Index) {
            $r.Icon.Text = [string][char]0xE91F; $r.Icon.Foreground = New-AstraBrush '#F4F4F5'
            $r.Text.Foreground = New-AstraBrush '#ECECEE'
        }
    }
    $Script:SplashIndex = $Index
    $pct = [int](100 * $Index / $Script:SplashRows.Count)
    Set-AstraBarValue $Script:UI['SplashBar'] ([math]::Max(3, $pct)) 450
    $Script:UI['SplashPct'].Text = "$pct%"
    $Script:UI['SplashStep'].Text = $Script:SplashSteps[$Index].Label + '...'
}

function Update-AstraSplashFromLog {
    param([string]$Line)
    if ($Script:UI['SplashOverlay'].Visibility -ne 'Visible') { return }
    $l = $Line.ToLowerInvariant()
    for ($i = 0; $i -lt $Script:SplashSteps.Count; $i++) {
        if ($l.Contains($Script:SplashSteps[$i].Key)) { Set-AstraSplashStep $i; return }
    }
}

function Close-AstraSplash {
    foreach ($r in $Script:SplashRows) { $r.Icon.Text = [string][char]0xE73E; $r.Icon.Foreground = New-AstraBrush '#4ADE80'; $r.Text.Foreground = New-AstraBrush '#8A8A93' }
    Set-AstraBarValue $Script:UI['SplashBar'] 100 350
    $Script:UI['SplashPct'].Text = '100%'
    $Script:UI['SplashStep'].Text = 'Tudo pronto!'
    $fade = New-Object System.Windows.Media.Animation.DoubleAnimation(1, 0, (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(450))))
    $fade.BeginTime = [TimeSpan]::FromMilliseconds(500)
    $fade.Add_Completed({
        $Script:UI['SplashOverlay'].Visibility = 'Collapsed'
        $Script:UI['SplashSpinner'].RenderTransform.BeginAnimation([System.Windows.Media.RotateTransform]::AngleProperty, $null)
    })
    $Script:UI['SplashOverlay'].BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fade)
}

function Start-AstraBoot {
    Initialize-AstraSplash
    Set-AstraSplashStep 0
    Start-AstraJob -Code $Script:JobBoot -OnComplete {
        param($r)
        if ($r) {
            $sys = $r['Sys']
            $Script:UI['InfoOs'].Text = $sys['Os']
            $Script:UI['InfoCpu'].Text = $sys['Cpu']
            $Script:UI['InfoGpu'].Text = $sys['Gpu']
            $Script:UI['InfoRam'].Text = "$($sys['RamGb']) GB"
            $Script:UI['CpuSub'].Text = $sys['Cpu']
            $Script:UI['PlanText'].Text = $sys['Plan']
            Update-AstraStatsView $r['Stats']
            if ($r['Diag']) { Show-AstraDiagResult $r['Diag'] }
        }
        Close-AstraSplash
        Start-AstraBadgeScan
    }
}

# ---------------- Janela ----------------
function Start-AstraGui {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
    try { Initialize-AstraNative } catch { Write-AstraLog "Monitor ao vivo indisponível: $($_.Exception.Message)" 'AVISO' }
    $Script:HasNative = [bool]('AstraNative' -as [type])

    [xml]$xml = $AstraXaml
    $Script:Window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xml))
    $Script:UI = @{}
    foreach ($node in $xml.SelectNodes('//*[@Name]')) { $Script:UI[$node.Name] = $Script:Window.FindName($node.Name) }
    $Script:UndoButtons = @()
    $Script:Job = $null
    $Script:ActiveCategory = ''
    $Script:TweakSort = 'cat'
    $Script:Density = 'normal'
    $Script:LastStatus = $null
    $Script:SuppressToggle = $false
    $Script:CpuHist = New-Object System.Collections.Generic.List[double]
    $Script:RamHist = New-Object System.Collections.Generic.List[double]
    $Script:LiveTick = 0
    $Script:DiagRan = $false
    $Script:DiagStale = $false
    $Script:DiagChecks = @{}
    $Script:DiagButtons = @()
    $Script:StartupLoaded = $false
    $Script:StartupToggles = @()
    $Script:ToolButtons = @()
    $Script:Pending = @{}
    $Script:AppliedIds = @()
    $Script:CurrentPage = ''
    $Script:LastScore = $null
    $Script:CountUps = @{}
    $Script:RestorePref = $false
    $Script:ProgData = @{ update = $null; bloat = $null; installed = $null; runtimes = $null; drivers = $null; wu = $null; search = @() }
    $Script:ProgTab = 'update'
    $Script:ProgInit = $false
    $Script:ProgToggles = @()
    $Script:ProgButtons = @()
    $Script:AutorunItems = @()
    $Script:StartupKind = ''
    $Script:PickToggles = @()
    $Script:Sync.Stop = $false
    $cfg = Get-AstraUiSettings
    if ($cfg -and $cfg.PSObject.Properties['restorePoint']) { $Script:RestorePref = [bool]$cfg.restorePoint }
    $Script:UI['VersionText'].Text = "Versão $AstraVersion  ·  MIT"

    # Maximizar sem cobrir a barra de tarefas
    $Script:Window.MaxHeight = [System.Windows.SystemParameters]::WorkArea.Height + 14

    Build-AstraCategoryChips
    Build-AstraTweakList
    Build-AstraCleanList
    Build-AstraHistory
    Build-AstraTools
    Build-AstraProgTabs
    Initialize-AstraV10
    Initialize-AstraV11
    Initialize-AstraV12
    Initialize-AstraV15
    Initialize-AstraV16
    Initialize-AstraFixs
    Initialize-AstraSearch

    # Janela
    $Script:UI['BtnMin'].Add_Click({ $Script:Window.WindowState = 'Minimized' })
    $Script:UI['BtnMax'].Add_Click({
        $Script:Window.WindowState = if ($Script:Window.WindowState -eq 'Maximized') { 'Normal' } else { 'Maximized' }
    })
    $Script:UI['BtnClose'].Add_Click({ $Script:Window.Close() })
    $Script:Window.Add_StateChanged({
        $max = $Script:Window.WindowState -eq 'Maximized'
        $Script:UI['RootBorder'].BorderThickness = if ($max) { New-AstraThickness 7 7 7 7 } else { New-AstraThickness 1 1 1 1 }
        $Script:UI['RootBorder'].BorderBrush = New-AstraBrush $(if ($max) { '#0B0B0C' } else { '#202023' })
        $Script:UI['BtnMax'].Content = [string][char]$(if ($max) { 0xE923 } else { 0xE922 })
    })

    # Navegação
    $Script:UI['NavDashboard'].Add_Checked({ Show-AstraPage 'Dashboard' })
    $Script:UI['NavDiag'].Add_Checked({ Show-AstraPage 'Diag' })
    $Script:UI['NavTweaks'].Add_Checked({ Show-AstraPage 'Tweaks' })
    $Script:UI['NavClean'].Add_Checked({ Show-AstraPage 'Clean' })
    $Script:UI['NavStartup'].Add_Checked({ Show-AstraPage 'Startup' })
    $Script:UI['NavTools'].Add_Checked({ Show-AstraPage 'Tools' })
    $Script:UI['NavRisk'].Add_Checked({ Show-AstraPage 'Risk' })
    $Script:UI['NavPrograms'].Add_Checked({ Show-AstraPage 'Programs' })
    $Script:UI['BtnProgAction'].Add_Click({ Invoke-AstraProgAction })
    $Script:UI['ProgSearch'].Add_TextChanged({
        $Script:UI['ProgSearchHint'].Visibility = if ($Script:UI['ProgSearch'].Text) { 'Collapsed' } else { 'Visible' }
        if ($Script:ProgTab -eq 'installed') { Show-AstraProgList }
    })
    $Script:UI['ProgSearch'].Add_KeyDown({
        param($s, $e)
        if ($e.Key -ne 'Return' -or $Script:ProgTab -ne 'install' -or $Script:Job) { return }
        $q = $Script:UI['ProgSearch'].Text.Trim()
        if (-not $q) { return }
        Start-AstraJob -Code $Script:JobWingetSearch -Arguments @(, $q) -OnComplete {
            param($r)
            $Script:ProgData['search'] = if ($r) { @($r['Items']) } else { @() }
            if (@($Script:ProgData['search']).Count -eq 0) { Write-AstraLog 'Busca no winget: nada encontrado.' 'AVISO' }
            if ($Script:ProgTab -eq 'install') { Show-AstraProgList }
        }
    })
    $Script:UI['ChkHideMs'].Add_Click({ if ($Script:StartupLoaded) { Build-AstraStartupChips; Show-AstraStartupList } })
    $Script:UI['PickCancel'].Add_Click({ Close-AstraPick })
    $Script:UI['PickAll'].Add_Click({
        $on = @($Script:PickToggles | Where-Object { -not $_.IsChecked }).Count -gt 0
        foreach ($t in $Script:PickToggles) { $t.IsChecked = $on }
    })
    $Script:UI['PickOk'].Add_Click({
        $sel = @($Script:PickToggles | Where-Object { $_.IsChecked } | ForEach-Object { $_.Tag })
        Close-AstraPick
        $cb = $Script:PickOnOk
        $Script:PickOnOk = $null
        if ($cb) { & $cb $sel }
    })
    $Script:UI['BtnExportCfg'].Add_Click({ Export-AstraConfig })
    $Script:UI['BtnImportCfg'].Add_Click({ Import-AstraConfig })
    $Script:UI['LivePill'].Add_MouseLeftButtonUp({ Show-AstraPage 'Dashboard' })
    $Script:UI['BtnStartupRefresh'].Add_Click({ Start-AstraStartupLoad })
    $Script:UI['NavHistory'].Add_Checked({ Show-AstraPage 'History' })

    # Diálogo
    $Script:UI['DialogOk'].Add_Click({
        $Script:UI['DialogOverlay'].Visibility = 'Collapsed'
        $a = $Script:DialogAction
        $Script:DialogAction = $null
        if ($a -and $Script:UI['DialogRestoreBox'].Visibility -eq 'Visible') {
            $a.RestorePoint = [bool]$Script:UI['DialogRestore'].IsChecked
            if ($Script:RestorePref -ne $a.RestorePoint) { $Script:RestorePref = $a.RestorePoint; Save-AstraUiSettings }
        }
        if ($a) { Invoke-AstraDialogAction $a }
    })
    $Script:UI['DialogCancel'].Add_Click({
        $Script:UI['DialogOverlay'].Visibility = 'Collapsed'
        $Script:DialogAction = $null
    })

    # Log
    $Script:UI['BtnLog'].Add_Click({
        $d = $Script:UI['LogDrawer']
        $d.Visibility = if ($d.Visibility -eq 'Visible') { 'Collapsed' } else { 'Visible' }
    })
    $Script:UI['BtnLogClose'].Add_Click({ $Script:UI['LogDrawer'].Visibility = 'Collapsed' })

    # Painel
    $Script:UI['BtnQuickOptimize'].Add_Click({
        $st = $Script:LastStatus
        $ids = @($Script:Tweaks | Where-Object { (@($_.presets) -contains 'recomendado') -and -not ($st -and $st[$_.id]) } | ForEach-Object { $_.id })
        if ($ids.Count -eq 0) {
            Show-AstraDialog -Info -Glyph 0xE73E -OkText 'Ótimo' -Title 'Tudo em ordem' -Text 'Todas as otimizações recomendadas já estão ativas. Veja a aba Otimizações para ajustes extras, como o perfil Gamer.'
            return
        }
        $rp = [bool]$Script:RestorePref
        $extra = ''
        Show-AstraDialog -Title "Aplicar $($ids.Count) otimizações recomendadas?" -OkText 'Otimizar' -Text ("O estado atual de cada item será salvo para você poder desfazer depois." + $extra) -Action @{ Kind = 'apply'; Ids = $ids; RestorePoint = $rp }
    })
    $Script:UI['BtnQuickClean'].Add_Click({ Show-AstraPage 'Diag'; if ($Script:DiagRan) { Start-AstraDiag } })
    $Script:UI['BtnDiagRun'].Add_Click({ Start-AstraDiag })
    $Script:UI['BtnDiagApply'].Add_Click({
        $ids = @($Script:DiagChecks.Keys | Where-Object { $Script:DiagChecks[$_].IsChecked })
        if ($ids.Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE946 -OkText 'OK' -Title 'Nada selecionado' -Text 'Marque as recomendações que você quer aplicar.'; return }
        $rp = [bool]$Script:RestorePref
        $extra = ''
        Show-AstraDialog -Title "Corrigir $($ids.Count) item(ns)?" -OkText 'Corrigir' -Text ('O estado atual de cada item será salvo para você poder desfazer depois.' + $extra) -Action @{ Kind = 'apply'; Ids = $ids; RestorePoint = $rp }
    })
    $Script:UI['TogglePower'].Add_Click({
        if ($Script:SuppressToggle) { return }
        if ($Script:UI['TogglePower'].IsChecked) { Invoke-AstraDialogAction @{ Kind = 'apply'; Ids = @('power-ultimate'); RestorePoint = $false } }
        else { Invoke-AstraDialogAction @{ Kind = 'undo'; Ids = @('power-ultimate') } }
    })

    # Otimizações
    $Script:UI['SearchBox'].Add_TextChanged({
        $Script:UI['SearchHint'].Visibility = if ($Script:UI['SearchBox'].Text) { 'Collapsed' } else { 'Visible' }
        Update-AstraTweakLayout
    })
    $Script:UI['BtnPresetRec'].Add_Click({ Set-AstraPreset 'recomendado' })
    $Script:UI['BtnPresetGamer'].Add_Click({ Set-AstraPreset 'gamer' })
    $Script:UI['BtnSortDefault'].Add_Click({ Set-AstraTweakSort 'cat' })
    $Script:UI['BtnSortPerf'].Add_Click({ Set-AstraTweakSort 'perf' })
    $Script:UI['BtnDensity'].Add_Click({ Set-AstraDensity $(if ($Script:Density -eq 'compact') { 'normal' } else { 'compact' }) })
    $Script:UI['BtnApply'].Add_Click({ Invoke-AstraApplyPending })
    $Script:UI['BtnRiskApply'].Add_Click({ Invoke-AstraApplyPending })
    $Script:UI['BtnDiscard'].Add_Click({ Clear-AstraPending })
    $Script:UI['BtnRiskDiscard'].Add_Click({ Clear-AstraPending })

    # Limpeza
    $Script:UI['BtnScan'].Add_Click({ Start-AstraScan })
    $Script:UI['BtnClean'].Add_Click({
        $ids = @($Script:CleanItems.Keys | Where-Object { $Script:CleanItems[$_].Check.IsChecked })
        if ($ids.Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE946 -OkText 'OK' -Title 'Nada selecionado' -Text 'Selecione ao menos um item para limpar.'; return }
        Show-AstraDialog -Title "Limpar $($ids.Count) item(ns)?" -OkText 'Limpar' -Glyph 0xE74D -Text 'Os arquivos serão apagados e isso não pode ser desfeito. Arquivos em uso são ignorados.' -Action @{ Kind = 'clean'; Ids = $ids }
    })

    # Histórico
    $Script:UI['BtnUndoAll'].Add_Click({
        $ids = @((Get-AstraState).applied | ForEach-Object { $_.id })
        if ($ids.Count -eq 0) { Show-AstraDialog -Info -Glyph 0xE946 -OkText 'OK' -Title 'Nada para desfazer' -Text 'O Astra ainda não aplicou nenhuma otimização.'; return }
        Show-AstraDialog -Title "Desfazer todas as $($ids.Count) otimizações?" -OkText 'Desfazer tudo' -Glyph 0xE7A7 -Text 'Tudo o que o Astra mudou volta ao estado anterior do seu PC.' -Action @{ Kind = 'undo'; Ids = $ids }
    })
    $Script:UI['BtnOpenData'].Add_Click({ Start-Process explorer.exe (Get-AstraDataPath) })
    $Script:UI['BtnRestoreUI'].Add_Click({ Start-Process rstrui.exe })

    $Script:Window.Add_Closing({
        param($s, $e)
        $dlActive = 0
        if ($Script:Sync.DlItems) { $dlActive = @($Script:Sync.DlItems | Where-Object { $_.State -in 'baixando', 'verificando', 'instalando' }).Count }
        if ($dlActive -gt 0 -and -not $Script:CloseAnyway) {
            $Script:CloseAnyway = $true
            Show-AstraDialog -Info -Glyph 0xE7BA -OkText 'OK' -Title 'Downloads em andamento' -Text 'Ainda tem download ou instalação rodando. Espere terminar (veja em Baixar programas) ou feche de novo para cancelar.'
            $e.Cancel = $true
            return
        }
        if ($Script:Job -and $Script:UI['SplashOverlay'].Visibility -ne 'Visible') {
            Show-AstraDialog -Info -Glyph 0xE7BA -OkText 'OK' -Title 'Aguarde terminar' -Text 'Há uma tarefa em andamento. Feche depois que ela terminar, para não deixar alterações pela metade.'
            $e.Cancel = $true
        }
    })

    $Script:Timer = New-Object System.Windows.Threading.DispatcherTimer
    $Script:Timer.Interval = [TimeSpan]::FromMilliseconds(200)
    $Script:Timer.Add_Tick({ Invoke-AstraUiTick; Invoke-AstraV10Tick; Update-AstraProcView })
    $Script:Timer.Start()

    if ($Script:HasNative) { [void][AstraNative]::CpuPercent() }
    $Script:LiveTimer = New-Object System.Windows.Threading.DispatcherTimer
    $Script:LiveTimer.Interval = [TimeSpan]::FromMilliseconds(1000)
    $Script:LiveTimer.Add_Tick({ Update-AstraLiveStats; Update-AstraTemps })
    $Script:LiveTimer.Start()
    $Script:Window.Add_ContentRendered({ Update-AstraLiveStats })
    $Script:Window.Add_Loaded({ Show-AstraPage 'Dashboard' })

    $Script:UI['BtnSplashClose'].Add_Click({ $Script:Window.Close() })

    Write-AstraLog "Astra Cleaner Optimizations v$AstraVersion iniciado. Dados em $(Get-AstraDataPath)"
    Start-AstraBoot

    Start-AstraTempMonitor
    [void]$Script:Window.ShowDialog()
    Stop-AstraTempMonitor
    Stop-AstraDownloadWorker
    Stop-AstraProcMonitor
    $Script:Timer.Stop()
    $Script:LiveTimer.Stop()
}
