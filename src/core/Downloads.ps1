# Astra Cleaner Optimizations - central de downloads (drivers, componentes, jogos, programas)
# Tudo vem da fonte oficial: pelo winget (instalador conferido pelo hash SHA-256 do manifesto da Microsoft)
# ou por download direto do fabricante, com a assinatura digital conferida antes de abrir.

function Get-AstraHardwareTags {
    $tags = @{}
    try {
        foreach ($g in @(Get-CimInstance Win32_VideoController -ErrorAction Stop)) {
            $n = "$($g.Name) $($g.AdapterCompatibility)"
            if ($n -match 'NVIDIA') { $tags['gpu-nvidia'] = $true }
            if ($n -match 'AMD|Radeon|Advanced Micro') { $tags['gpu-amd'] = $true }
            if ($n -match 'Intel') { $tags['gpu-intel'] = $true }
        }
    } catch { }
    try {
        $cpu = Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1
        if ($cpu.Manufacturer -match 'AMD' -or $cpu.Name -match 'AMD|Ryzen') { $tags['cpu-amd'] = $true }
        if ($cpu.Manufacturer -match 'Intel' -or $cpu.Name -match 'Intel') { $tags['cpu-intel'] = $true }
    } catch { }
    return $tags
}

# Catálogo unificado. Method: winget | url | amdchipset | link
function Get-AstraDownloadCatalog {
    param($Tags = @{})
    $list = New-Object System.Collections.Generic.List[object]
    $add = { param($h) $list.Add($h) }
    # ---- Drivers (só aparece o que combina com o seu hardware) ----
    if ($Tags['gpu-nvidia']) {
        & $add @{ Key = 'nvclean'; Name = 'NVCleanstall (driver NVIDIA limpo)'; Cat = 'Drivers'; Group = 'Placa de vídeo NVIDIA'; Method = 'winget'; Winget = 'TechPowerUp.NVCleanstall'; Match = 'NVCleanstall'; Rec = $true; Open = 'NVCleanstall.exe'
            Desc = 'Baixa o driver oficial da NVIDIA e deixa você instalar só o necessário: sem telemetria e sem GeForce Experience. O Astra instala e abre ele para você.' }
    }
    if ($Tags['gpu-amd']) {
        & $add @{ Key = 'amdgpu'; Name = 'AMD Software: Adrenalin (driver Radeon)'; Cat = 'Drivers'; Group = 'Placa de vídeo AMD'; Method = 'link'; Url = 'https://www.amd.com/pt/support/download/drivers.html'; Match = 'AMD Software'; Rec = $true
            Desc = 'A AMD só publica o instalador automático no site dela: o botão abre a página oficial.' }
    }
    if ($Tags['gpu-nvidia'] -or $Tags['gpu-amd']) {
        & $add @{ Key = 'ddu'; Name = 'DDU (remover driver de vídeo por completo)'; Cat = 'Drivers'; Group = 'Placa de vídeo'; Method = 'winget'; Winget = 'Wagnardsoft.DisplayDriverUninstaller'; Match = 'Display Driver Uninstaller'; Rec = $false
            Desc = 'Útil só para trocar de placa ou resolver um driver corrompido. Use no Modo de Segurança.' }
    }
    if ($Tags['cpu-amd']) {
        & $add @{ Key = 'amdchipset'; Name = 'AMD Chipset Software (Ryzen)'; Cat = 'Drivers'; Group = 'Chipset'; Method = 'amdchipset'; Match = 'AMD Chipset Software'; Rec = $true; Signer = 'Advanced Micro Devices'
            Desc = 'Pacote oficial da AMD com os drivers do chipset e o plano de energia Ryzen. Baixado direto de drivers.amd.com, com a assinatura da AMD conferida.' }
    }
    if ($Tags['cpu-intel'] -or $Tags['gpu-intel']) {
        & $add @{ Key = 'inteldsa'; Name = 'Intel Driver & Support Assistant'; Cat = 'Drivers'; Group = 'Chipset'; Method = 'winget'; Winget = 'Intel.IntelDriverAndSupportAssistant'; Match = 'Intel.*Driver.*Support Assistant'; Rec = $true
            Desc = 'Ferramenta oficial da Intel que encontra e instala o chipset, o vídeo integrado, o Wi-Fi e o Bluetooth certos para o seu PC.' }
    }
    # ---- Componentes ----
    $urls = @{
        'Microsoft.VCRedist.2015+.x64' = @('https://aka.ms/vs/17/release/vc_redist.x64.exe', '/install /quiet /norestart')
        'Microsoft.VCRedist.2015+.x86' = @('https://aka.ms/vs/17/release/vc_redist.x86.exe', '/install /quiet /norestart')
        'Microsoft.DirectX' = @('https://download.microsoft.com/download/1/7/1/1718CCC4-6315-4D8E-9543-8E28A4E18C4C/dxwebsetup.exe', '/Q')
    }
    foreach ($c in (Get-AstraRuntimeCatalog)) {
        $h = @{ Key = $c.Id; Name = $c.Name; Cat = 'Componentes'; Group = $c.Group; Method = 'winget'; Winget = $c.Id; Match = $c.Match; Rec = [bool]$c.Rec; Desc = '' }
        if ($urls.ContainsKey($c.Id)) { $h.Url = $urls[$c.Id][0]; $h.Args = $urls[$c.Id][1]; $h.Signer = 'Microsoft' }
        if ($c.Id -eq 'Microsoft.DirectX') { $h.Desc = 'Arquivos antigos do DirectX 9/10/11 (d3dx9_43.dll, xinput1_3.dll...) que muitos jogos ainda pedem. O DirectX 12 já vem no Windows.' }
        & $add $h
    }
    & $add @{ Key = 'Microsoft.EdgeWebView2Runtime'; Name = 'Microsoft Edge WebView2 Runtime'; Cat = 'Componentes'; Group = 'Windows'; Method = 'winget'; Winget = 'Microsoft.EdgeWebView2Runtime'; Match = 'Microsoft Edge WebView2'; Rec = $false
        Url = 'https://go.microsoft.com/fwlink/p/?LinkId=2124703'; Args = '/silent /install'; Signer = 'Microsoft'
        Desc = 'Motor que Discord, Steam, Office, Widgets e vários apps usam para mostrar telas. Instale se removeu junto com o Edge e algum programa parou de abrir.' }
    & $add @{ Key = 'Microsoft.Edge'; Name = 'Microsoft Edge (navegador)'; Cat = 'Programas'; Group = 'Navegadores'; Method = 'winget'; Winget = 'Microsoft.Edge'; Match = '^Microsoft Edge$'; Rec = $false
        Desc = 'Reinstala o Edge. Se você removeu ele pelo Astra, o bloqueio de reinstalação é tirado automaticamente.' }
    # ---- Jogos, programas e ferramentas (catálogo do winget) ----
    foreach ($p in (Get-AstraWingetCatalog)) {
        if ($p.Group -eq 'Componentes') { continue }
        $cat = switch ($p.Group) { 'Jogos' { 'Jogos' } 'Hardware' { 'Ferramentas' } default { 'Programas' } }
        $grp = if ($cat -eq 'Jogos') { 'Lojas e launchers' } else { $p.Group }
        & $add @{ Key = $p.Id; Name = $p.Name; Cat = $cat; Group = $grp; Method = 'winget'; Winget = $p.Id; Match = ''; Rec = $false; Desc = '' }
    }
    foreach ($x in @(
            @{ Key = 'GOG.Galaxy'; Name = 'GOG Galaxy'; Group = 'Lojas e launchers' }
            @{ Key = 'Blizzard.BattleNet'; Name = 'Battle.net'; Group = 'Lojas e launchers' }
            @{ Key = 'Playnite.Playnite'; Name = 'Playnite (biblioteca única de jogos)'; Group = 'Utilitários para jogos' }
            @{ Key = 'CPUID.HWMonitor'; Name = 'HWMonitor'; Group = 'Hardware'; Cat = 'Ferramentas' }
            @{ Key = 'CrystalDewWorld.CrystalDiskMark'; Name = 'CrystalDiskMark'; Group = 'Hardware'; Cat = 'Ferramentas' }
            @{ Key = 'Microsoft.Sysinternals.Autoruns'; Name = 'Autoruns (Sysinternals)'; Group = 'Sistema'; Cat = 'Ferramentas' }
            @{ Key = 'Microsoft.Sysinternals.ProcessExplorer'; Name = 'Process Explorer (Sysinternals)'; Group = 'Sistema'; Cat = 'Ferramentas' }
            @{ Key = 'BleachBit.BleachBit'; Name = 'BleachBit'; Group = 'Sistema'; Cat = 'Ferramentas' }
            @{ Key = 'Resplendence.LatencyMon'; Name = 'LatencyMon (teste de latência de drivers)'; Group = 'Sistema'; Cat = 'Ferramentas' }
        )) {
        $cat = if ($x.Cat) { $x.Cat } else { 'Jogos' }
        & $add @{ Key = $x.Key; Name = $x.Name; Cat = $cat; Group = $x.Group; Method = 'winget'; Winget = $x.Key; Match = ''; Rec = $false; Desc = '' }
    }
    return $list.ToArray()
}

