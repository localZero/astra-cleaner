# Astra Cleaner Optimizations - limpeza de arquivos temporários e caches

function Get-AstraCleanupTargets {
    $local = $env:LOCALAPPDATA
    $win = $env:windir
    return @(
        [pscustomobject]@{ Id = 'user-temp';  Name = 'Temporários do usuário';        Default = $true;  Desc = '%TEMP%: arquivos temporários de programas e instaladores.'; Folders = @($env:TEMP); Files = @() }
        [pscustomobject]@{ Id = 'win-temp';   Name = 'Temporários do Windows';        Default = $true;  Desc = 'C:\Windows\Temp.'; Folders = @("$win\Temp"); Files = @() }
        [pscustomobject]@{ Id = 'wu-cache';   Name = 'Cache do Windows Update';       Default = $true;  Desc = 'Downloads de atualizações já instaladas (SoftwareDistribution\Download).'; Folders = @("$win\SoftwareDistribution\Download"); Files = @() }
        [pscustomobject]@{ Id = 'do-cache';   Name = 'Cache de Otimização de Entrega'; Default = $true; Desc = 'Pacotes de atualização compartilhados P2P.'; Folders = @("$win\ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache"); Files = @() }
        [pscustomobject]@{ Id = 'thumbs';     Name = 'Cache de miniaturas';           Default = $true;  Desc = 'Miniaturas de imagens/vídeos do Explorer (são recriadas sozinhas).'; Folders = @(); Files = @("$local\Microsoft\Windows\Explorer\thumbcache_*.db", "$local\Microsoft\Windows\Explorer\iconcache_*.db") }
        [pscustomobject]@{ Id = 'crash';      Name = 'Despejos de memória e relatórios de erro'; Default = $true; Desc = 'Crash dumps e relatórios do WER.'; Folders = @("$local\CrashDumps", "$win\Minidump", "$env:ProgramData\Microsoft\Windows\WER\ReportArchive", "$env:ProgramData\Microsoft\Windows\WER\ReportQueue"); Files = @("$win\MEMORY.DMP") }
        [pscustomobject]@{ Id = 'browsers';   Name = 'Cache de navegadores (Chrome, Edge, Brave)'; Default = $false; Desc = 'Só limpa navegadores fechados. Não apaga senhas, histórico nem cookies.'; Folders = @("$local\Google\Chrome\User Data\*\Cache\Cache_Data", "$local\Google\Chrome\User Data\*\Code Cache", "$local\Microsoft\Edge\User Data\*\Cache\Cache_Data", "$local\Microsoft\Edge\User Data\*\Code Cache", "$local\BraveSoftware\Brave-Browser\User Data\*\Cache\Cache_Data"); Files = @() }
        [pscustomobject]@{ Id = 'shaders';    Name = 'Cache de shaders (NVIDIA, AMD, DirectX, Steam)'; Default = $false; Desc = 'Apaga shaders compilados antigos. Resolve travadinhas depois de atualizar o driver. Os jogos recompilam na primeira vez que abrirem (o primeiro carregamento fica mais lento).'; Folders = @("$local\NVIDIA\DXCache", "$local\NVIDIA\GLCache", "$($local)Low\NVIDIA\PerDriverVersion\DXCache", "$($local)Low\NVIDIA\PerDriverVersion\GLCache", "$local\D3DSCache", "$local\AMD\DxCache", "$local\AMD\DxcCache", "$local\AMD\GLCache", "$local\AMD\VkCache", "$local\Intel\ShaderCache") + @(Get-AstraSteamCommon | Where-Object { $_ -match 'steamapps\\common$' } | ForEach-Object { Join-Path (Split-Path -Parent $_) 'shadercache' }); Files = @() }
        [pscustomobject]@{ Id = 'recycle';    Name = 'Lixeira';                       Default = $false; Desc = 'Esvazia a Lixeira de todas as unidades.'; Folders = @(); Files = @() }
        [pscustomobject]@{ Id = 'winsxs';     Name = 'Componentes antigos do Windows (WinSxS)'; Default = $false; Desc = 'DISM /StartComponentCleanup. Pode levar de 5 a 20 minutos. Tamanho não é estimado.'; Folders = @(); Files = @() }
    )
}

# Expande curingas (*) e devolve somente caminhos existentes
function Resolve-AstraPaths {
    param([string[]]$Patterns)
    foreach ($p in @($Patterns | Where-Object { $_ })) {
        if ($p.Contains('*')) { Resolve-Path -Path $p -ErrorAction SilentlyContinue | ForEach-Object { $_.ProviderPath } }
        elseif (Test-Path -LiteralPath $p) { $p }
    }
}

# Enumera arquivos sem seguir junções/links simbólicos (evita sair da pasta-alvo)
function Get-AstraFilesSafe {
    param([Parameter(Mandatory)][string]$Root)
    $result = New-Object System.Collections.Generic.List[System.IO.FileInfo]
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($Root)
    while ($stack.Count -gt 0) {
        $dir = New-Object System.IO.DirectoryInfo($stack.Pop())
        try { foreach ($f in $dir.GetFiles()) { $result.Add($f) } } catch { }
        try {
            foreach ($d in $dir.GetDirectories()) {
                if (-not ($d.Attributes -band [System.IO.FileAttributes]::ReparsePoint)) { $stack.Push($d.FullName) }
            }
        } catch { }
    }
    return $result
}

