# Astra Cleaner Optimizations - log e pastas de dados

function Get-AstraDataPath {
    $base = Join-Path $env:ProgramData 'AstraCleaner'
    foreach ($p in @($base, (Join-Path $base 'logs'))) {
        if (-not (Test-Path -LiteralPath $p)) { New-Item -ItemType Directory -Path $p -Force | Out-Null }
    }
    return $base
}

# Pasta de trabalho protegida (só Administradores e SYSTEM escrevem). Usada para downloads
# que vão ser executados como administrador, para ninguém trocar o arquivo no meio do caminho.
function Get-AstraSecureDir {
    param([Parameter(Mandatory)][string]$Name)
    $dir = Join-Path (Join-Path (Get-AstraDataPath) 'tmp') $Name
    if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    return $dir
}

# Tranca a pasta de dados do Astra em ProgramData. Por padrão qualquer usuário consegue criar
# arquivos ali; como o Astra lê esses arquivos como administrador (ex.: state.json no Desfazer),
# um usuário comum poderia plantar valores de registro. Aqui:
#  - pastas/atalhos falsos (junction) são removidos;
#  - arquivos que não foram criados por Administradores/SYSTEM vão para a quarentena;
#  - dono vira Administradores, herança é cortada e Usuários ficam só com leitura.
function Protect-AstraDataPath {
    $base = Join-Path $env:ProgramData 'AstraCleaner'
    try {
        if (Test-Path -LiteralPath $base) {
            $it = Get-Item -LiteralPath $base -Force
            if ($it.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                [IO.Directory]::Delete($base)   # apaga só o atalho, não o destino
            }
        }
        if (-not (Test-Path -LiteralPath $base)) { New-Item -ItemType Directory -Path $base -Force | Out-Null }
        # Administradores, SYSTEM, TrustedInstaller e a sua própria conta (que roda o Astra como admin)
        $trusted = @('S-1-5-32-544', 'S-1-5-18', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464', [Security.Principal.WindowsIdentity]::GetCurrent().User.Value)
        $quar = Join-Path $base ('quarentena\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
        # Percorre a pasta sem nunca entrar em atalhos (junctions/symlinks): eles são só removidos
        $stack = New-Object System.Collections.Stack
        $stack.Push($base)
        while ($stack.Count -gt 0) {
            $cur = $stack.Pop()
            foreach ($f in @(Get-ChildItem -LiteralPath $cur -Force -ErrorAction SilentlyContinue)) {
                if ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                    if ($f.PSIsContainer) { [IO.Directory]::Delete($f.FullName) } else { [IO.File]::Delete($f.FullName) }
                    Write-AstraLog "Segurança: removi um atalho suspeito em $($f.FullName)." 'AVISO'
                    continue
                }
                if ($f.PSIsContainer) {
                    if ($f.FullName -notlike "$base\quarentena*") { $stack.Push($f.FullName) }
                    continue
                }
                $own = $null
                try { $own = (Get-Acl -LiteralPath $f.FullName).GetOwner([Security.Principal.SecurityIdentifier]).Value } catch { }
                if ($own -and $trusted -contains $own) { continue }
                New-Item -ItemType Directory -Path $quar -Force | Out-Null
                Move-Item -LiteralPath $f.FullName -Destination (Join-Path $quar ($f.Name + '.' + [guid]::NewGuid().ToString('N').Substring(0, 6))) -Force
                Write-AstraLog "Segurança: o arquivo $($f.FullName) não foi criado pelo Astra e foi para a quarentena." 'AVISO'
            }
        }
        & icacls.exe $base /setowner '*S-1-5-32-544' /T /C /Q 2>&1 | Out-Null
        & icacls.exe $base /reset /C /Q 2>&1 | Out-Null
        & icacls.exe $base /inheritance:r /grant:r '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-32-545:(OI)(CI)RX' /C /Q 2>&1 | Out-Null
        & icacls.exe (Join-Path $base '*') /reset /T /C /Q 2>&1 | Out-Null
    } catch { Write-AstraLog "Segurança: não consegui proteger a pasta de dados ($($_.Exception.Message))." 'AVISO' }
    foreach ($p in @($base, (Join-Path $base 'logs'))) {
        if (-not (Test-Path -LiteralPath $p)) { New-Item -ItemType Directory -Path $p -Force | Out-Null }
    }
}

function Write-AstraLog {
    param(
        [Parameter(Mandatory)][string]$Message,
        [ValidateSet('INFO', 'OK', 'AVISO', 'ERRO')][string]$Level = 'INFO'
    )
    $line = '[{0}] {1,-5} {2}' -f (Get-Date -Format 'HH:mm:ss'), $Level, $Message
    try {
        $file = Join-Path (Join-Path (Get-AstraDataPath) 'logs') ('astra-{0}.log' -f (Get-Date -Format 'yyyyMMdd'))
        Add-Content -LiteralPath $file -Value $line -Encoding UTF8
    } catch { }
    # $AstraSync é compartilhado entre a interface e os runspaces de trabalho
    if ($AstraSync -and $AstraSync.LogQueue) { $AstraSync.LogQueue.Enqueue($line) }
    else { Write-Host $line }
}

function Format-AstraSize {
    param([double]$Bytes)
    if ($Bytes -ge 1GB) { return '{0:N2} GB' -f ($Bytes / 1GB) }
    if ($Bytes -ge 1MB) { return '{0:N1} MB' -f ($Bytes / 1MB) }
    if ($Bytes -ge 1KB) { return '{0:N0} KB' -f ($Bytes / 1KB) }
    return '{0:N0} B' -f $Bytes
}
