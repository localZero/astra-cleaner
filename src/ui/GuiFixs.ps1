# Astra Cleaner Optimizations - tela FIXS (v1.8): consertos prontos para jogos. Primeiro: Minecraft Bedrock

$Script:JobBedrockCheck = @'
Get-AstraBedrockState
'@
$Script:JobBedrockFix = @'
param($Ids, $Rp)
Invoke-AstraBedrockFix -Ids $Ids -RestorePoint:$Rp
'@

function Start-AstraBedrockCheck {
    if ($Script:Job) { return }
    $Script:FixsLoading = $true
    $p = $Script:UI['FixsPanel']; $p.Children.Clear()
    Add-AstraPanelNote $p 'Verificando apps da Microsoft, componentes, serviços e bloqueios que o Minecraft Bedrock precisa... (leva uns 10 segundos)'
    Start-AstraJob -Code $Script:JobBedrockCheck -OnComplete { param($r) $Script:FixsLoading = $false; $Script:FixsData = $r; Show-AstraFixs }
}

function Start-AstraBedrockFix {
    param([string[]]$Ids, [string]$Title, [bool]$RestorePoint = $false)
    if ($Script:Job) { return }
    $Script:DiagStale = $true
    $p = $Script:UI['FixsPanel']; $p.Children.Clear()
    Add-AstraPanelNote $p "$Title... Acompanhe em Atividade (embaixo). Instalar apps da Store pode levar alguns minutos."
    Start-AstraJob -Code $Script:JobBedrockFix -Arguments @([string[]]$Ids, [bool]$RestorePoint) -OnComplete {
        param($r)
        if ($r -and $r['State']) { $Script:FixsData = $r['State'] }
        Build-AstraHistory
        Show-AstraFixs
        if (-not $r) { return }
        $txt = ''
        if (@($r['Done']).Count) { $txt += "Feito: $(@($r['Done']) -join ', '). " }
        if (@($r['Fail']).Count) { $txt += "Não deu certo: $(@($r['Fail']) -join ', ') (detalhes em Atividade). " }
        if (@($r['Notes']).Count) { $txt += (@($r['Notes']) -join ' ') + ' ' }
        if (-not $txt) { $txt = 'Nada precisou ser mudado.' }
        $txt += 'Reinicie o PC antes de abrir o Minecraft.'
        Show-AstraDialog -Info -Glyph $(if (@($r['Fail']).Count) { 0xE7BA } else { 0xE73E }) -OkText 'Entendi' -Title $(if (@($r['Fail']).Count) { 'Consertei quase tudo' } else { 'Pronto' }) -Text $txt
    }
}

function New-AstraFixButton {
    param([string]$Text, [string[]]$Ids, [string]$Title, [string]$Confirm, [string]$Style = 'Ghost')
    return (New-AstraDlButton $Text $Style @{ Ids = $Ids; Title = $Title; Confirm = $Confirm } {
            param($s, $e)
            $x = $s.Tag
            Show-AstraDialog -Title "$($x.Title)?" -OkText 'Consertar' -Glyph 0xE90F -Text $x.Confirm -Action @{ Kind = 'custom'; X = $x; Run = { param($a) Start-AstraBedrockFix -Ids $a.X.Ids -Title $a.X.Title } }
        })
}

