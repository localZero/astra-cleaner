# Astra Cleaner Optimizations - FIXS: consertos prontos para jogos específicos
# Minecraft Bedrock (Minecraft for Windows): desde a versão 1.21.120 ele é um jogo GDK (pasta C:\XboxGames)
# e depende de vários apps e serviços da Microsoft. Aqui o Astra verifica cada um e conserta o que estiver faltando.
# Todas as funções têm "Astra" no nome para ficarem disponíveis nos runspaces de trabalho.

# Apps da Microsoft que o Minecraft usa. Need: req = sem ele não abre/não entra na conta; rec = recomendado; opt = opcional
function Get-AstraBedrockPackages {
    return @(
        @{ Name = 'Microsoft.WindowsStore'; Title = 'Microsoft Store'; StoreId = ''; Need = 'req'; What = 'Baixa, atualiza e confere a licença do Minecraft.' }
        @{ Name = 'Microsoft.DesktopAppInstaller'; Title = 'Instalador de Aplicativos (winget)'; StoreId = '9NBLGGH4NNS1'; Need = 'req'; What = 'Usado pelo Astra para instalar o que estiver faltando.' }
        @{ Name = 'Microsoft.GamingServices'; Title = 'Gaming Services'; StoreId = '9MWPM2CQNLHN'; Need = 'req'; What = 'Base de todo jogo da Microsoft no PC. Sem ele o Minecraft não instala, não atualiza ou dá "falta um componente necessário". O Astra instala e repara com a ferramenta oficial da Xbox, sem precisar da Microsoft Store.' }
        @{ Name = 'Microsoft.XboxIdentityProvider'; Title = 'Xbox Identity Provider'; StoreId = '9WZDNCRD1HKW'; Need = 'req'; What = 'Faz o login da conta Microsoft/Xbox dentro do jogo (Realms, servidores, amigos e Marketplace).' }
        @{ Name = 'Microsoft.Xbox.TCUI'; Title = 'Xbox TCUI'; StoreId = '9NKNC0LD5NN6'; Need = 'rec'; What = 'Telas de perfil, amigos e convites da Xbox dentro do jogo.' }
        @{ Name = 'Microsoft.GamingApp'; Title = 'App Xbox'; StoreId = '9MV0B5HZVK9Z'; Need = 'opt'; What = 'Opcional: o Minecraft não depende do app Xbox, só do Gaming Services. Ele serve apenas como outro jeito de instalar o jogo.' }
        @{ Name = 'Microsoft.4297127D64EC6'; Title = 'Minecraft Launcher'; StoreId = '9PGW18NPBZV5'; Need = 'opt'; What = 'Launcher oficial (Java e Bedrock). Opcional: o Bedrock também abre pelo menu Iniciar.' }
    )
}

# Serviços do Windows. Want = como devem iniciar (padrão do Windows)
function Get-AstraBedrockServices {
    return @(
        @{ Name = 'GamingServices'; Title = 'Gaming Services'; Want = 'Automatic'; Need = 'req'; Pkg = $true }
        @{ Name = 'GamingServicesNet'; Title = 'Gaming Services (rede)'; Want = 'Automatic'; Need = 'req'; Pkg = $true }
        @{ Name = 'XblAuthManager'; Title = 'Autenticação Xbox Live'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'XblGameSave'; Title = 'Salvamento de jogos Xbox Live'; Want = 'Manual'; Need = 'rec' }
        @{ Name = 'XboxNetApiSvc'; Title = 'Rede Xbox Live (multiplayer)'; Want = 'Manual'; Need = 'rec' }
        @{ Name = 'XboxGipSvc'; Title = 'Acessórios Xbox (controles)'; Want = 'Manual'; Need = 'opt' }
        @{ Name = 'GameInputSvc'; Title = 'GameInput (teclado, mouse e controle)'; Want = 'Manual'; Need = 'rec'; Pkg = $true }
        @{ Name = 'wlidsvc'; Title = 'Assistente de entrada da conta Microsoft'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'TokenBroker'; Title = 'Gerenciador de contas da Web'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'InstallService'; Title = 'Instalação da Microsoft Store'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'ClipSVC'; Title = 'Licenças da Store (ClipSVC)'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'LicenseManager'; Title = 'Gerenciador de licenças'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'AppXSvc'; Title = 'Implantação de apps (AppX)'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'StorSvc'; Title = 'Armazenamento (onde os jogos são instalados)'; Want = 'Manual'; Need = 'rec' }
        @{ Name = 'wuauserv'; Title = 'Windows Update (a Store depende dele)'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'BITS'; Title = 'Transferência em segundo plano (BITS)'; Want = 'Manual'; Need = 'req' }
        @{ Name = 'DoSvc'; Title = 'Otimização de Entrega (downloads da Store)'; Want = 'AutomaticDelayed'; Need = 'req' }
        @{ Name = 'mpssvc'; Title = 'Firewall do Windows (serviço)'; Want = 'Automatic'; Need = 'req' }
        @{ Name = 'iphlpsvc'; Title = 'Auxiliar IP (conexão do multiplayer)'; Want = 'Automatic'; Need = 'opt' }
        @{ Name = 'W32Time'; Title = 'Horário do Windows'; Want = 'Manual'; Need = 'rec' }
    )
}