function Get-AstraRecycleBinSize {
    try {
        $shell = New-Object -ComObject Shell.Application
        $sum = [int64]0
        foreach ($i in $shell.NameSpace(10).Items()) { $sum += [int64]$i.ExtendedProperty('Size') }
        return $sum
    } catch { return [int64]0 }
}

function Measure-AstraCleanupTarget {
    param([Parameter(Mandatory)]$Target)
    if ($Target.Id -eq 'recycle') { return Get-AstraRecycleBinSize }
    $sum = [int64]0
    foreach ($folder in @(Resolve-AstraPaths $Target.Folders)) {
        foreach ($f in (Get-AstraFilesSafe -Root $folder)) { $sum += $f.Length }
    }
    foreach ($file in @(Resolve-AstraPaths $Target.Files)) {
        try { $sum += (New-Object System.IO.FileInfo($file)).Length } catch { }
    }
    return $sum
}

function Remove-AstraFileSafe {
    param([Parameter(Mandatory)][System.IO.FileInfo]$File)
    try {
        $len = $File.Length
        if ($File.IsReadOnly) { $File.IsReadOnly = $false }
        $File.Delete()
        return $len
    } catch { return [int64]0 }   # arquivo em uso: ignorado
}

function Clear-AstraFolderContents {
    param([Parameter(Mandatory)][string]$Root)
    $freed = [int64]0
    foreach ($f in (Get-AstraFilesSafe -Root $Root)) { $freed += Remove-AstraFileSafe -File $f }
    # Remove subpastas vazias (mais profundas primeiro). Directory.Delete sem recursão falha se não estiver vazia.
    $dirs = New-Object System.Collections.Generic.List[string]
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($Root)
    while ($stack.Count -gt 0) {
        $d = $stack.Pop()
        try {
            foreach ($s in (New-Object System.IO.DirectoryInfo($d)).GetDirectories()) {
                $dirs.Add($s.FullName)
                if (-not ($s.Attributes -band [System.IO.FileAttributes]::ReparsePoint)) { $stack.Push($s.FullName) }
            }
        } catch { }
    }
    foreach ($d in ($dirs | Sort-Object { $_.Length } -Descending)) {
        try { [System.IO.Directory]::Delete($d, $false) } catch { }
    }
    return $freed
}

function Invoke-AstraCleanupTarget {
    param([Parameter(Mandatory)]$Target)
    $freed = [int64]0
    switch ($Target.Id) {
        'recycle' {
            $before = Get-AstraRecycleBinSize
            try { Clear-RecycleBin -Force -ErrorAction Stop | Out-Null } catch { }
            $freed = [math]::Max(0, $before - (Get-AstraRecycleBinSize))
            Write-AstraLog "Lixeira esvaziada: $(Format-AstraSize $freed)" 'OK'
            return $freed
        }
        'winsxs' {
            Write-AstraLog 'Executando DISM /StartComponentCleanup (pode demorar)...'
            $p = Start-Process -FilePath "$env:windir\System32\dism.exe" -ArgumentList '/Online', '/Cleanup-Image', '/StartComponentCleanup', '/NoRestart' -WindowStyle Hidden -Wait -PassThru
            if ($p.ExitCode -eq 0) { Write-AstraLog 'Limpeza de componentes concluída.' 'OK' }
            else { Write-AstraLog "DISM terminou com código $($p.ExitCode)." 'AVISO' }
            return [int64]0
        }
        'browsers' {
            $open = @(Get-Process -Name chrome, msedge, brave -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name -Unique)
            if ($open.Count -gt 0) {
                Write-AstraLog "Navegador aberto ($($open -join ', ')): feche-o para limpar o cache. Pulando." 'AVISO'
                return [int64]0
            }
        }
    }

    $restart = @()
    if ($Target.Id -eq 'wu-cache') {
        foreach ($svc in 'wuauserv', 'bits') {
            $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
            if ($s -and $s.Status -eq 'Running') { Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue | Out-Null; $restart += $svc }
        }
    }
    if ($Target.Id -eq 'do-cache' -and (Get-Command Delete-DeliveryOptimizationCache -ErrorAction SilentlyContinue)) {
        $before = Measure-AstraCleanupTarget -Target $Target
        try { Delete-DeliveryOptimizationCache -Force -ErrorAction Stop | Out-Null } catch { }
        $freed += [math]::Max(0, $before - (Measure-AstraCleanupTarget -Target $Target))
    }

    try {
        foreach ($folder in @(Resolve-AstraPaths $Target.Folders)) { $freed += Clear-AstraFolderContents -Root $folder }
        foreach ($file in @(Resolve-AstraPaths $Target.Files)) { $freed += Remove-AstraFileSafe -File (New-Object System.IO.FileInfo($file)) }
    } finally {
        foreach ($svc in $restart) { Start-Service -Name $svc -ErrorAction SilentlyContinue | Out-Null }
    }
    Write-AstraLog "$($Target.Name): $(Format-AstraSize $freed) liberados" 'OK'
    return $freed
}