# Nomes e versões de tudo que está em "Programas e Recursos" (inclui componentes ocultos)
function Get-AstraUninstallNames {
    $map = @{}
    $roots = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
    foreach ($root in $roots) {
        $r = Get-AstraRegBase $root
        try {
            $key = $r.Base.OpenSubKey($r.SubKey, $false)
            if ($key) {
                try {
                    foreach ($sub in $key.GetSubKeyNames()) {
                        $k = $key.OpenSubKey($sub, $false)
                        if (-not $k) { continue }
                        try { $n = [string]$k.GetValue('DisplayName'); if ($n) { $map[$n] = [string]$k.GetValue('DisplayVersion') } } finally { $k.Close() }
                    }
                } finally { $key.Close() }
            }
        } finally { $r.Base.Close() }
    }
    return $map
}

# Procura a versão mais nova do AMD Chipset Software no site oficial
function Get-AstraAmdChipsetLatest {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $pages = 'https://www.amd.com/en/support/downloads/drivers.html/chipsets/am4/b550.html', 'https://www.amd.com/en/support/downloads/drivers.html/chipsets/am5/x670.html'
    $best = $null
    foreach ($p in $pages) {
        try {
            $wc = New-Object Net.WebClient
            $wc.Headers['User-Agent'] = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36'
            $html = $wc.DownloadString($p)
            $wc.Dispose()
            foreach ($m in [regex]::Matches($html, 'https://drivers\.amd\.com/drivers/amd_chipset_software_(\d+(?:\.\d+){2,3})\.exe')) {
                $v = [version]$m.Groups[1].Value
                if (-not $best -or $v -gt $best.V) { $best = @{ V = $v; Version = $m.Groups[1].Value; Url = $m.Value } }
            }
            if ($best) { break }
        } catch { Write-AstraLog "Site da AMD: $($_.Exception.Message)" 'AVISO' }
    }
    return $best
}