# Políticas que bloqueiam a Store, o Windows Update ou a conta Microsoft
function Get-AstraBedrockPolicies {
    return @(
        @{ Id = 'RemoveWindowsStore'; Path = 'HKLM\SOFTWARE\Policies\Microsoft\WindowsStore'; Name = 'RemoveWindowsStore'; Bad = @(1); Title = 'Microsoft Store bloqueada por política' }
        @{ Id = 'DisableStoreApps'; Path = 'HKLM\SOFTWARE\Policies\Microsoft\WindowsStore'; Name = 'DisableStoreApps'; Bad = @(1); Title = 'Apps da Store desativados por política' }
        @{ Id = 'NoWUInternet'; Path = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'DoNotConnectToWindowsUpdateInternetLocations'; Bad = @(1); Title = 'Store sem acesso aos servidores de download' }
        @{ Id = 'DisableWUAccess'; Path = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'DisableWindowsUpdateAccess'; Bad = @(1); Title = 'Windows Update bloqueado por política' }
        @{ Id = 'DOBypass'; Path = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'; Name = 'DODownloadMode'; Bad = @(100); Title = 'Otimização de Entrega em modo "Bypass"' }
        @{ Id = 'MsaDisabled'; Path = 'HKLM\SOFTWARE\Policies\Microsoft\MicrosoftAccount'; Name = 'DisableUserAuth'; Bad = @(1); Title = 'Login com conta Microsoft desativado' }
        @{ Id = 'NoConnectedUser'; Path = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'; Name = 'NoConnectedUser'; Bad = @(3); Title = 'Contas Microsoft bloqueadas no Windows' }
    )
}

function Get-AstraBedrockHostsPattern {
    return '(^|\.)(xboxlive\.com|xbox\.com|live\.com|live\.net|microsoftonline\.com|minecraft\.net|minecraftservices\.com|minecraft-services\.net|mojang\.com|playfab\.com|playfabapi\.com|storeedgefd\.dsx\.mp\.microsoft\.com|displaycatalog\.mp\.microsoft\.com|licensing\.mp\.microsoft\.com|delivery\.mp\.microsoft\.com|xsts\.auth\.xboxlive\.com|gamepass\.com)$'
}

function Get-AstraBedrockHostsLines {
    $file = Join-Path $env:windir 'System32\drivers\etc\hosts'
    $hits = @()
    if (-not (Test-Path -LiteralPath $file)) { return $hits }
    $pat = Get-AstraBedrockHostsPattern
    foreach ($l in @(Get-Content -LiteralPath $file -ErrorAction SilentlyContinue)) {
        $t = ([string]$l).Trim()
        if (-not $t -or $t.StartsWith('#')) { continue }
        $parts = @(($t -split '#')[0].Trim() -split '\s+' | Where-Object { $_ })
        if ($parts.Count -lt 2) { continue }
        foreach ($h in $parts[1..($parts.Count - 1)]) { if ($h -match $pat) { $hits += $h } }
    }
    return @($hits | Select-Object -Unique)
}

function Get-AstraBedrockAppx {
    param([string]$Name)
    $p = $null
    try { $p = @(Get-AppxPackage -Name $Name -ErrorAction Stop) } catch { }
    if (-not $p) { try { $p = @(Get-AppxPackage -AllUsers -Name $Name -ErrorAction Stop) } catch { } }
    return @($p | Where-Object { $_ } | Sort-Object Version -Descending) | Select-Object -First 1
}

# Diferença do relógio do PC para o time.windows.com, em segundos (null se não deu para medir)
function Get-AstraClockOffset {
    try {
        $out = @(& w32tm.exe /stripchart /computer:time.windows.com /dataonly /samples:1 2>&1 | ForEach-Object { [string]$_ })
        foreach ($l in $out) {
            if ($l -match ',\s*([+-]?\d+[\.,]\d+)s') { return [math]::Abs([double]($Matches[1] -replace ',', '.')) }
        }
    } catch { }
    return $null
}

function Find-AstraMinecraftBedrock {
    $pkg = $null
    foreach ($n in 'Microsoft.MinecraftUWP', 'Microsoft.MinecraftWindowsBeta') { if (-not $pkg) { $pkg = Get-AstraBedrockAppx $n } }
    $dirs = @()
    foreach ($d in @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue)) {
        foreach ($sub in 'XboxGames\Minecraft for Windows', 'XboxGames\Minecraft Preview for Windows') {
            $p = Join-Path $d.Root $sub
            if (Test-Path -LiteralPath $p) { $dirs += $p }
        }
    }
    $gdk = $false
    if ($dirs.Count) { $gdk = $true }
    elseif ($pkg -and $pkg.InstallLocation -match 'XboxGames|WindowsApps\\MSIXVC') { $gdk = $true }
    return @{ Installed = [bool]($pkg -or $dirs.Count); Version = $(if ($pkg) { [string]$pkg.Version } else { '' }); Gdk = $gdk; Dirs = $dirs; Preview = [bool]($pkg -and $pkg.Name -match 'Beta') }
}

# Lê tudo e devolve a lista de itens (cada um com Id, Grupo, nível e se dá para consertar)
function Get-AstraBedrockState {
    Write-AstraLog 'FIXS: verificando o que o Minecraft Bedrock precisa...'
    $items = New-Object System.Collections.ArrayList
    $add = { param($h) [void]$items.Add($h) }

    # Jogo
    $mc = Find-AstraMinecraftBedrock
    $build = 0
    try { $build = [int](Get-AstraRegValue -Path 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name 'CurrentBuildNumber').Value } catch { }
    & $add @{ Id = 'winver'; Group = 'Jogo'; Title = 'Versão do Windows'; Level = $(if ($build -ge 19041) { 'ok' } else { 'bad' }); Detail = $(if ($build -ge 19041) { "Build ${build}: compatível com o Minecraft for Windows." } else { "Build ${build}: o Minecraft for Windows pede o Windows 10 versão 2004 (build 19041) ou mais novo. Atualize pelo Windows Update." }); Fix = $false }
    if ($mc.Installed) {
        $d = "Instalado$(if ($mc.Version) { " (versão $($mc.Version))" })$(if ($mc.Preview) { ', Preview' })."
        if ($mc.Dirs.Count) { $d += " Pasta: $($mc.Dirs[0])." }
        if (-not $mc.Gdk) { $d += ' É a versão antiga (UWP): a Microsoft trocou o Bedrock para o formato novo (GDK) na 1.21.120. Atualize pela Microsoft Store.' }
        & $add @{ Id = 'game'; Group = 'Jogo'; Title = 'Minecraft for Windows (Bedrock)'; Level = $(if ($mc.Gdk) { 'ok' } else { 'warn' }); Detail = $d; Fix = $false; Open = $true }
    } else {
        & $add @{ Id = 'game'; Group = 'Jogo'; Title = 'Minecraft for Windows (Bedrock)'; Level = 'info'; Detail = 'Não encontrei o jogo instalado. Conserte os itens abaixo primeiro e depois instale pela Microsoft Store (ou pelo Minecraft Launcher).'; Fix = $false; Store = '9NBLGGH2JHXJ' }
    }

    # Apps da Microsoft
    $wg = $null
    foreach ($p in (Get-AstraBedrockPackages)) {
        $pk = Get-AstraBedrockAppx $p.Name
        $lv = 'ok'; $det = "$($p.What)"
        if ($pk) {
            $det += " Versão $($pk.Version)."
            if ([string]$pk.Status -and [string]$pk.Status -ne 'Ok') { $lv = 'bad'; $det += " O Windows marca o pacote como danificado ($($pk.Status)): o Astra registra de novo." }
            if ($p.Name -eq 'Microsoft.DesktopAppInstaller') {
                $wg = Test-AstraWinget
                if ($wg.State -ne 'ok') { $lv = 'bad'; $det += ' O comando winget não está funcionando: o Astra repara.' }
            }
        } else {
            $lv = switch ($p.Need) { 'req' { 'bad' } 'rec' { 'warn' } default { 'info' } }
            $det += ' Não está instalado.'
        }
        # Opcionais só aparecem como informação: o Astra não instala sozinho
        & $add @{ Id = "pkg:$($p.Name)"; Group = 'Apps da Microsoft'; Title = $p.Title; Level = $lv; Detail = $det; Fix = ($lv -in 'bad', 'warn'); Store = $(if ($lv -eq 'info' -and $p.StoreId) { $p.StoreId } else { $null }) }
    }

    # Componentes
    $names = Get-AstraUninstallNames
    $hasGi = [bool](@($names.Keys | Where-Object { $_ -match '^Microsoft GameInput' }).Count) -or [bool](Get-Service -Name 'GameInputSvc' -ErrorAction SilentlyContinue)
    & $add @{ Id = 'gameinput'; Group = 'Componentes'; Title = 'Microsoft GameInput'; Level = $(if ($hasGi) { 'ok' } else { 'warn' }); Detail = $(if ($hasGi) { 'Instalado. É o que o Minecraft usa para ler teclado, mouse e controle.' } else { 'Não encontrado. O Minecraft tenta instalar sozinho ao abrir e às vezes trava em "Instalando dependências". O Astra instala pelo winget.' }); Fix = (-not $hasGi) }
    foreach ($arch in 'x64', 'x86') {
        $has = [bool](@($names.Keys | Where-Object { $_ -match "Visual C\+\+ (2015-20\d\d|v14).*$arch" }).Count)
        & $add @{ Id = "vc:$arch"; Group = 'Componentes'; Title = "Visual C++ 2015-2022 ($arch)"; Level = $(if ($has) { 'ok' } else { 'warn' }); Detail = $(if ($has) { 'Instalado.' } else { 'Não instalado. Vários componentes de jogo da Microsoft dependem dele. O Astra baixa do site da Microsoft e confere a assinatura.' }); Fix = (-not $has) }
    }
    $vcl = @()
    try { $vcl = @(Get-AppxPackage -AllUsers -Name 'Microsoft.VCLibs.140.00.UWPDesktop' -ErrorAction Stop | Where-Object { [string]$_.Architecture -match 'X64' }) } catch { try { $vcl = @(Get-AppxPackage -Name 'Microsoft.VCLibs.140.00.UWPDesktop' -ErrorAction Stop) } catch { } }
    & $add @{ Id = 'vclibs'; Group = 'Componentes'; Title = 'VCLibs para apps (Microsoft.VCLibs.140.00)'; Level = $(if ($vcl.Count) { 'ok' } else { 'warn' }); Detail = $(if ($vcl.Count) { 'Instalado.' } else { 'Biblioteca que o Launcher e apps da Store usam. Não encontrada: o Astra instala o pacote oficial da Microsoft.' }); Fix = (-not $vcl.Count) }

    # Serviços
    foreach ($s in (Get-AstraBedrockServices)) {
        $st = Get-AstraServiceStartup -Name $s.Name
        if ($null -eq $st) {
            if ($s.Pkg) { continue }   # vem junto com o pacote (já aparece acima)
            & $add @{ Id = "svc:$($s.Name)"; Group = 'Serviços do Windows'; Title = $s.Title; Level = 'warn'; Detail = "O serviço $($s.Name) não existe neste Windows (pode ter sido removido por algum otimizador). Se o jogo não abrir, use Reparar o Windows em Ferramentas."; Fix = $false }
            continue
        }
        $lv = 'ok'; $det = "$($s.Name): " + $(switch ($st) { 'Automatic' { 'automático' } 'AutomaticDelayed' { 'automático (atraso)' } 'Manual' { 'manual' } 'Disabled' { 'DESATIVADO' } default { $st } })
        if ($st -eq 'Disabled') { $lv = $(if ($s.Need -eq 'req') { 'bad' } else { 'warn' }); $det += '. Precisa estar ligado para o Minecraft funcionar direito.' }
        elseif ($s.Want -match '^Automatic' -and $st -eq 'Manual') { $lv = 'warn'; $det += '. O padrão do Windows é automático; em manual a Store e os jogos podem dizer que o Gaming Services não está rodando.' }
        & $add @{ Id = "svc:$($s.Name)"; Group = 'Serviços do Windows'; Title = $s.Title; Level = $lv; Detail = $det; Fix = ($lv -ne 'ok') }
    }

    # Bloqueios
    foreach ($p in (Get-AstraBedrockPolicies)) {
        $v = Get-AstraRegValue -Path $p.Path -Name $p.Name
        if ($v.Exists -and (@($p.Bad) -contains [int]$v.Value)) {
            & $add @{ Id = "pol:$($p.Id)"; Group = 'Bloqueios'; Title = $p.Title; Level = 'bad'; Detail = "Política $($p.Name) = $($v.Value) em $($p.Path). Costuma vir de otimizadores ou scripts de debloat. O Astra faz backup e remove."; Fix = $true }
        }
    }
    $hl = @(Get-AstraBedrockHostsLines)
    & $add @{ Id = 'hosts'; Group = 'Bloqueios'; Title = 'Arquivo hosts'; Level = $(if ($hl.Count) { 'bad' } else { 'ok' }); Detail = $(if ($hl.Count) { "Bloqueia $($hl.Count) endereço(s) que o Minecraft, a Xbox ou a Store usam: $((@($hl) | Select-Object -First 6) -join ', ')$(if ($hl.Count -gt 6) { '...' }). Isso impede o login e o download. O Astra faz backup e desativa só essas linhas." } else { 'Nenhum endereço da Xbox, Minecraft ou Store bloqueado.' }); Fix = [bool]$hl.Count }
    $off = Get-AstraClockOffset
    if ($null -eq $off) {
        & $add @{ Id = 'clock'; Group = 'Bloqueios'; Title = 'Relógio do PC'; Level = 'info'; Detail = 'Não deu para comparar com o horário da internet (sem conexão ou bloqueado). Relógio errado faz o login da Xbox falhar.'; Fix = $true }
    } else {
        & $add @{ Id = 'clock'; Group = 'Bloqueios'; Title = 'Relógio do PC'; Level = $(if ($off -gt 120) { 'bad' } else { 'ok' }); Detail = $(if ($off -gt 120) { "Está $([math]::Round($off)) segundos fora do horário certo. Com o relógio errado o login da conta Microsoft/Xbox falha. O Astra sincroniza." } else { 'Certo (diferença de ' + [math]::Round($off, 1) + ' s).' }); Fix = ($off -gt 120) }
    }

    $bad = @($items | Where-Object { $_.Level -eq 'bad' }).Count
    $warn = @($items | Where-Object { $_.Level -eq 'warn' }).Count
    Write-AstraLog "FIXS: Minecraft Bedrock verificado ($bad problema(s), $warn aviso(s))." $(if ($bad) { 'AVISO' } else { 'OK' })
    return @{ Items = $items.ToArray(); Game = $mc; Bad = $bad; Warn = $warn; Ext = @((Get-AstraState).applied | Where-Object { $_.id -eq 'ext-xbox' }).Count -gt 0 }
}

# ---------- Consertos ----------
function Get-AstraBedrockBackupDir {
    $d = Join-Path (Get-AstraDataPath) 'backups'
    if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
    return $d
}

# Roda um comando como SYSTEM por uma tarefa agendada temporária. Alguns serviços
# (Otimização de Entrega, Windows Update travado por "bloqueadores") recusam até o administrador.
# O script fica na pasta protegida do Astra, onde só administradores escrevem.
function Invoke-AstraAsSystem {
    param([Parameter(Mandatory)][string]$Script, [int]$TimeoutSec = 90)
    $dir = Get-AstraSecureDir -Name 'system'
    $ps1 = Join-Path $dir 'run.ps1'
    $log = Join-Path $dir 'out.txt'
    Set-Content -LiteralPath $ps1 -Value $Script -Encoding UTF8
    $name = 'AstraCleaner-Fix-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
    $act = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -NonInteractive -Command `"& '$ps1' *> '$log'`""
    $pr = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    Register-ScheduledTask -TaskName $name -Action $act -Principal $pr -Force | Out-Null
    try {
        Start-ScheduledTask -TaskName $name
        $t0 = Get-Date
        do {
            Start-Sleep -Milliseconds 500
            $st = [string](Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue).State
        } while (($st -eq 'Running' -or $st -eq 'Queued') -and ((Get-Date) - $t0).TotalSeconds -lt $TimeoutSec)
    } finally {
        Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue
    }
    $out = if (Test-Path -LiteralPath $log) { (Get-Content -LiteralPath $log -Raw -ErrorAction SilentlyContinue) } else { '' }
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    return [string]$out
}

function Set-AstraBedrockService {
    param([string]$Name, [string]$Want)
    $map = @{ Automatic = 'auto'; AutomaticDelayed = 'delayed-auto'; Manual = 'demand' }
    $start = switch ($Want) { 'Automatic' { 2 } 'AutomaticDelayed' { 2 } default { 3 } }
    $done = $false
    # 1) Do jeito normal
    try { Set-AstraServiceStartup -Name $Name -Startup $Want; $done = $true } catch { }
    # 2) Pelo registro (vale depois de reiniciar)
    if (-not $done) {
        try {
            $k = "HKLM\SYSTEM\CurrentControlSet\Services\$Name"
            Set-AstraRegValue -Path $k -Name 'Start' -Type 'DWord' -Value $start
            if ($Want -eq 'AutomaticDelayed') { Set-AstraRegValue -Path $k -Name 'DelayedAutostart' -Type 'DWord' -Value 1 }
            $done = ((Get-AstraServiceStartup -Name $Name) -ne 'Disabled')
            if ($done) { Write-AstraLog "  ${Name}: ajustado pelo registro (vale depois de reiniciar)." }
        } catch { }
    }
    # 3) Como SYSTEM (o Windows protege alguns serviços até do administrador)
    if (-not $done) {
        Write-AstraLog "  ${Name}: o Windows recusou para o administrador. Tentando como SYSTEM..."
        $delayed = if ($Want -eq 'AutomaticDelayed') { 1 } else { 0 }
        # Como SYSTEM: assume a posse da chave do serviço, tira bloqueios (regras "negar"), grava o
        # tipo de inicialização e devolve o dono e as permissões originais (menos os bloqueios).
        $out = Invoke-AstraAsSystem -Script @"
`$ErrorActionPreference = 'Continue'
`$name = '$Name'; `$start = $start; `$delayed = $delayed; `$scMode = '$($map[$Want])'
sc.exe config `$name start= `$scMode | Out-Null
if (`$LASTEXITCODE -eq 0) { 'OK sc'; return }
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class AstraPriv {
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool OpenProcessToken(IntPtr h, int acc, out IntPtr tok);
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool LookupPrivilegeValue(string sys, string name, out long luid);
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool AdjustTokenPrivileges(IntPtr tok, bool all, ref TP st, int len, IntPtr p, IntPtr r);
  [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
  [StructLayout(LayoutKind.Sequential, Pack=1)] struct TP { public int Count; public long Luid; public int Attr; }
  public static bool Enable(string priv) {
    IntPtr tok; if (!OpenProcessToken(GetCurrentProcess(), 0x28, out tok)) return false;
    TP tp; tp.Count = 1; tp.Attr = 2; if (!LookupPrivilegeValue(null, priv, out tp.Luid)) return false;
    return AdjustTokenPrivileges(tok, false, ref tp, 0, IntPtr.Zero, IntPtr.Zero);
  }
}
'@
foreach (`$p in 'SeTakeOwnershipPrivilege', 'SeRestorePrivilege', 'SeBackupPrivilege') { [void][AstraPriv]::Enable(`$p) }
`$path = "SYSTEM\CurrentControlSet\Services\`$name"
`$admins = New-Object System.Security.Principal.SecurityIdentifier('S-1-5-32-544')
`$system = New-Object System.Security.Principal.SecurityIdentifier('S-1-5-18')
`$hk = [Microsoft.Win32.Registry]::LocalMachine
`$k = `$hk.OpenSubKey(`$path, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, [System.Security.AccessControl.RegistryRights]::ReadPermissions)
`$orig = `$k.GetAccessControl('All'); `$k.Close()
`$k = `$hk.OpenSubKey(`$path, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, [System.Security.AccessControl.RegistryRights]::TakeOwnership)
`$a = New-Object System.Security.AccessControl.RegistrySecurity; `$a.SetOwner(`$admins); `$k.SetAccessControl(`$a); `$k.Close()
`$k = `$hk.OpenSubKey(`$path, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, [System.Security.AccessControl.RegistryRights]::ChangePermissions)
`$a = `$k.GetAccessControl('Access')
foreach (`$r in @(`$a.GetAccessRules(`$true, `$false, [System.Security.Principal.SecurityIdentifier]))) { if (`$r.AccessControlType -eq 'Deny') { [void]`$a.RemoveAccessRuleSpecific(`$r) } }
foreach (`$sid in `$system, `$admins) { `$a.AddAccessRule((New-Object System.Security.AccessControl.RegistryAccessRule(`$sid, 'FullControl', 'ContainerInherit', 'None', 'Allow'))) }
`$k.SetAccessControl(`$a); `$k.Close()
`$k = `$hk.OpenSubKey(`$path, `$true)
`$k.SetValue('Start', `$start, 'DWord')
if (`$delayed) { `$k.SetValue('DelayedAutostart', 1, 'DWord') }
`$k.Close()
'OK registro'
# Devolve dono e permissões originais, sem as regras de bloqueio
try {
  foreach (`$r in @(`$orig.GetAccessRules(`$true, `$false, [System.Security.Principal.SecurityIdentifier]))) { if (`$r.AccessControlType -eq 'Deny') { [void]`$orig.RemoveAccessRuleSpecific(`$r) } }
  `$k = `$hk.OpenSubKey(`$path, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree, ([System.Security.AccessControl.RegistryRights]::ChangePermissions -bor [System.Security.AccessControl.RegistryRights]::TakeOwnership))
  `$k.SetAccessControl(`$orig); `$k.Close(); 'OK permissoes restauradas'
} catch { "AVISO permissoes: `$(`$_.Exception.Message)" }
"@
        $done = ((Get-AstraServiceStartup -Name $Name) -ne 'Disabled')
        if (-not $done) {
            $msg = (($out -split "`r?`n") | Where-Object { $_ -match '\w' } | Select-Object -Last 2) -join ' '
            throw "O Windows não deixou ligar o serviço $Name, nem como SYSTEM ($msg). Algum programa travou as permissões dele (por exemplo o Windows Update Blocker ou o WUB: abra o programa e clique em Ativar/Enable). Depois clique em Consertar de novo."
        }
        Write-AstraLog "  ${Name}: ligado como SYSTEM." 'OK'
    }
    if ($Want -match '^Automatic') { try { Start-Service -Name $Name -ErrorAction Stop } catch { } }
}

# Instala um app da Microsoft Store pelo winget; se não der, abre a página dele na Store
function Install-AstraStoreApp {
    param([string]$StoreId, [string]$Title)
    $wg = Test-AstraWinget
    if ($wg.State -ne 'ok') { try { [void](Install-AstraWinget); $wg = Test-AstraWinget } catch { Write-AstraLog "  winget: $($_.Exception.Message)" 'AVISO' } }
    if ($wg.State -eq 'ok') {
        Write-AstraLog "FIXS: instalando $Title pela Microsoft Store..."
        $out = @(& $wg.Path install --id $StoreId --source msstore --exact --silent --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | ForEach-Object { [string]$_ })
        $code = $LASTEXITCODE
        if ($code -eq 0 -or ($out -join ' ') -match 'already installed|já está instalado|No newer|Nenhuma atualização') { Write-AstraLog "  $Title instalado." 'OK'; return $true }
        Write-AstraLog "  winget terminou com código $code. $((@($out | Where-Object { $_ -match '\w' }) | Select-Object -Last 2) -join ' ')" 'AVISO'
    }
    Write-AstraLog "  Abrindo a página de $Title na Microsoft Store para instalar na mão." 'AVISO'
    try { Start-Process "ms-windows-store://pdp/?productid=$StoreId" } catch { }
    return $false
}

function Register-AstraAppx {
    param([string]$Name)
    $ok = $false
    foreach ($p in @(Get-AppxPackage -AllUsers -Name $Name -ErrorAction SilentlyContinue)) {
        try { Add-AppxPackage -RegisterByFamilyName -MainPackage $p.PackageFamilyName -ErrorAction Stop; $ok = $true; break } catch { }
        $m = Join-Path $p.InstallLocation 'AppxManifest.xml'
        if (Test-Path -LiteralPath $m) { try { Add-AppxPackage -DisableDevelopmentMode -Register $m -ErrorAction Stop; $ok = $true; break } catch { Write-AstraLog "  ${Name}: $($_.Exception.Message)" 'AVISO' } }
    }
    return $ok
}

function Install-AstraBedrockVc {
    param([string]$Arch)
    $dir = Get-AstraSecureDir -Name "vc-$Arch"
    $file = Join-Path $dir "vc_redist.$Arch.exe"
    Write-AstraLog "FIXS: baixando o Visual C++ 2015-2022 ($Arch) da Microsoft..."
    Get-AstraFileFromWeb "https://aka.ms/vs/17/release/vc_redist.$Arch.exe" $file
    $sig = Test-AstraSignature -Path $file -Signer 'Microsoft'
    if (-not $sig.Ok) { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue; throw "assinatura inválida ($($sig.Status))" }
    $p = Start-Process -FilePath $file -ArgumentList '/install /quiet /norestart' -Wait -PassThru -WindowStyle Hidden
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    if ($p.ExitCode -notin 0, 1638, 3010) { throw "o instalador terminou com código $($p.ExitCode)" }
    Write-AstraLog "  Visual C++ ($Arch) instalado." 'OK'
}

function Install-AstraBedrockVcLibs {
    $dir = Get-AstraSecureDir -Name 'vclibs'
    $file = Join-Path $dir 'Microsoft.VCLibs.x64.14.00.Desktop.appx'
    Write-AstraLog 'FIXS: baixando o VCLibs da Microsoft...'
    Get-AstraFileFromWeb 'https://aka.ms/Microsoft.VCLibs.x64.14.00.Desktop.appx' $file
    $sig = Test-AstraSignature -Path $file -Signer 'Microsoft'
    if (-not $sig.Ok) { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue; throw "assinatura inválida ($($sig.Status))" }
    try { Add-AppxPackage -Path $file -ErrorAction Stop }
    catch { if ($_.Exception.Message -notmatch '0x80073D06|higher version|versão superior') { throw } }
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    Write-AstraLog '  VCLibs instalado.' 'OK'
}

function Install-AstraBedrockGameInput {
    $wg = Test-AstraWinget
    if ($wg.State -ne 'ok') { [void](Install-AstraWinget); $wg = Test-AstraWinget }
    if ($wg.State -ne 'ok') { throw 'o winget não está funcionando' }
    for ($i = 0; $i -lt 2; $i++) {
        Write-AstraLog 'FIXS: instalando o Microsoft GameInput...'
        $out = @(& $wg.Path install --id Microsoft.GameInput --exact --source winget --silent --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | ForEach-Object { [string]$_ })
        if ($LASTEXITCODE -eq 0 -or ($out -join ' ') -match 'already installed|já está instalado') { Write-AstraLog '  GameInput instalado.' 'OK'; return }
        # 1618 = outra instalação em andamento (o erro "Another installation is in progress" do Minecraft)
        if (($out -join ' ') -match '1618|another installation|outra instalação') {
            Write-AstraLog '  Outra instalação estava travada; reiniciando o Windows Installer e tentando de novo...'
            Restart-Service -Name msiserver -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 3
            continue
        }
        throw "winget terminou com código $LASTEXITCODE"
    }
    throw 'o Windows Installer continua ocupado. Reinicie o PC e tente de novo.'
}

function Repair-AstraBedrockHosts {
    $file = Join-Path $env:windir 'System32\drivers\etc\hosts'
    $bak = Join-Path (Get-AstraBedrockBackupDir) ('hosts-{0}.bak' -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
    Copy-Item -LiteralPath $file -Destination $bak -Force
    $pat = Get-AstraBedrockHostsPattern
    $n = 0
    $lines = @(Get-Content -LiteralPath $file -ErrorAction Stop) | ForEach-Object {
        $l = [string]$_
        $t = $l.Trim()
        $hit = $false
        if ($t -and -not $t.StartsWith('#')) {
            $parts = @(($t -split '#')[0].Trim() -split '\s+' | Where-Object { $_ })
            if ($parts.Count -ge 2) { foreach ($h in $parts[1..($parts.Count - 1)]) { if ($h -match $pat) { $hit = $true } } }
        }
        if ($hit) { $n++; "# [Astra FIXS] $l" } else { $l }
    }
    $item = Get-Item -LiteralPath $file -Force
    if ($item.IsReadOnly) { $item.IsReadOnly = $false }
    [System.IO.File]::WriteAllLines($file, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
    & ipconfig.exe /flushdns 2>&1 | Out-Null
    Write-AstraLog "FIXS: $n linha(s) do hosts desativada(s). Backup em $bak" 'OK'
}

function Sync-AstraBedrockClock {
    if ((Get-AstraServiceStartup -Name 'W32Time') -eq 'Disabled') { Set-AstraBedrockService -Name 'W32Time' -Want 'Manual' }
    try { Start-Service -Name W32Time -ErrorAction Stop } catch { }
    $out = (& w32tm.exe /resync /force 2>&1) -join ' '
    if ($LASTEXITCODE -ne 0) {
        & w32tm.exe /config /manualpeerlist:'time.windows.com,0x9' /syncfromflags:manual /update 2>&1 | Out-Null
        Start-Sleep -Seconds 2
        $out = (& w32tm.exe /resync /force 2>&1) -join ' '
    }
    if ($LASTEXITCODE -eq 0) { Write-AstraLog 'FIXS: relógio sincronizado com time.windows.com.' 'OK' } else { Write-AstraLog "FIXS: não consegui sincronizar o relógio ($out). Ajuste em Configurações > Hora e idioma > Sincronizar agora." 'AVISO' }
}

function Reset-AstraStoreCache {
    Write-AstraLog 'FIXS: limpando o cache da Microsoft Store (wsreset)...'
    $p = Start-Process -FilePath (Join-Path $env:windir 'System32\wsreset.exe') -PassThru -WindowStyle Hidden
    if (-not $p.WaitForExit(120000)) { Write-AstraLog '  wsreset demorou demais; seguindo.' 'AVISO' }
    Start-Sleep -Seconds 2
    Get-Process -Name 'WinStore.App' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Write-AstraLog '  Cache da Store limpo.' 'OK'
}

# Instala/repara o Gaming Services com a Gaming Services Repair Tool oficial da Xbox (não depende da Microsoft Store).
# Link da página de suporte da Xbox: https://support.xbox.com/help/games-apps/troubleshooting/gaming-services-repair-tool
function Invoke-AstraGamingRepairTool {
    $dir = Get-AstraSecureDir -Name 'gamingrepair'
    $file = Join-Path $dir 'GamingRepairTool.exe'
    Write-AstraLog 'FIXS: baixando a Gaming Services Repair Tool oficial (aka.ms/GamingRepairTool)...'
    try { Get-AstraFileFromWeb 'https://aka.ms/GamingRepairTool' $file }
    catch {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
        try { Start-Process 'https://support.xbox.com/help/games-apps/troubleshooting/gaming-services-repair-tool' } catch { }
        throw "não consegui baixar ($($_.Exception.Message)); abri a página oficial para baixar na mão"
    }
    $sig = Test-AstraSignature -Path $file -Signer 'Microsoft'
    if (-not $sig.Ok) { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue; throw "assinatura inválida ($($sig.Status), $($sig.Signer)): o arquivo foi apagado sem rodar" }
    Write-AstraLog "  Assinatura válida de $($sig.Signer). Abrindo a ferramenta: ela roda numa janela preta e no final pergunta Y/N (é só a opinião sobre a ferramenta)." 'OK'
    foreach ($svc in 'GamingServices', 'GamingServicesNet') { if ((Get-AstraServiceStartup -Name $svc) -eq 'Disabled') { Set-AstraBedrockService -Name $svc -Want 'Automatic' } }
    $p = Start-Process -FilePath $file -WorkingDirectory $dir -PassThru
    if (-not $p.WaitForExit(1800000)) { Write-AstraLog '  A ferramenta ainda está aberta; seguindo. Responda Y/N na janela dela para fechar.' 'AVISO' }
    elseif ($p.ExitCode -ne 0) {
        $hex = ''
        try { $hex = '0x{0:X8}' -f ([int]$p.ExitCode) } catch { }
        Write-AstraLog "  A ferramenta terminou com código $($p.ExitCode) ($hex)." 'AVISO'
    }
    $code = 0
    try { $code = [int]$p.ExitCode } catch { }
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    foreach ($svc in 'GamingServices', 'GamingServicesNet') { try { Start-Service -Name $svc -ErrorAction Stop } catch { } }
    if (-not (Get-AstraBedrockAppx 'Microsoft.GamingServices')) {
        # 0x8007007E (módulo não encontrado) costuma aparecer quando o Windows Update ou a Otimização de Entrega
        # acabaram de ser religados: o Windows só carrega esses serviços direito depois de reiniciar
        if ($code -eq -2147023746 -or $Script:AstraSvcJustFixed) { throw 'o Windows precisa reiniciar antes (os serviços de download acabaram de ser religados). Reinicie o PC e clique em Consertar de novo no Gaming Services' }
        throw 'o Gaming Services ainda não aparece instalado. Reinicie o PC e rode de novo'
    }
    Write-AstraLog '  Gaming Services instalado e reparado.' 'OK'
}

# Copia os mundos, packs e configurações para Documentos (antes de reinstalar ou mexer)
function Backup-AstraBedrockWorlds {
    $docs = [Environment]::GetFolderPath('MyDocuments')
    $dest = Join-Path $docs ('Astra - Backup Minecraft\{0}' -f (Get-Date -Format 'yyyy-MM-dd_HHmm'))
    $src = @(
        @{ P = Join-Path $env:APPDATA 'Minecraft Bedrock'; N = 'Minecraft Bedrock' }
        @{ P = Join-Path $env:APPDATA 'Minecraft Bedrock Preview'; N = 'Minecraft Bedrock Preview' }
        @{ P = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.MinecraftUWP_8wekyb3d8bbwe\LocalState\games\com.mojang'; N = 'UWP antigo\com.mojang' }
    )
    $n = 0
    foreach ($s in $src) {
        if (-not (Test-Path -LiteralPath $s.P)) { continue }
        $to = Join-Path $dest $s.N
        Write-AstraLog "FIXS: copiando $($s.P)..."
        New-Item -ItemType Directory -Path $to -Force | Out-Null
        & robocopy.exe $s.P $to /E /R:1 /W:1 /NFL /NDL /NJH /NJS /NP 2>&1 | Out-Null
        if ($LASTEXITCODE -lt 8) { $n++ } else { Write-AstraLog "  robocopy terminou com código $LASTEXITCODE." 'AVISO' }
    }
    if ($n -eq 0) { Write-AstraLog 'FIXS: não encontrei mundos do Minecraft Bedrock neste usuário.' 'AVISO'; return '' }
    Write-AstraLog "FIXS: backup salvo em $dest" 'OK'
    return $dest
}

# Aplica os consertos escolhidos (Ids da lista de Get-AstraBedrockState) e ferramentas (tool:*)
function Invoke-AstraBedrockFix {
    param([string[]]$Ids = @(), [switch]$RestorePoint)
    $done = New-Object System.Collections.ArrayList; $fail = New-Object System.Collections.ArrayList; $notes = New-Object System.Collections.ArrayList
    $ids = @($Ids | Where-Object { $_ })
    if ($RestorePoint) { [void](New-AstraRestorePoint -Description 'Astra Cleaner - antes do FIXS Minecraft') }
    $run = {
        param([string]$Label, [scriptblock]$Do)
        try { & $Do; [void]$done.Add($Label) } catch { Write-AstraLog "FIXS: $Label falhou: $($_.Exception.Message)" 'AVISO'; [void]$fail.Add($Label) }
    }

    # 1. Serviços (se o "Serviços do Xbox" do modo Extremo estiver aplicado, desfaz ele, que volta tudo como era)
    $svcIds = @($ids | Where-Object { $_ -like 'svc:*' })
    if ($svcIds.Count) {
        if (@((Get-AstraState).applied | Where-Object { $_.id -eq 'ext-xbox' }).Count -and @($svcIds | Where-Object { $_ -match 'Xbl|Xbox' }).Count) {
            Write-AstraLog 'FIXS: desfazendo "Serviços do Xbox" (Extremo), que desliga o login da Xbox.'
            [void](Undo-AstraTweak -Id 'ext-xbox')
            [void]$notes.Add('Desfiz o ajuste Extremo "Serviços do Xbox".')
        }
        $all = Get-AstraBedrockServices
        foreach ($id in $svcIds) {
            $s = $all | Where-Object { "svc:$($_.Name)" -eq $id } | Select-Object -First 1
            if (-not $s) { continue }
            $cur = Get-AstraServiceStartup -Name $s.Name
            if ($null -eq $cur -or $cur -eq $s.Want -or ($cur -match '^Automatic' -and $s.Want -eq 'Manual')) { continue }
            & $run $s.Title { Write-AstraLog "FIXS: serviço $($s.Name) -> $($s.Want)"; Set-AstraBedrockService -Name $s.Name -Want $s.Want; if ($s.Name -in 'wuauserv', 'DoSvc', 'BITS', 'InstallService', 'AppXSvc', 'ClipSVC') { $Script:AstraSvcJustFixed = $true } }
        }
    }
    # 2. Políticas
    foreach ($p in (Get-AstraBedrockPolicies)) {
        if ($ids -notcontains "pol:$($p.Id)") { continue }
        & $run $p.Title {
            $bak = Join-Path (Get-AstraBedrockBackupDir) ('politica-{0}-{1}.reg' -f $p.Id, (Get-Date -Format 'yyyyMMdd-HHmmss'))
            & reg.exe export ($p.Path -replace '^HKLM', 'HKEY_LOCAL_MACHINE') $bak /y 2>&1 | Out-Null
            Remove-AstraRegValue -Path $p.Path -Name $p.Name
            Write-AstraLog "FIXS: política $($p.Name) removida (backup em $bak)." 'OK'
        }
    }
    # 3. hosts e relógio
    if ($ids -contains 'hosts') { & $run 'Arquivo hosts' { Repair-AstraBedrockHosts } }
    if ($ids -contains 'clock') { & $run 'Relógio do PC' { Sync-AstraBedrockClock } }
    # 4. Componentes
    if ($ids -contains 'pkg:Microsoft.DesktopAppInstaller') { & $run 'Instalador de Aplicativos (winget)' { Write-AstraLog ([string](Install-AstraWinget)) } }
    if ($ids -contains 'vc:x64') { & $run 'Visual C++ (x64)' { Install-AstraBedrockVc -Arch 'x64' } }
    if ($ids -contains 'vc:x86') { & $run 'Visual C++ (x86)' { Install-AstraBedrockVc -Arch 'x86' } }
    if ($ids -contains 'vclibs') { & $run 'VCLibs' { Install-AstraBedrockVcLibs } }
    if ($ids -contains 'gameinput') { & $run 'Microsoft GameInput' { Install-AstraBedrockGameInput } }
    # 5. Gaming Services: sempre pela ferramenta oficial de reparo da Xbox, sem depender da Store
    if ($ids -contains 'pkg:Microsoft.GamingServices' -or $ids -contains 'tool:gamingservices') { & $run 'Gaming Services (ferramenta oficial de reparo)' { Invoke-AstraGamingRepairTool } }
    # 6. Outros apps da Microsoft (Store primeiro, porque os outros vêm dela)
    foreach ($p in (Get-AstraBedrockPackages)) {
        if ($p.Name -in 'Microsoft.DesktopAppInstaller', 'Microsoft.GamingServices' -or $ids -notcontains "pkg:$($p.Name)") { continue }
        & $run $p.Title {
            $pk = Get-AstraBedrockAppx $p.Name
            if ($pk) {
                Write-AstraLog "FIXS: registrando de novo $($p.Title)..."
                if (-not (Register-AstraAppx $p.Name)) { if ($p.StoreId) { if (-not (Install-AstraStoreApp -StoreId $p.StoreId -Title $p.Title)) { throw 'abri a Store para concluir' } } else { throw 'não deu para registrar' } }
            } elseif ($p.Name -eq 'Microsoft.WindowsStore') {
                Write-AstraLog 'FIXS: reinstalando a Microsoft Store (wsreset -i)...'
                $x = Start-Process -FilePath (Join-Path $env:windir 'System32\wsreset.exe') -ArgumentList '-i' -PassThru -WindowStyle Hidden
                [void]$x.WaitForExit(300000)
                if (-not (Get-AstraBedrockAppx $p.Name)) { throw 'a Store ainda não apareceu; ela termina de instalar sozinha em alguns minutos' }
            } else {
                if (-not (Install-AstraStoreApp -StoreId $p.StoreId -Title $p.Title)) { throw 'abri a Store para concluir' }
            }
            if ($p.Name -eq 'Microsoft.GamingServices') { foreach ($svc in 'GamingServices', 'GamingServicesNet') { try { Start-Service -Name $svc -ErrorAction Stop } catch { } } }
        }
    }
    # 7. Ferramentas
    if ($ids -contains 'tool:backup') { & $run 'Backup dos mundos' { $d = Backup-AstraBedrockWorlds; if ($d) { [void]$notes.Add("Backup salvo em $d") } else { throw 'nenhum mundo encontrado' } } }
    if ($ids -contains 'tool:reregister') {
        & $run 'Registrar de novo os apps da Xbox e da Store' {
            foreach ($n in 'Microsoft.WindowsStore', 'Microsoft.StorePurchaseApp', 'Microsoft.DesktopAppInstaller', 'Microsoft.XboxIdentityProvider', 'Microsoft.Xbox.TCUI', 'Microsoft.4297127D64EC6') {
                if (Get-AstraBedrockAppx $n) { Write-AstraLog "FIXS: registrando $n..."; [void](Register-AstraAppx $n) }
            }
        }
    }
    if ($ids -contains 'tool:wsreset') { & $run 'Cache da Microsoft Store' { Reset-AstraStoreCache } }

    Write-AstraLog "FIXS: $($done.Count) conserto(s) feito(s)$(if ($fail.Count) { ", $($fail.Count) com problema" })." $(if ($fail.Count) { 'AVISO' } else { 'OK' })
    $state = Get-AstraBedrockState
    return @{ Done = $done.ToArray(); Fail = $fail.ToArray(); Notes = $notes.ToArray(); State = $state }
}
