# Astra Cleaner Optimizations - programas
# winget (atualizar e instalar), apps que vêm com o Windows e desinstalação com limpeza de restos.
# Restos encontrados nunca são apagados sem o usuário marcar: pastas vão para a Lixeira e
# chaves do registro são exportadas para um .reg antes de serem removidas.

# ---------- winget ----------
function Get-AstraWingetPath {
    $p = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
    if (Test-Path -LiteralPath $p) { return $p }
    $c = Get-Command winget.exe -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    # Instalado, mas sem o atalho no PATH (comum quando o Astra roda como administrador)
    try {
        $pkg = Get-AppxPackage -Name 'Microsoft.DesktopAppInstaller' -ErrorAction Stop | Sort-Object Version -Descending | Select-Object -First 1
        if ($pkg) {
            $exe = Join-Path $pkg.InstallLocation 'winget.exe'
            if (Test-Path -LiteralPath $exe) { return $exe }
        }
    } catch { }
    return $null
}

# Estado: ok / missing / broken
function Test-AstraWinget {
    # Testa o atalho do usuário e também o executável dentro do pacote
    $cands = @()
    $alias = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
    if (Test-Path -LiteralPath $alias) { $cands += $alias }
    $c = Get-Command winget.exe -ErrorAction SilentlyContinue
    if ($c) { $cands += $c.Source }
    try {
        $pkg = Get-AppxPackage -Name 'Microsoft.DesktopAppInstaller' -ErrorAction Stop | Sort-Object Version -Descending | Select-Object -First 1
        if ($pkg) { $exe = Join-Path $pkg.InstallLocation 'winget.exe'; if (Test-Path -LiteralPath $exe) { $cands += $exe } }
    } catch { }
    $cands = @($cands | Select-Object -Unique)
    if ($cands.Count -eq 0) { return @{ State = 'missing'; Version = '' } }
    foreach ($wg in $cands) {
        try {
            $out = @(& $wg --version 2>&1 | ForEach-Object { [string]$_ })
            $v = @($out | Where-Object { $_ -match 'v?\d+\.\d+\.\d+' }) | Select-Object -First 1
            if ($v) { $Script:AstraWingetExe = $wg; return @{ State = 'ok'; Version = $v.Trim(); Path = $wg } }
        } catch { }
    }
    return @{ State = 'broken'; Version = ''; Path = $cands[0] }
}

function Get-AstraFileFromWeb {
    param([string]$Url, [string]$OutFile)
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $wc = New-Object Net.WebClient
    $wc.Headers['User-Agent'] = 'AstraCleaner'
    try { $wc.DownloadFile($Url, $OutFile) } finally { $wc.Dispose() }
    if (-not (Test-Path -LiteralPath $OutFile) -or (Get-Item -LiteralPath $OutFile).Length -lt 10KB) { throw "Download incompleto: $Url" }
}