function Compare-AstraVersion {
    param([string]$Installed, [string]$Latest)
    try {
        $a = [version](($Installed -replace '[^\d\.]', '') -replace '^(\d+\.\d+\.\d+\.\d+).*', '$1')
        $b = [version](($Latest -replace '[^\d\.]', '') -replace '^(\d+\.\d+\.\d+\.\d+).*', '$1')
        return $a.CompareTo($b)
    } catch { return 0 }
}

# Status: installed | outdated | missing
function Get-AstraDownloadStatus {
    Write-AstraLog 'Downloads: verificando o que já está instalado...'
    $tags = Get-AstraHardwareTags
    $cat = @(Get-AstraDownloadCatalog -Tags $tags)
    $names = Get-AstraUninstallNames
    $dx = (Test-Path -LiteralPath "$env:SystemRoot\System32\d3dx9_43.dll") -and (Test-Path -LiteralPath "$env:SystemRoot\SysWOW64\d3dx9_43.dll")
    # winget list mostra o que está instalado (pelo Id) e se há versão nova
    $wl = @{}
    $wingetOk = (Test-AstraWinget).State -eq 'ok'
    if ($wingetOk) {
        Write-AstraLog 'Downloads: comparando versões pelo winget (pode levar alguns segundos)...'
        try {
            $r = Invoke-AstraWinget @('list', '--source', 'winget', '--accept-source-agreements', '--disable-interactivity')
            foreach ($c in (ConvertFrom-AstraWingetTable $r.Lines)) {
                if ($c.Count -lt 3 -or -not $c[1] -or $c[1] -match '\s') { continue }
                $avail = if ($c.Count -ge 5) { $c[3] } else { '' }
                if ($avail -eq 'winget') { $avail = '' }
                $wl[$c[1]] = @{ Version = $c[2]; Available = $avail }
            }
        } catch { Write-AstraLog "winget list: $($_.Exception.Message)" 'AVISO' }
    }
    $out = New-Object System.Collections.Generic.List[object]
    foreach ($it in $cat) {
        $x = $it.Clone()
        $x.Status = 'missing'; $x.Version = ''; $x.Latest = ''
        if ($x.Winget -and $wl.ContainsKey($x.Winget)) {
            $x.Status = 'installed'; $x.Version = $wl[$x.Winget].Version
            if ($wl[$x.Winget].Available) { $x.Status = 'outdated'; $x.Latest = $wl[$x.Winget].Available }
        }
        if ($x.Status -eq 'missing') {
            if ($x.Match -eq '__dx') { if ($dx) { $x.Status = 'installed' } }
            elseif ($x.Match) {
                foreach ($n in $names.Keys) { if ($n -match $x.Match) { $x.Status = 'installed'; $x.Version = $names[$n]; break } }
            }
        }
        if ($x.Method -eq 'amdchipset') {
            $latest = Get-AstraAmdChipsetLatest
            if ($latest) {
                $x.Latest = $latest.Version; $x.Url = $latest.Url
                if ($x.Status -eq 'installed' -and $x.Version -and (Compare-AstraVersion $x.Version $latest.Version) -lt 0) { $x.Status = 'outdated' }
            }
        }
        $out.Add($x)
    }
    $miss = @($out | Where-Object { $_.Rec -and $_.Status -eq 'missing' }).Count
    $old = @($out | Where-Object { $_.Status -eq 'outdated' }).Count
    Write-AstraLog "Downloads: $miss recomendado(s) faltando, $old com versão nova." 'OK'
    return @{ Items = $out.ToArray(); Winget = $wingetOk; Tags = $tags }
}