function Show-AstraFixs {
    $p = $Script:UI['FixsPanel']
    $p.Children.Clear()
    $d = $Script:FixsData
    if (-not $d) { Add-AstraPanelNote $p 'Não consegui verificar. Veja Atividade.'; return }
    $items = @($d['Items'])

    $intro = New-AstraText -Text 'Consertos prontos para jogos que dependem de peças do Windows. O Astra verifica cada peça, mostra o que está faltando ou desligado e conserta com 1 clique. Nada aqui deixa o PC mais lento ou menos seguro.' -Size 12.5 -Color '#A1A1AA' -Wrap
    $intro.Margin = New-AstraThickness 2 0 0 14
    [void]$p.Children.Add($intro)

    # Cartão principal: consertar tudo
    $fixIds = @($items | Where-Object { $_.Fix -and $_.Level -in 'bad', 'warn' } | ForEach-Object { $_.Id })
    $nBad = @($items | Where-Object { $_.Level -eq 'bad' }).Count
    $card = New-Object System.Windows.Controls.Border
    $card.CornerRadius = New-Object System.Windows.CornerRadius(16)
    $card.Background = New-AstraBrush $(if ($fixIds.Count) { '#0F1A12' } else { '#101014' })
    $card.BorderBrush = New-AstraBrush $(if ($fixIds.Count) { '#166534' } else { '#27272A' })
    $card.BorderThickness = New-AstraThickness 1 1 1 1
    $card.Padding = New-AstraThickness 20 16 20 16
    $card.Margin = New-AstraThickness 0 0 0 6
    $g = New-AstraGrid @('auto', '1', 'auto')
    $ic = New-AstraIconTile -Glyph 0xE7FC -Color $(if ($nBad) { '#F87171' } elseif ($fixIds.Count) { '#FACC15' } else { '#4ADE80' })
    $ic.VerticalAlignment = 'Top'
    [void]$g.Children.Add($ic)
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Margin = New-AstraThickness 16 0 16 0
    $sp.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($sp, 1)
    [void]$sp.Children.Add((New-AstraText -Text 'Minecraft Bedrock (Minecraft for Windows)' -Size 16 -Bold -Color $(if ($fixIds.Count) { '#BBF7D0' } else { '#E4E4E7' })))
    $t = if ($fixIds.Count) { "Encontrei $($fixIds.Count) item(ns) para consertar$(if ($nBad) { " ($nBad que impedem o jogo de instalar, abrir ou entrar na conta)" }). O botão conserta tudo de uma vez, com ponto de restauração antes." } else { 'Tudo o que o Minecraft Bedrock precisa está instalado e ligado. Se ainda der erro, use as ferramentas no fim da página.' }
    $dt = New-AstraText -Text $t -Size 12 -Color '#A1A1AA' -Wrap
    $dt.Margin = New-AstraThickness 0 4 0 0
    [void]$sp.Children.Add($dt)
    [void]$g.Children.Add($sp)
    $bs = New-Object System.Windows.Controls.StackPanel
    $bs.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($bs, 2)
    if ($fixIds.Count) {
        $b = New-AstraDlButton 'Consertar tudo' 'Primary' $fixIds {
            param($s, $e)
            $ids = @($s.Tag)
            Show-AstraDialog -Title 'Consertar o Minecraft Bedrock?' -OkText 'Consertar tudo' -Glyph 0xE7FC -Text "Vou criar um ponto de restauração e consertar $($ids.Count) item(ns): ligar os serviços necessários, tirar bloqueios (com backup), instalar o que estiver faltando e registrar de novo os apps danificados. Apps da Store são instalados pelo winget; se algum não der, a página dele abre na Store. Leva de 2 a 10 minutos." -Action @{ Kind = 'custom'; Ids = $ids; Run = { param($a) Start-AstraBedrockFix -Ids $a.Ids -Title 'Consertando o Minecraft Bedrock' -RestorePoint $true } }
        }
        $b.Margin = New-AstraThickness 0 3 0 3
        [void]$bs.Children.Add($b)
    }
    $bA = New-AstraDlButton 'Abrir o Minecraft' $(if ($fixIds.Count) { 'Ghost' } else { 'Primary' }) $null { try { Start-Process 'minecraft:' } catch { Show-AstraDialog -Info -Glyph 0xE7BA -OkText 'OK' -Title 'Não abriu' -Text 'O Minecraft não está instalado ou não está registrado. Instale pela Microsoft Store.' } }
    $bA.Margin = New-AstraThickness 0 3 0 3
    [void]$bs.Children.Add($bA)
    [void]$g.Children.Add($bs)
    $card.Child = $g
    [void]$p.Children.Add($card)

    # Itens por grupo
    foreach ($grp in 'Jogo', 'Apps da Microsoft', 'Componentes', 'Serviços do Windows', 'Bloqueios') {
        $list = @($items | Where-Object { $_.Group -eq $grp })
        if (-not $list.Count) { continue }
        Add-AstraPanelHeader $p $grp
        foreach ($it in ($list | Sort-Object @{ Expression = { switch ($_.Level) { 'bad' { 0 } 'warn' { 1 } 'info' { 2 } default { 3 } } } })) {
            $btns = @()
            if ($it.Fix -and $it.Level -ne 'ok') { $btns += New-AstraFixButton -Text 'Consertar' -Ids @($it.Id) -Title "Consertar: $($it.Title)" -Confirm "$($it.Detail)" -Style $(if ($it.Level -eq 'bad') { 'Primary' } else { 'Ghost' }) }
            if ($it.Store) { $btns += New-AstraDlButton 'Abrir na Store' 'Ghost' $it.Store { param($s, $e) Start-Process "ms-windows-store://pdp/?productid=$($s.Tag)" } }
            [void]$p.Children.Add((New-AstraCheckRow -Level $it.Level -Title $it.Title -Detail $it.Detail -Buttons $btns))
        }
    }

    # Ferramentas
    Add-AstraPanelHeader $p 'Se ainda não funcionar'
    $tools = @(
        @{ T = 'Fazer backup dos mundos'; S = 'Copia mundos, packs e configurações (versão nova e a antiga UWP) para Documentos\Astra - Backup Minecraft. Faça antes de reinstalar o jogo.'; G = 0xE8C8; Id = 'tool:backup'; C = 'Copia as pastas do Minecraft Bedrock para Documentos\Astra - Backup Minecraft. Nada é apagado.' }
        @{ T = 'Limpar o cache da Microsoft Store'; S = 'O wsreset da Microsoft. Resolve download parado, "Tente novamente" e erros 0x80... na Store.'; G = 0xE719; Id = 'tool:wsreset'; C = 'Roda o wsreset (limpa o cache da Store). A Store pode abrir sozinha no final; é normal.' }
        @{ T = 'Registrar de novo os apps da Xbox e da Store'; S = 'Conserta Store, Xbox Identity Provider e Launcher que abrem e fecham ou não aceitam login.'; G = 0xE72C; Id = 'tool:reregister'; C = 'Registra de novo os apps da Store e da Xbox instalados. Não apaga dados nem desinstala nada.' }
        @{ T = 'Reparar o Gaming Services (ferramenta oficial)'; S = 'Baixa e roda a Gaming Services Repair Tool da Xbox (aka.ms/GamingRepairTool), sem precisar da Microsoft Store. Resolve "falta um componente necessário", "Instalando dependências" travado e erro 0x80073CFC.'; G = 0xE7FC; Id = 'tool:gamingservices'; C = 'Baixa a Gaming Services Repair Tool oficial da Microsoft, confere a assinatura digital e abre ela. Ela roda numa janela preta e no final pergunta Y/N (é só a sua opinião sobre a ferramenta). Seus jogos e saves não são apagados. Reinicie o PC no final.' }
    )
    foreach ($x in $tools) {
        $b = New-AstraFixButton -Text 'Executar' -Ids @($x.Id) -Title $x.T -Confirm $x.C
        $c = New-AstraToolCard -Title $x.T -Sub $x.S -Glyph $x.G -Buttons @($b)
        [void]$p.Children.Add($c.Card)
    }

    $foot = New-AstraText -Text 'Desde a versão 1.21.120 o Minecraft Bedrock no PC usa o formato GDK (pasta C:\XboxGames) e depende do Gaming Services, da conta Xbox e da Microsoft Store (o app Xbox não é necessário). Mundos novos ficam em %AppData%\Minecraft Bedrock. Fontes: suporte da Microsoft (Gaming Services, wsreset) e documentação do GDK.' -Size 11 -Color '#55555C' -Wrap
    $foot.Margin = New-AstraThickness 2 10 0 0
    [void]$p.Children.Add($foot)
    $bR = New-AstraDlButton 'Verificar de novo' 'Ghost' $null { Start-AstraBedrockCheck }
    $bR.HorizontalAlignment = 'Left'; $bR.Margin = New-AstraThickness 0 12 0 0
    [void]$p.Children.Add($bR)
    Start-AstraStagger $p -Max 12 -StepMs 30 -StartMs 0
}

function Initialize-AstraFixs {
    $Script:UI['NavFixs'].Add_Checked({ Show-AstraPage 'Fixs' })
}