# Instala ou repara o winget direto do GitHub oficial da Microsoft (não depende da Store nem do Windows Update)
function Install-AstraWinget {
    $before = Test-AstraWinget
    # O instalador de pacotes precisa destes serviços
    foreach ($svc in 'AppXSvc', 'ClipSVC', 'StateRepository') {
        $st = Get-AstraServiceStartup -Name $svc
        if ($st -eq 'Disabled') {
            Write-AstraLog "winget: o serviço $svc estava desativado; colocando em Manual para poder instalar."
            try { Set-AstraServiceStartup -Name $svc -Startup 'Manual' } catch { Write-AstraLog "  $($_.Exception.Message)" 'AVISO' }
        }
    }
    if ($before.State -eq 'broken') {
        Write-AstraLog 'winget: tentando reparar o registro do pacote...'
        try { Add-AppxPackage -RegisterByFamilyName -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' -ErrorAction Stop } catch { Write-AstraLog "  $($_.Exception.Message)" 'AVISO' }
        if ((Test-AstraWinget).State -eq 'ok') {
            try { & (Get-AstraWingetPath) source reset --force 2>&1 | Out-Null } catch { }
            Write-AstraLog 'winget reparado.' 'OK'
            return 'O winget foi reparado e está funcionando.'
        }
    }
    $arch = switch ($env:PROCESSOR_ARCHITECTURE) { 'ARM64' { 'arm64' } 'x86' { 'x86' } default { 'x64' } }
    $dir = Get-AstraSecureDir -Name 'winget'
    $base = 'https://github.com/microsoft/winget-cli/releases/latest/download'
    Write-AstraLog 'winget: baixando dependências do GitHub da Microsoft...'
    $zip = Join-Path $dir 'deps.zip'
    Get-AstraFileFromWeb "$base/DesktopAppInstaller_Dependencies.zip" $zip
    Write-AstraLog 'winget: baixando o instalador (cerca de 200 MB, pode demorar)...'
    $bundle = Join-Path $dir 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe.msixbundle'
    Get-AstraFileFromWeb "$base/Microsoft.DesktopAppInstaller_8wekyb3d8bbwe.msixbundle" $bundle
    Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $dir 'deps') -Force
    foreach ($appx in @(Get-ChildItem -LiteralPath (Join-Path $dir "deps\$arch") -Filter *.appx -ErrorAction SilentlyContinue)) {
        Write-AstraLog "winget: instalando $($appx.Name)..."
        try { Add-AppxPackage -Path $appx.FullName -ErrorAction Stop }
        catch {
            if ($_.Exception.Message -match '0x80073D06|versão superior|higher version') { Write-AstraLog '  já existe uma versão igual ou mais nova.' }
            else { Write-AstraLog "  $($_.Exception.Message)" 'AVISO' }
        }
    }
    Write-AstraLog 'winget: instalando o App Installer...'
    Add-AppxPackage -Path $bundle -ForceApplicationShutdown -ErrorAction Stop
    # O atalho winget.exe é criado pelo Windows alguns segundos depois; registrar de novo força a criação
    try { Add-AppxPackage -RegisterByFamilyName -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' -ErrorAction Stop } catch { }
    Write-AstraLog 'winget: aguardando o Windows ativar o comando...'
    $after = $null
    for ($i = 0; $i -lt 20; $i++) {
        $after = Test-AstraWinget
        if ($after.State -eq 'ok') { break }
        Start-Sleep -Milliseconds 1500
    }
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    if ($after.State -eq 'ok') {
        try { & $after.Path source reset --force 2>&1 | Out-Null } catch { }
        Write-AstraLog "winget instalado: $($after.Version)" 'OK'
        return "winget $($after.Version) instalado e funcionando."
    }
    Write-AstraLog "winget: pacote instalado, mas o comando ainda não respondeu (estado: $($after.State))." 'AVISO'
    return 'O pacote foi instalado, mas o winget ainda não respondeu. Clique em Reparar winget; se continuar, feche e abra o Astra de novo.'
}

function Invoke-AstraWinget {
    param([string[]]$Arguments)
    $t = Test-AstraWinget
    $wg = if ($t.State -eq 'ok') { $t.Path } else { Get-AstraWingetPath }
    if (-not $wg) { throw 'O winget não está instalado. Use o botão Instalar winget na aba Programas.' }
    $prev = [Console]::OutputEncoding
    try {
        [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
        $out = & $wg @Arguments 2>&1 | ForEach-Object { [string]$_ }
        return @{ Lines = @($out); Code = $LASTEXITCODE }
    } finally { [Console]::OutputEncoding = $prev }
}

# Lê a tabela de texto do winget (cabeçalho + linha de traços), independente do idioma
function ConvertFrom-AstraWingetTable {
    param([string[]]$Lines)
    $rows = @()
    $clean = @($Lines | ForEach-Object { (([string]$_) -split "`r")[-1] -replace '^.*\x08', '' } | ForEach-Object { if ($_.Trim().Length -le 2) { '' } else { $_ } })
    $dash = -1
    for ($i = 1; $i -lt $clean.Count; $i++) { if ($clean[$i] -match '^-{10,}') { $dash = $i; break } }
    if ($dash -lt 1) { return @() }
    $header = $clean[$dash - 1]
    $starts = @()
    $m = [regex]::Matches($header, '(?<=^|\s)\S')
    foreach ($x in $m) { $starts += $x.Index }
    if ($starts.Count -lt 3) { return @() }
    for ($i = $dash + 1; $i -lt $clean.Count; $i++) {
        $l = $clean[$i]
        if (-not $l.Trim()) { continue }
        if ($l.Length -lt $starts[1] + 2) { continue }
        if ($l -match '^\d+ (upgrades?|atualiza)' -or $l -match '^\d+ pacote') { break }
        $cols = @()
        for ($c = 0; $c -lt $starts.Count; $c++) {
            $a = $starts[$c]
            $b = if ($c + 1 -lt $starts.Count) { $starts[$c + 1] } else { $l.Length }
            if ($a -ge $l.Length) { $cols += ''; continue }
            $b = [math]::Min($b, $l.Length)
            $cols += $l.Substring($a, $b - $a).Trim()
        }
        $rows += , $cols
    }
    return $rows
}

function Get-AstraWingetUpgrades {
    Write-AstraLog 'Programas: procurando atualizações pelo winget...'
    $r = Invoke-AstraWinget @('upgrade', '--include-unknown', '--accept-source-agreements', '--disable-interactivity')
    $list = @()
    foreach ($c in (ConvertFrom-AstraWingetTable $r.Lines)) {
        if ($c.Count -lt 4 -or -not $c[1] -or $c[1] -match '\s') { continue }
        $list += @{ Name = $c[0]; Id = $c[1]; Version = $c[2]; Available = $c[3] }
    }
    Write-AstraLog "Programas: $($list.Count) atualização(ões) disponível(is)." 'OK'
    return $list
}

function Get-AstraWingetSearch {
    param([string]$Query)
    $r = Invoke-AstraWinget @('search', $Query, '--accept-source-agreements', '--disable-interactivity', '--source', 'winget')
    $list = @()
    foreach ($c in (ConvertFrom-AstraWingetTable $r.Lines)) {
        if ($c.Count -lt 3 -or -not $c[1] -or $c[1] -match '\s') { continue }
        $list += @{ Name = $c[0]; Id = $c[1]; Version = $c[2] }
    }
    return ($list | Select-Object -First 40)
}

function Invoke-AstraWingetInstall {
    param([string[]]$Ids, [switch]$Upgrade)
    $ok = 0; $fail = 0
    foreach ($id in $Ids) {
        Write-AstraLog "$(if ($Upgrade) { 'Atualizando' } else { 'Instalando' }): $id..."
        $verb = if ($Upgrade) { 'upgrade' } else { 'install' }
        $r = Invoke-AstraWinget @($verb, '--id', $id, '-e', '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
        $tail = @($r.Lines | Where-Object { $_.Trim() -and $_ -notmatch '^[\s\-\\|/█▒]*$' -and $_ -notmatch '\d+(\.\d+)? (KB|MB|GB) /' }) | Select-Object -Last 1
        if ($r.Code -eq 0) { $ok++; Write-AstraLog "  $id : concluído." 'OK' }
        else { $fail++; Write-AstraLog "  $id : $tail (código $($r.Code))" 'AVISO' }
    }
    Write-AstraLog "Winget: $ok concluído(s), $fail com problema." 'OK'
    return @{ Ok = $ok; Fail = $fail }
}

function Get-AstraWingetCatalog {
    return @(
        @{ Id = 'Google.Chrome'; Name = 'Google Chrome'; Group = 'Navegadores' }
        @{ Id = 'Mozilla.Firefox'; Name = 'Firefox'; Group = 'Navegadores' }
        @{ Id = 'Brave.Brave'; Name = 'Brave'; Group = 'Navegadores' }
        @{ Id = 'Opera.OperaGX'; Name = 'Opera GX'; Group = 'Navegadores' }
        @{ Id = 'Valve.Steam'; Name = 'Steam'; Group = 'Jogos' }
        @{ Id = 'EpicGames.EpicGamesLauncher'; Name = 'Epic Games'; Group = 'Jogos' }
        @{ Id = 'ElectronicArts.EADesktop'; Name = 'EA app'; Group = 'Jogos' }
        @{ Id = 'Ubisoft.Connect'; Name = 'Ubisoft Connect'; Group = 'Jogos' }
        @{ Id = 'Discord.Discord'; Name = 'Discord'; Group = 'Comunicação' }
        @{ Id = 'Telegram.TelegramDesktop'; Name = 'Telegram'; Group = 'Comunicação' }
        @{ Id = 'Zoom.Zoom'; Name = 'Zoom'; Group = 'Comunicação' }
        @{ Id = 'Spotify.Spotify'; Name = 'Spotify'; Group = 'Mídia' }
        @{ Id = 'VideoLAN.VLC'; Name = 'VLC'; Group = 'Mídia' }
        @{ Id = 'OBSProject.OBSStudio'; Name = 'OBS Studio'; Group = 'Mídia' }
        @{ Id = 'ShareX.ShareX'; Name = 'ShareX'; Group = 'Mídia' }
        @{ Id = '7zip.7zip'; Name = '7-Zip'; Group = 'Utilitários' }
        @{ Id = 'RARLab.WinRAR'; Name = 'WinRAR'; Group = 'Utilitários' }
        @{ Id = 'Microsoft.PowerToys'; Name = 'PowerToys'; Group = 'Utilitários' }
        @{ Id = 'qBittorrent.qBittorrent'; Name = 'qBittorrent'; Group = 'Utilitários' }
        @{ Id = 'Notepad++.Notepad++'; Name = 'Notepad++'; Group = 'Utilitários' }
        @{ Id = 'TheDocumentFoundation.LibreOffice'; Name = 'LibreOffice'; Group = 'Utilitários' }
        @{ Id = 'REALiX.HWiNFO'; Name = 'HWiNFO (temperaturas)'; Group = 'Hardware' }
        @{ Id = 'CPUID.CPU-Z'; Name = 'CPU-Z'; Group = 'Hardware' }
        @{ Id = 'TechPowerUp.GPU-Z'; Name = 'GPU-Z'; Group = 'Hardware' }
        @{ Id = 'Guru3D.Afterburner'; Name = 'MSI Afterburner'; Group = 'Hardware' }
        @{ Id = 'CrystalDewWorld.CrystalDiskInfo'; Name = 'CrystalDiskInfo'; Group = 'Hardware' }
        @{ Id = 'Malwarebytes.Malwarebytes'; Name = 'Malwarebytes'; Group = 'Segurança' }
        @{ Id = 'Microsoft.VisualStudioCode'; Name = 'VS Code'; Group = 'Desenvolvimento' }
        @{ Id = 'Git.Git'; Name = 'Git'; Group = 'Desenvolvimento' }
        @{ Id = 'Python.Python.3.12'; Name = 'Python 3.12'; Group = 'Desenvolvimento' }
        @{ Id = 'OpenJS.NodeJS.LTS'; Name = 'Node.js LTS'; Group = 'Desenvolvimento' }
        @{ Id = 'Microsoft.VCRedist.2015+.x64'; Name = 'Visual C++ 2015-2022 (x64)'; Group = 'Componentes' }
        @{ Id = 'Microsoft.DotNet.DesktopRuntime.8'; Name = '.NET Desktop Runtime 8'; Group = 'Componentes' }
    )
}

# ---------- Apps que vêm com o Windows ----------
function Get-AstraBloatCatalog {
    return @(
        @{ Pkg = 'Microsoft.BingNews'; Name = 'Notícias'; Note = 'Feed de notícias da Microsoft.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.BingWeather'; Name = 'Clima'; Note = 'App de previsão do tempo.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.BingSearch'; Name = 'Pesquisa do Bing'; Note = 'Integração do Bing com a pesquisa.'; Safe = $true; Rec = 'media'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.GetHelp'; Name = 'Obter Ajuda'; Note = 'Atalho para o suporte online.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.Getstarted'; Name = 'Dicas'; Note = 'Dicas de uso do Windows.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.MicrosoftSolitaireCollection'; Name = 'Paciência (Solitaire)'; Note = 'Jogos de cartas com anúncios.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.MicrosoftOfficeHub'; Name = 'Microsoft 365 (Office Hub)'; Note = 'Atalho/propaganda do Office. Não remove o Office instalado.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.People'; Name = 'Pessoas'; Note = 'Contatos.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.SkypeApp'; Name = 'Skype'; Note = 'Descontinuado pela Microsoft.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.Todos'; Name = 'To Do'; Note = 'Lista de tarefas.'; Safe = $true; Rec = 'media'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.WindowsFeedbackHub'; Name = 'Hub de Feedback'; Note = 'Envio de sugestões à Microsoft.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.WindowsMaps'; Name = 'Mapas'; Note = 'Mapas offline.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.ZuneVideo'; Name = 'Filmes e TV'; Note = 'Player de vídeo antigo.'; Safe = $true; Rec = 'media'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.YourPhone'; Name = 'Vincular ao Celular'; Note = 'Fica rodando em segundo plano para sincronizar com o celular.'; Safe = $true; Rec = 'media'; Perf = 'medio' }
        @{ Pkg = 'Clipchamp.Clipchamp'; Name = 'Clipchamp'; Note = 'Editor de vídeo online.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'MicrosoftTeams'; Name = 'Teams (pessoal)'; Note = 'Chat do Teams que vem no Windows 11. Abre junto com o Windows e fica na memória.'; Safe = $true; Rec = 'alta'; Perf = 'medio' }
        @{ Pkg = 'MSTeams'; Name = 'Teams'; Note = 'Abre junto com o Windows e usa bastante RAM. Remova só se não usa o Teams.'; Safe = $true; Rec = 'media'; Perf = 'medio' }
        @{ Pkg = 'Microsoft.549981C3F5F10'; Name = 'Cortana'; Note = 'Assistente descontinuada.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.MixedReality.Portal'; Name = 'Portal de Realidade Misturada'; Note = 'Só para óculos de RV do Windows.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.Microsoft3DViewer'; Name = 'Visualizador 3D'; Note = 'Visualizador de modelos 3D.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.MSPaint'; Name = 'Paint 3D'; Note = 'Não é o Paint clássico.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.Office.OneNote'; Name = 'OneNote (app da Store)'; Note = 'Versão antiga do OneNote.'; Safe = $true; Rec = 'media'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.WindowsSoundRecorder'; Name = 'Gravador de Som'; Note = 'Gravador de áudio.'; Safe = $true; Rec = 'baixa'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.WindowsAlarms'; Name = 'Alarmes e Relógio'; Note = 'Alarmes, timer e relógio mundial.'; Safe = $true; Rec = 'baixa'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.PowerAutomateDesktop'; Name = 'Power Automate'; Note = 'Automação de tarefas.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'MicrosoftCorporationII.QuickAssist'; Name = 'Assistência Rápida'; Note = 'Acesso remoto. Golpistas costumam usar.'; Safe = $true; Rec = 'media'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.OutlookForWindows'; Name = 'Outlook (novo)'; Note = 'Remova se usa outro app de e-mail.'; Safe = $true; Rec = 'media'; Perf = 'baixo' }
        @{ Pkg = 'microsoft.windowscommunicationsapps'; Name = 'Email e Calendário'; Note = 'Apps antigos de e-mail.'; Safe = $true; Rec = 'media'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.Copilot'; Name = 'Copilot'; Note = 'Assistente de IA.'; Safe = $true; Rec = 'media'; Perf = 'baixo' }
        @{ Pkg = 'Microsoft.Windows.DevHome'; Name = 'Dev Home'; Note = 'Painel para programadores.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.ZuneMusic'; Name = 'Media Player / Groove'; Note = 'No Windows 11 é o Media Player padrão. Remova só se usa outro player.'; Safe = $false; Rec = 'baixa'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.GamingApp'; Name = 'Xbox'; Note = 'Necessário para Game Pass no PC.'; Safe = $false; Rec = 'nao'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.XboxApp'; Name = 'Xbox Console Companion'; Note = 'App antigo do Xbox.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Microsoft.XboxGamingOverlay'; Name = 'Xbox Game Bar'; Note = 'Win+G. Alguns jogos usam para captura e conquistas.'; Safe = $false; Rec = 'baixa'; Perf = 'baixo' }
        @{ Pkg = 'SpotifyAB.SpotifyMusic'; Name = 'Spotify (pré-instalado)'; Note = 'Instalado por patrocínio.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'king.com.CandyCrushSaga'; Name = 'Candy Crush Saga'; Note = 'Instalado por patrocínio.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'king.com.CandyCrushSodaSaga'; Name = 'Candy Crush Soda'; Note = 'Instalado por patrocínio.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Disney.37853FC22B2CE'; Name = 'Disney+'; Note = 'Instalado por patrocínio.'; Safe = $true; Rec = 'alta'; Perf = 'nenhum' }
        @{ Pkg = 'Facebook.Facebook'; Name = 'Facebook'; Note = 'Instalado por patrocínio.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
        @{ Pkg = 'BytedancePte.Ltd.TikTok'; Name = 'TikTok'; Note = 'Instalado por patrocínio.'; Safe = $true; Rec = 'alta'; Perf = 'baixo' }
    )
}

function Get-AstraBloatInstalled {
    Write-AstraLog 'Programas: verificando apps que vêm com o Windows...'
    $installed = @{}
    try { foreach ($p in @(Get-AppxPackage -AllUsers -ErrorAction Stop)) { $installed[$p.Name] = $p } }
    catch { foreach ($p in @(Get-AppxPackage -ErrorAction SilentlyContinue)) { $installed[$p.Name] = $p } }
    $prov = @{}
    try { foreach ($p in @(Get-AppxProvisionedPackage -Online -ErrorAction Stop)) { $prov[$p.DisplayName] = $true } } catch { }
    $list = @()
    foreach ($b in (Get-AstraBloatCatalog)) {
        if ($installed.ContainsKey($b.Pkg) -or $prov.ContainsKey($b.Pkg)) {
            $x = $b.Clone()
            $x.Version = if ($installed.ContainsKey($b.Pkg)) { [string]$installed[$b.Pkg].Version } else { '' }
            $list += $x
        }
    }
    $order = @{ alta = 0; media = 1; baixa = 2; nao = 3 }
    return @($list | Sort-Object { $order[$_.Rec] }, { $_.Name })
}

function Remove-AstraBloat {
    param([string[]]$Packages)
    $ok = 0; $fail = 0
    foreach ($name in $Packages) {
        Write-AstraLog "Removendo app: $name..."
        $err = $null
        $fams = @()
        try {
            $pk = @(Get-AppxPackage -AllUsers -Name $name -ErrorAction SilentlyContinue)
            if (-not $pk) { $pk = @(Get-AppxPackage -Name $name -ErrorAction SilentlyContinue) }
            foreach ($p in $pk) {
                $fams += $p.PackageFamilyName
                try { Remove-AppxPackage -Package $p.PackageFullName -AllUsers -ErrorAction Stop }
                catch { Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop }
            }
        } catch { $err = $_.Exception.Message }
        # Remove também a cópia "provisionada", senão o app volta para novos usuários
        try { Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -eq $name } | ForEach-Object { Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName -ErrorAction Stop | Out-Null } } catch { }
        # Restos: dados locais do app na pasta do usuário
        foreach ($f in ($fams | Select-Object -Unique)) {
            $d = Join-Path $env:LOCALAPPDATA "Packages\$f"
            if (Test-Path -LiteralPath $d) { try { Remove-AstraToRecycle -Path $d; Write-AstraLog "  Restos enviados para a Lixeira: $d" } catch { } }
        }
        if ($err) { $fail++; Write-AstraLog "  $name : $err" 'AVISO' } else { $ok++; Write-AstraLog "  $name removido." 'OK' }
    }
    Write-AstraLog "Apps removidos: $ok. Com problema: $fail. Eles podem ser reinstalados pela Microsoft Store." 'OK'
    return @{ Ok = $ok; Fail = $fail }
}

# ---------- Programas instalados (Win32) ----------
function Get-AstraInstalledPrograms {
    Write-AstraLog 'Programas: lendo programas instalados...'
    $roots = @(
        @{ Path = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'; Scope = 'Todos' }
        @{ Path = 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall'; Scope = 'Todos (32 bits)' }
        @{ Path = 'HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall'; Scope = 'Usuário' }
    )
    $seen = @{}
    $list = @()
    foreach ($root in $roots) {
        $r = Get-AstraRegBase $root.Path
        try {
            $key = $r.Base.OpenSubKey($r.SubKey, $false)
            if (-not $key) { continue }
            try {
                foreach ($sub in $key.GetSubKeyNames()) {
                    $k = $key.OpenSubKey($sub, $false)
                    if (-not $k) { continue }
                    try {
                        $name = [string]$k.GetValue('DisplayName')
                        $un = [string]$k.GetValue('UninstallString')
                        if (-not $name -or -not $un) { continue }
                        if ([int]($k.GetValue('SystemComponent', 0)) -eq 1) { continue }
                        if ($k.GetValue('ParentKeyName')) { continue }
                        if ($name -match '^(Security Update|Update for|Hotfix)') { continue }
                        $dk = "$name|$([string]$k.GetValue('DisplayVersion'))"
                        if ($seen.ContainsKey($dk)) { continue }
                        $seen[$dk] = $true
                        $size = [int64]0
                        try { $size = [int64]$k.GetValue('EstimatedSize', 0) * 1KB } catch { }
                        $list += @{
                            Name = $name; Publisher = [string]$k.GetValue('Publisher'); Version = [string]$k.GetValue('DisplayVersion')
                            Location = [string]$k.GetValue('InstallLocation'); Uninstall = $un; Quiet = [string]$k.GetValue('QuietUninstallString')
                            Size = $size; RegKey = "$($root.Path)\$sub"; Scope = $root.Scope
                        }
                    } finally { $k.Close() }
                }
            } finally { $key.Close() }
        } finally { $r.Base.Close() }
    }
    Write-AstraLog "Programas: $($list.Count) encontrados." 'OK'
    return @($list | Sort-Object { $_.Name })
}

function Remove-AstraToRecycle {
    param([string]$Path)
    Add-Type -AssemblyName Microsoft.VisualBasic
    if (Test-Path -LiteralPath $Path -PathType Container) {
        [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($Path, 'OnlyErrorDialogs', 'SendToRecycleBin')
    } elseif (Test-Path -LiteralPath $Path) {
        [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($Path, 'OnlyErrorDialogs', 'SendToRecycleBin')
    }
}

function Split-AstraCommandLine {
    param([string]$Command)
    $c = [Environment]::ExpandEnvironmentVariables($Command.Trim())
    if ($c.StartsWith('"')) {
        $end = $c.IndexOf('"', 1)
        return @($c.Substring(1, $end - 1), $c.Substring($end + 1).Trim())
    }
    if ($c -match '^(.+?\.exe)\s*(.*)$') { return @($Matches[1], $Matches[2]) }
    $sp = $c.IndexOf(' ')
    if ($sp -gt 0) { return @($c.Substring(0, $sp), $c.Substring($sp + 1)) }
    return @($c, '')
}

function Initialize-AstraWinNative {
    if ('AstraWin' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class AstraWin {
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
}
'@
}

function Invoke-AstraUninstall {
    param([Parameter(Mandatory)]$Program)
    # Fecha o próprio programa antes: muitos desinstaladores ficam parados esperando ele fechar (ex.: apps que ficam na bandeja)
    $loc = ([string]$Program.Location).TrimEnd('\')
    if ($loc.Length -gt 12 -and (Test-Path -LiteralPath $loc)) {
        $running = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { try { $_.Path -and $_.Path.StartsWith("$loc\", [StringComparison]::OrdinalIgnoreCase) } catch { $false } })
        if ($running.Count) {
            Write-AstraLog "  Fechando $($Program.Name), que estava aberto (o desinstalador travaria esperando)..."
            $running | Stop-Process -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 1
        }
    }
    $cmd = $Program.Uninstall
    $quiet = $false
    if ($cmd -match '(?i)msiexec(\.exe)?\s+/[IX]\s*(\{[0-9A-F\-]+\})') { $parts = @('msiexec.exe', "/X$($Matches[2]) /passive /norestart"); $quiet = $true }
    elseif ($Program.Quiet) { $parts = Split-AstraCommandLine $Program.Quiet; $quiet = $true }
    else { $parts = Split-AstraCommandLine $cmd }
    Write-AstraLog "Desinstalando: $($Program.Name)$(if ($quiet) { ' (modo automático, sem perguntas)' } else { '. A janela do desinstalador vai aparecer na frente: siga os passos nela' })..."
    Initialize-AstraWinNative
    $before = @(Get-Process | ForEach-Object { $_.Id })
    $shown = @{}
    $bringFront = {
        param($procs)
        foreach ($x in @($procs)) {
            try { $x.Refresh(); $h = $x.MainWindowHandle } catch { continue }
            if ($h -ne [IntPtr]::Zero -and -not $shown.ContainsKey([int64]$h)) {
                $shown[[int64]$h] = $true
                [void][AstraWin]::ShowWindow($h, 9); [void][AstraWin]::BringWindowToTop($h); [void][AstraWin]::SetForegroundWindow($h)
            }
        }
    }
    $start = Get-Date
    $deadline = $start.AddMinutes(10)
    $hinted = $false
    try {
        $p = if ($parts[1]) { Start-Process -FilePath $parts[0] -ArgumentList $parts[1] -PassThru -ErrorAction Stop } else { Start-Process -FilePath $parts[0] -PassThru -ErrorAction Stop }
    } catch { Write-AstraLog "  Não foi possível abrir o desinstalador: $($_.Exception.Message)" 'ERRO'; return @{ Ran = $false } }
    # Espera o desinstalador e as cópias que ele cria na pasta temporária (NSIS, Inno), trazendo a janela para a frente
    while ((Get-Date) -lt $deadline) {
        $child = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $before -notcontains $_.Id -and $_.Name -match '^(Au_|Un_|unins|uninst|_iu14D2N|Un\.|setup|msiexec)' })
        $alive = -not $p.HasExited
        if (-not $alive -and $child.Count -eq 0) { break }
        & $bringFront (@($p) + $child)
        if (-not $hinted -and ((Get-Date) - $start).TotalSeconds -gt 25) {
            $hinted = $true
            Write-AstraLog "  O desinstalador de $($Program.Name) está esperando você. Se não estiver vendo a janela, aperte Alt+Tab e procure por ela." 'AVISO'
        }
        Start-Sleep -Milliseconds 700
    }
    if ((Get-Date) -ge $deadline) { Write-AstraLog "  O desinstalador não terminou em 10 minutos. Deixei ele aberto: termine por ele ou feche a janela." 'AVISO' }
    Start-Sleep -Seconds 1
    $stillThere = [bool](Get-AstraRegValue -Path $Program.RegKey -Name 'DisplayName').Exists
    if ($stillThere) { Write-AstraLog "  O programa ainda aparece como instalado (desinstalação cancelada ou incompleta). Mesmo assim, vou procurar restos." 'AVISO' }
    else { Write-AstraLog "  Desinstalador concluído." 'OK' }
    return @{ Ran = $true; StillInstalled = $stillThere }
}

# Procura restos com regras conservadoras: o nome da pasta/chave precisa bater com o nome do programa
function Find-AstraLeftovers {
    param([Parameter(Mandatory)]$Program)
    Write-AstraLog "Procurando restos de $($Program.Name)..."
    $found = New-Object System.Collections.Generic.List[object]
    $base = ($Program.Name -replace '\s*[\(\[].*$', '' -replace '\s+v?\d+(\.\d+)+.*$', '' -replace '\s+(x64|x86|64-bit|32-bit)$', '').Trim()
    $pub = ([string]$Program.Publisher -replace ',?\s*(Inc\.?|LLC|Ltd\.?|Corp\.?|Corporation|GmbH|S\.?A\.?|Co\.?)$', '').Trim()
    $names = @($base) + @(($base -split '\s+')[0]) | Where-Object { $_ -and $_.Length -ge 4 } | Select-Object -Unique
    $block = '^(Microsoft|Windows|Common Files|Intel|AMD|NVIDIA|Google|Mozilla|Packages|Temp|Programs|Steam|Realtek|Adobe|Apple|Java|Oracle|Internet Explorer|WindowsApps|Microsoft\.NET|dotnet|System32|Users|Program Files)$'
    $names = @($names | Where-Object { $_ -notmatch $block })
    $isMatch = { param($n) foreach ($x in $names) { if ($n -ieq $x -or $n -ilike "$x *" -or $n -ieq ($x -replace '\s', '')) { return $true } }; return $false }

    # Pastas
    $roots = @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData, $env:APPDATA, $env:LOCALAPPDATA, (Join-Path $env:LOCALAPPDATA 'Programs'), [Environment]::GetFolderPath('CommonDocuments')) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique
    if ($Program.Location -and (Test-Path -LiteralPath $Program.Location) -and $Program.Location.Length -gt 12 -and ($roots -notcontains $Program.Location.TrimEnd('\'))) {
        $found.Add(@{ Type = 'folder'; Path = $Program.Location.TrimEnd('\'); Exact = $true; Size = (Measure-AstraFolderSafe $Program.Location) })
    }
    foreach ($root in $roots) {
        foreach ($d in @(Get-ChildItem -LiteralPath $root -Directory -Force -ErrorAction SilentlyContinue)) {
            if (& $isMatch $d.Name) { $found.Add(@{ Type = 'folder'; Path = $d.FullName; Exact = ($d.Name -ieq $base); Size = (Measure-AstraFolderSafe $d.FullName) }); continue }
            if ($pub -and $d.Name -ieq $pub) {
                foreach ($dd in @(Get-ChildItem -LiteralPath $d.FullName -Directory -Force -ErrorAction SilentlyContinue)) {
                    if (& $isMatch $dd.Name) { $found.Add(@{ Type = 'folder'; Path = $dd.FullName; Exact = ($dd.Name -ieq $base); Size = (Measure-AstraFolderSafe $dd.FullName) }) }
                }
            }
        }
    }
    # Atalhos no Menu Iniciar
    foreach ($sm in @([Environment]::GetFolderPath('Programs'), [Environment]::GetFolderPath('CommonPrograms'))) {
        if (-not $sm -or -not (Test-Path -LiteralPath $sm)) { continue }
        foreach ($it in @(Get-ChildItem -LiteralPath $sm -Force -ErrorAction SilentlyContinue)) {
            $n = [IO.Path]::GetFileNameWithoutExtension($it.Name)
            if (& $isMatch $n) { $found.Add(@{ Type = $(if ($it.PSIsContainer) { 'folder' } else { 'file' }); Path = $it.FullName; Exact = $true; Size = 0 }) }
        }
    }
    # Registro
    $regRoots = @('HKCU\Software', 'HKLM\SOFTWARE', 'HKLM\SOFTWARE\WOW6432Node')
    foreach ($rr in $regRoots) {
        $r = Get-AstraRegBase $rr
        try {
            $key = $r.Base.OpenSubKey($r.SubKey, $false)
            if (-not $key) { continue }
            try {
                foreach ($sub in $key.GetSubKeyNames()) {
                    if (& $isMatch $sub) { $found.Add(@{ Type = 'reg'; Path = "$rr\$sub"; Exact = ($sub -ieq $base); Size = 0 }); continue }
                    if ($pub -and $sub -ieq $pub) {
                        $pk = $key.OpenSubKey($sub, $false)
                        if ($pk) { try { foreach ($s2 in $pk.GetSubKeyNames()) { if (& $isMatch $s2) { $found.Add(@{ Type = 'reg'; Path = "$rr\$sub\$s2"; Exact = ($s2 -ieq $base); Size = 0 }) } } } finally { $pk.Close() } }
                    }
                }
            } finally { $key.Close() }
        } finally { $r.Base.Close() }
    }
    if ((Get-AstraRegValue -Path $Program.RegKey -Name 'DisplayName').Exists) {
        $found.Add(@{ Type = 'reg'; Path = $Program.RegKey; Exact = $false; Size = 0; Note = 'Registro de desinstalação (só apague se o programa já foi removido)' })
    }
    $uniq = @{}
    $out = @()
    foreach ($f in $found) { $k = $f.Path.ToLowerInvariant(); if (-not $uniq.ContainsKey($k)) { $uniq[$k] = $true; $out += $f } }
    Write-AstraLog "Restos encontrados: $($out.Count)." 'OK'
    return $out
}

function Measure-AstraFolderSafe {
    param([string]$Path)
    $total = [int64]0
    try {
        $stack = New-Object System.Collections.Generic.Stack[string]
        $stack.Push($Path)
        $n = 0
        while ($stack.Count -gt 0 -and $n -lt 20000) {
            $d = New-Object System.IO.DirectoryInfo($stack.Pop())
            try {
                foreach ($f in $d.EnumerateFiles()) { $total += $f.Length; $n++ }
                foreach ($s in $d.EnumerateDirectories()) { if (-not ($s.Attributes -band [IO.FileAttributes]::ReparsePoint)) { $stack.Push($s.FullName) } }
            } catch { }
        }
    } catch { }
    return $total
}

function Remove-AstraLeftovers {
    param([Parameter(Mandatory)]$Items)
    $backup = Join-Path (Get-AstraDataPath) ("backup\" + (Get-Date).ToString('yyyyMMdd-HHmmss'))
    New-Item -ItemType Directory -Force -Path $backup | Out-Null
    $ok = 0; $fail = 0; $i = 0
    foreach ($it in $Items) {
        $i++
        try {
            if ($it.Type -eq 'reg') {
                $file = Join-Path $backup ("chave-$i.reg")
                & reg.exe export $it.Path $file /y 2>&1 | Out-Null
                $r = Get-AstraRegBase $it.Path
                try { $r.Base.DeleteSubKeyTree($r.SubKey, $false) } finally { $r.Base.Close() }
                Write-AstraLog "  Chave removida (cópia em $file): $($it.Path)"
            } else {
                Remove-AstraToRecycle -Path $it.Path
                Write-AstraLog "  Enviado para a Lixeira: $($it.Path)"
            }
            $ok++
        } catch { $fail++; Write-AstraLog "  $($it.Path): $($_.Exception.Message)" 'AVISO' }
    }
    Write-AstraLog "Restos removidos: $ok. Com problema: $fail. Backup do registro em $backup" 'OK'
    return @{ Ok = $ok; Fail = $fail; Backup = $backup }
}

# ---------- Componentes (runtimes) ----------
function Get-AstraRuntimeCatalog {
    # Match = trecho do nome no "Programas e Recursos" que indica que já está instalado
    return @(
        @{ Id = 'Microsoft.VCRedist.2015+.x64'; Name = 'Visual C++ 2015-2022 (64 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2015-20\d\d .*\(x64\)|Visual C\+\+ 2015-20\d\d .*x64'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2015+.x86'; Name = 'Visual C++ 2015-2022 (32 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2015-20\d\d .*\(x86\)|Visual C\+\+ 2015-20\d\d .*x86'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2013.x64'; Name = 'Visual C++ 2013 (64 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2013 .*x64'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2013.x86'; Name = 'Visual C++ 2013 (32 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2013 .*x86'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2012.x64'; Name = 'Visual C++ 2012 (64 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2012 .*x64'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2012.x86'; Name = 'Visual C++ 2012 (32 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2012 .*x86'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2010.x64'; Name = 'Visual C++ 2010 (64 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2010 .*x64'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2010.x86'; Name = 'Visual C++ 2010 (32 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2010 .*x86'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2008.x64'; Name = 'Visual C++ 2008 (64 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2008 .*x64'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2008.x86'; Name = 'Visual C++ 2008 (32 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2008 Redistributable(?!.*x64)'; Rec = $true }
        @{ Id = 'Microsoft.VCRedist.2005.x64'; Name = 'Visual C++ 2005 (64 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2005 .*x64'; Rec = $false }
        @{ Id = 'Microsoft.VCRedist.2005.x86'; Name = 'Visual C++ 2005 (32 bits)'; Group = 'Visual C++'; Match = 'Visual C\+\+ 2005 Redistributable(?!.*x64)'; Rec = $false }
        @{ Id = 'Microsoft.DirectX'; Name = 'DirectX End-User Runtime (DirectX 9/10/11 antigos)'; Group = 'Jogos'; Match = '__dx'; Rec = $true }
        @{ Id = 'Microsoft.XNARedist'; Name = 'XNA Framework 4.0'; Group = 'Jogos'; Match = 'XNA Framework Redistributable'; Rec = $false }
        @{ Id = 'Nvidia.PhysX'; Name = 'NVIDIA PhysX'; Group = 'Jogos'; Match = 'PhysX'; Rec = $false }
        @{ Id = 'Microsoft.DotNet.DesktopRuntime.8'; Name = '.NET Desktop Runtime 8'; Group = '.NET e outros'; Match = 'Windows Desktop Runtime - 8\.'; Rec = $true }
        @{ Id = 'Microsoft.DotNet.DesktopRuntime.9'; Name = '.NET Desktop Runtime 9'; Group = '.NET e outros'; Match = 'Windows Desktop Runtime - 9\.'; Rec = $false }
        @{ Id = 'Microsoft.DotNet.DesktopRuntime.6'; Name = '.NET Desktop Runtime 6'; Group = '.NET e outros'; Match = 'Windows Desktop Runtime - 6\.'; Rec = $false }
        @{ Id = 'Microsoft.EdgeWebView2Runtime'; Name = 'WebView2 Runtime'; Group = '.NET e outros'; Match = 'WebView2 Runtime'; Rec = $true }
        @{ Id = 'Oracle.JavaRuntimeEnvironment'; Name = 'Java 8 (JRE)'; Group = '.NET e outros'; Match = '^Java( 8)? Update|^Java 8'; Rec = $false }
    )
}

function Get-AstraRuntimeStatus {
    Write-AstraLog 'Componentes: verificando o que já está instalado...'
    $names = @(Get-AstraInstalledPrograms | ForEach-Object { $_.Name })
    # Visual C++ e .NET costumam ser SystemComponent, então lemos também os ocultos
    foreach ($root in 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall') {
        $r = Get-AstraRegBase $root
        try {
            $key = $r.Base.OpenSubKey($r.SubKey, $false)
            if ($key) { try { foreach ($sub in $key.GetSubKeyNames()) { $k = $key.OpenSubKey($sub, $false); if ($k) { try { $n = [string]$k.GetValue('DisplayName'); if ($n) { $names += $n } } finally { $k.Close() } } } } finally { $key.Close() } }
        } finally { $r.Base.Close() }
    }
    $dx = (Test-Path -LiteralPath "$env:SystemRoot\System32\d3dx9_43.dll") -and (Test-Path -LiteralPath "$env:SystemRoot\SysWOW64\d3dx9_43.dll")
    $list = @()
    foreach ($c in (Get-AstraRuntimeCatalog)) {
        $has = if ($c.Match -eq '__dx') { $dx } else { @($names | Where-Object { $_ -match $c.Match }).Count -gt 0 }
        $x = $c.Clone(); $x.Installed = [bool]$has
        $list += $x
    }
    return $list
}

# ---------- Drivers ----------
function Get-AstraDriverLink {
    param([string]$Maker, [string]$Name)
    $t = "$Maker $Name"
    if ($t -match 'NVIDIA') { return 'https://www.nvidia.com/pt-br/drivers/' }
    if ($t -match 'AMD|Radeon|Advanced Micro') { return 'https://www.amd.com/pt/support/download/drivers.html' }
    if ($t -match 'Intel') { return 'https://www.intel.com.br/content/www/br/pt/support/detect.html' }
    if ($t -match 'Realtek') { return 'https://www.realtek.com/Download/Overview' }
    return ('https://www.google.com/search?q=' + [uri]::EscapeDataString("$Name driver download"))
}

function Get-AstraDriverReport {
    Write-AstraLog 'Drivers: lendo dispositivos e versões...'
    $codes = @{ 1 = 'configurado de forma errada'; 3 = 'driver corrompido'; 10 = 'não consegue iniciar'; 18 = 'precisa reinstalar o driver'; 22 = 'desativado'; 24 = 'não está presente ou com defeito'; 28 = 'sem driver instalado'; 31 = 'driver não carregou'; 43 = 'o Windows parou o dispositivo por erro'; 45 = 'desconectado' }
    $problems = @()
    foreach ($d in @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -notin 22, 45 })) {
        $why = if ($codes.ContainsKey([int]$d.ConfigManagerErrorCode)) { $codes[[int]$d.ConfigManagerErrorCode] } else { "erro $($d.ConfigManagerErrorCode)" }
        $problems += @{ Name = $(if ($d.Name) { $d.Name } else { $d.DeviceID }); Why = $why; Code = [int]$d.ConfigManagerErrorCode; Link = (Get-AstraDriverLink $d.Manufacturer $d.Name) }
    }
    $classes = @{ DISPLAY = 'Placa de vídeo'; NET = 'Rede'; MEDIA = 'Áudio'; SYSTEM = 'Chipset'; HDC = 'Armazenamento'; SCSIADAPTER = 'Armazenamento'; BLUETOOTH = 'Bluetooth' }
    $main = @()
    foreach ($d in @(Get-CimInstance Win32_PnPSignedDriver -ErrorAction SilentlyContinue | Where-Object { $_.DeviceClass -and $classes.ContainsKey($_.DeviceClass.ToUpper()) -and $_.DriverProviderName -and $_.DriverProviderName -notmatch '^Microsoft' -and $_.DeviceName })) {
        if ($d.DeviceClass -eq 'SYSTEM' -and $d.DeviceName -notmatch 'AMD|Intel|Chipset|SMBus|PSP|GPIO|Management Engine|Serial IO') { continue }
        if ($d.DeviceClass -eq 'NET' -and ($d.DeviceName -match 'WAN Miniport|Virtual|VPN|TAP|Loopback|Kernel Debug|Tunnel|WireGuard|Wintun|Hyper-V' -or $d.DriverProviderName -match 'WireGuard|Mullvad|OpenVPN|Tailscale')) { continue }
        $date = $null
        try { if ($d.DriverDate) { $date = [datetime]$d.DriverDate } } catch { }
        $age = if ($date) { [int]((Get-Date) - $date).TotalDays } else { -1 }
        $main += @{ Kind = $d.DeviceClass.ToUpper(); Class = $classes[$d.DeviceClass.ToUpper()]; Name = $d.DeviceName; Provider = $d.DriverProviderName; Version = $d.DriverVersion; Date = $(if ($date) { $date.ToString('dd/MM/yyyy') } else { '' }); Age = $age; Link = (Get-AstraDriverLink $d.Manufacturer $d.DeviceName) }
    }
    $seen = @{}
    $main = @($main | Sort-Object { $_.Class }, { $_.Name } | Where-Object { $k = "$($_.Name)|$($_.Version)"; if ($seen.ContainsKey($k)) { $false } else { $seen[$k] = $true; $true } })
    $bb = Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue | Select-Object -First 1
    $board = if ($bb) { "$($bb.Manufacturer) $($bb.Product)".Trim() } else { '' }
    $wu = Get-AstraServiceStartup -Name 'wuauserv'
    Write-AstraLog "Drivers: $($main.Count) principais, $($problems.Count) com problema." 'OK'
    return @{ Problems = @($problems); Main = @($main); Board = $board; BoardLink = $(if ($board) { 'https://www.google.com/search?q=' + [uri]::EscapeDataString("$board drivers download") } else { '' }); WuOff = ($wu -eq 'Disabled') }
}