# ---------- Assinatura digital ----------
function Test-AstraSignature {
    param([string]$Path, [string]$Signer)
    $s = Get-AuthenticodeSignature -LiteralPath $Path
    $cn = ''
    if ($s.SignerCertificate) { $cn = ($s.SignerCertificate.Subject -split ',')[0] -replace '^CN=', '' -replace '"', '' }
    $ok = ($s.Status -eq 'Valid') -and (-not $Signer -or $s.SignerCertificate.Subject -match $Signer)
    return @{ Ok = $ok; Status = [string]$s.Status; Signer = $cn }
}

# ---------- Fila de downloads (runspace próprio, roda em paralelo com o resto do app) ----------
$Script:AstraDlWorker = @'
$wingetExe = $null
function Set-DlState { param($It, [string]$State, [string]$Msg) $It.State = $State; if ($null -ne $Msg) { $It.Msg = $Msg }; $AstraSync.DlRev++ }
function Stop-DlTree { param([int]$ProcId) try { & taskkill.exe /T /F /PID $ProcId 2>&1 | Out-Null } catch { } }
function Get-DlBytes { param([string]$N, [string]$U) $v = [double]($N -replace ',', '.'); switch ($U) { 'KB' { $v * 1KB } 'MB' { $v * 1MB } 'GB' { $v * 1GB } default { $v } } }
function Update-DlSpeed {
    param($It, [double]$Done)
    $now = [DateTime]::UtcNow
    if (-not $It.T0) { $It.T0 = $now; $It.B0 = $Done; return }
    $dt = ($now - $It.T0).TotalSeconds
    if ($dt -ge 0.7) {
        $inst = ($Done - $It.B0) / $dt
        $It.Speed = if ($It.Speed) { 0.6 * $It.Speed + 0.4 * $inst } else { $inst }
        $It.T0 = $now; $It.B0 = $Done
        if ($It.Speed -gt 1 -and $It.Total -gt 0) { $It.Eta = [int](($It.Total - $Done) / $It.Speed) } else { $It.Eta = -1 }
    }
    $It.Done = $Done
    $AstraSync.DlRev++
}

function Invoke-DlWinget {
    param($It)
    if (-not $wingetExe) {
        $t = Test-AstraWinget
        if ($t.State -ne 'ok') { throw 'O winget não está funcionando. Abra Programas e use Instalar winget.' }
        $script:wingetExe = $t.Path
    }
    $verb = if ($It.Upgrade) { 'upgrade' } else { 'install' }
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $wingetExe
    $psi.Arguments = "$verb --id `"$($It.Winget)`" -e --silent --accept-package-agreements --accept-source-agreements --disable-interactivity"
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $false
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
    $p = [Diagnostics.Process]::Start($psi)
    $It.Pid = $p.Id
    $sr = $p.StandardOutput
    $last = ''
    while ($true) {
        $task = $sr.ReadLineAsync()
        while (-not $task.Wait(250)) {
            if ($It.Cancel) { Stop-DlTree $p.Id; throw 'cancelado' }
        }
        $line = $task.Result
        if ($null -eq $line) { break }
        if ($It.Cancel) { Stop-DlTree $p.Id; throw 'cancelado' }
        $l = $line.Trim()
        if (-not $l) { continue }
        $m = [regex]::Match($l, '([\d\.,]+)\s*(KB|MB|GB)\s*/\s*([\d\.,]+)\s*(KB|MB|GB)')
        if ($m.Success) {
            if ($It.State -ne 'baixando') { Set-DlState $It 'baixando' 'Baixando pelo winget...' }
            $It.Total = Get-DlBytes $m.Groups[3].Value $m.Groups[4].Value
            Update-DlSpeed $It (Get-DlBytes $m.Groups[1].Value $m.Groups[2].Value)
            continue
        }
        if ($l -match '^[\s\-\\|/█▒]+$' -or $l -match '^\d+%$') { continue }
        if ($l -match 'hash.*(verified|verificad|conferid)|(verified|verificad).*hash') { $It.Sig = 'Hash SHA-256 conferido pelo winget'; $AstraSync.DlRev++ }
        if ($l -match 'Starting package install|Iniciando.*instala|Installing|Instalando') { $It.Done = $It.Total; Set-DlState $It 'instalando' 'Instalando em modo silencioso...' }
        $last = $l
    }
    $p.WaitForExit()
    $code = $p.ExitCode
    if ($code -ne 0) {
        # -1978335189 = nenhuma atualização aplicável / já instalado
        if ($code -eq -1978335189 -or $code -eq -1978335135) { return 'Já estava na versão mais nova.' }
        throw "$last (código $code)"
    }
    return 'Instalado.'
}

function Invoke-DlUrl {
    param($It)
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    # Pasta protegida: só administradores escrevem, então o arquivo conferido é o mesmo que roda
    $dir = Get-AstraSecureDir -Name ('dl-' + ($It.Key -replace '[^\w\.-]', '_'))
    $url = $It.Url
    if ($It.Method -eq 'amdchipset' -and -not $url) {
        Set-DlState $It 'baixando' 'Procurando a versão mais nova no site da AMD...'
        $l = Get-AstraAmdChipsetLatest
        if (-not $l) { throw 'Não consegui ler o site da AMD agora. Tente de novo mais tarde.' }
        $url = $l.Url
    }
    $name = [IO.Path]::GetFileName(([uri]$url).AbsolutePath)
    if (-not $name -or $name -notmatch '\.(exe|msi)$') { $name = ($It.Key -replace '[^\w\.-]', '_') + '.exe' }
    $file = Join-Path $dir $name
    $req = [Net.HttpWebRequest]::Create($url)
    $req.UserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36'
    if ($url -match 'amd\.com') { $req.Referer = 'https://www.amd.com/' }
    $req.AllowAutoRedirect = $true
    $req.Timeout = 30000
    $resp = $req.GetResponse()
    $It.Total = [double]$resp.ContentLength
    Set-DlState $It 'baixando' 'Baixando direto do fabricante...'
    $in = $resp.GetResponseStream()
    $fs = [IO.File]::Create($file)
    $buf = New-Object byte[] 65536
    $done = 0.0
    try {
        while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) {
            if ($It.Cancel) { throw 'cancelado' }
            $fs.Write($buf, 0, $n)
            $done += $n
            Update-DlSpeed $It $done
        }
    } catch {
        $fs.Close(); $in.Close(); $resp.Close()
        Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
        throw
    }
    $fs.Close(); $in.Close(); $resp.Close()
    $It.Done = $done
    Set-DlState $It 'verificando' 'Conferindo a assinatura digital...'
    $sig = Test-AstraSignature -Path $file -Signer $It.Signer
    if (-not $sig.Ok) {
        Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
        $who = if ($sig.Signer) { "assinado por $($sig.Signer)" } else { 'sem assinatura' }
        throw "Assinatura digital não confere ($who, estado $($sig.Status)). Por segurança o Astra NÃO abriu o arquivo e apagou o download."
    }
    $It.Sig = "Assinatura digital válida: $($sig.Signer)"
    Write-AstraLog "  $($It.Name): assinatura válida de $($sig.Signer)." 'OK'
    Set-DlState $It 'instalando' $(if ($It.Args) { 'Instalando em modo silencioso...' } else { 'O instalador abriu: siga os passos dele.' })
    $sp = @{ FilePath = $file; PassThru = $true; Wait = $true }
    if ($It.Args) { $sp.ArgumentList = $It.Args }
    $p = Start-Process @sp
    $code = $p.ExitCode
    Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
    if ($code -ne 0 -and $code -ne 3010 -and $code -ne 1641) { throw "O instalador terminou com código $code." }
    if ($code -eq 3010 -or $code -eq 1641) { return 'Instalado. Reinicie o PC para concluir.' }
    return 'Instalado.'
}

function Open-DlTool {
    param([string]$Exe)
    foreach ($root in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, "$env:LOCALAPPDATA\Programs")) {
        if (-not $root -or -not (Test-Path -LiteralPath $root)) { continue }
        $f = Get-ChildItem -LiteralPath $root -Filter $Exe -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($f) { Start-Process -FilePath $f.FullName; return $true }
    }
    return $false
}

while (-not $AstraSync.Stop) {
    $it = $null
    if (-not $AstraSync.DlQueue.TryDequeue([ref]$it)) { Start-Sleep -Milliseconds 250; continue }
    if ($it.Cancel) { Set-DlState $it 'cancelado' 'Cancelado.'; continue }
    $it.Started = [DateTime]::Now
    Write-AstraLog "Download: $($it.Name)..."
    try {
        $useUrl = $true
        if ($it.Method -eq 'winget') { $useUrl = [bool]($it.Url -and (Test-AstraWinget).State -ne 'ok') }
        Set-DlState $it 'baixando' 'Começando...'
        $msg = if ($useUrl) { Invoke-DlUrl $it } else { Invoke-DlWinget $it }
        if ($it.Open) { if (Open-DlTool $it.Open) { $msg += ' Abri o programa para você.' } }
        Set-DlState $it 'ok' $msg
        Write-AstraLog "  $($it.Name): $msg" 'OK'
    } catch {
        $e = $_.Exception.Message
        if ($e -match 'cancelado' -or $it.Cancel) { Set-DlState $it 'cancelado' 'Cancelado.'; Write-AstraLog "  $($it.Name): cancelado." 'AVISO' }
        else { Set-DlState $it 'erro' $e; Write-AstraLog "  $($it.Name): $e" 'ERRO' }
    }
    $AstraSync.DlChanged = $true
}
'@

function New-AstraRunspace {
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
    return $rs
}

function Start-AstraDownloadWorker {
    if ($Script:DlWorker) { return }
    try {
        $Script:Sync.DlQueue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
        $Script:Sync.DlItems = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
        $Script:Sync.DlRev = 0
        $Script:Sync.DlChanged = $false
        $rs = New-AstraRunspace
        $ps = [powershell]::Create()
        $ps.Runspace = $rs
        [void]$ps.AddScript($Script:AstraDlWorker)
        $Script:DlWorker = @{ PS = $ps; RS = $rs; Handle = $ps.BeginInvoke() }
    } catch { Write-AstraLog "Fila de downloads indisponível: $($_.Exception.Message)" 'ERRO' }
}

function Stop-AstraDownloadWorker {
    if (-not $Script:DlWorker) { return }
    foreach ($it in @($Script:Sync.DlItems)) { $it.Cancel = $true }
    try { [void]$Script:DlWorker.Handle.AsyncWaitHandle.WaitOne(3000); $Script:DlWorker.PS.Dispose(); $Script:DlWorker.RS.Dispose() } catch { }
}

# Coloca um item na fila. Devolve o item (hashtable sincronizada que a interface acompanha)
function Add-AstraDownload {
    param([hashtable]$Item, [switch]$Upgrade)
    Start-AstraDownloadWorker
    if ($Item.Key -eq 'Microsoft.Edge') { try { Set-AstraEdgeBlock $false } catch { } }
    foreach ($q in @($Script:Sync.DlItems)) {
        if ($q.Key -eq $Item.Key -and $q.State -in 'fila', 'baixando', 'verificando', 'instalando') { return $q }
    }
    $it = [hashtable]::Synchronized(@{})
    foreach ($k in $Item.Keys) { $it[$k] = $Item[$k] }
    $it.Upgrade = [bool]$Upgrade -or ($Item.Status -eq 'outdated')
    $Script:DlCounter = [int]$Script:DlCounter + 1
    $it.Qid = $Script:DlCounter
    $it.State = 'fila'; $it.Msg = 'Na fila'; $it.Done = 0.0; $it.Total = 0.0; $it.Speed = 0.0; $it.Eta = -1; $it.Cancel = $false; $it.Sig = ''
    [void]$Script:Sync.DlItems.Add($it)
    $Script:Sync.DlQueue.Enqueue($it)
    $Script:Sync.DlRev++
    return $it
}
