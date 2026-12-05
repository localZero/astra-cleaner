# Astra Cleaner Optimizations - programas de inicialização
# Usa o mesmo mecanismo do Gerenciador de Tarefas (chaves StartupApproved): nada é apagado,
# o programa só deixa de abrir sozinho, e religar volta exatamente como estava.

function Get-AstraStartupSources {
    $ap = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'
    return @(
        @{ Kind = 'reg'; Scope = 'Usuário atual'; Source = 'HKCU\Software\Microsoft\Windows\CurrentVersion\Run'; Approved = "HKCU\$ap\Run" }
        @{ Kind = 'reg'; Scope = 'Todos os usuários'; Source = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'; Approved = "HKLM\$ap\Run" }
        @{ Kind = 'reg'; Scope = 'Todos os usuários'; Source = 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'; Approved = "HKLM\$ap\Run32" }
        @{ Kind = 'folder'; Scope = 'Usuário atual'; Source = [Environment]::GetFolderPath('Startup'); Approved = "HKCU\$ap\StartupFolder" }
        @{ Kind = 'folder'; Scope = 'Todos os usuários'; Source = [Environment]::GetFolderPath('CommonStartup'); Approved = "HKLM\$ap\StartupFolder" }
    )
}

function Test-AstraStartupEnabled {
    param([string]$Approved, [string]$ValueName)
    $v = Get-AstraRegValue -Path $Approved -Name $ValueName
    if (-not $v.Exists -or $v.Type -ne 'Binary' -or -not $v.Value) { return $true }
    $b = [Convert]::FromBase64String($v.Value)
    return (($b[0] -band 1) -eq 0)
}

function Get-AstraExeCompany {
    param([string]$Command)
    try {
        $cmd = [Environment]::ExpandEnvironmentVariables($Command.Trim())
        $path = $null
        if ($cmd.StartsWith('"')) { $path = $cmd.Substring(1, $cmd.IndexOf('"', 1) - 1) }
        elseif ($cmd -match '^(.+?\.(exe|lnk|bat|cmd))') { $path = $Matches[1] }
        if ($path -and (Test-Path -LiteralPath $path)) {
            $vi = (Get-Item -LiteralPath $path).VersionInfo
            if ($vi.CompanyName) { return $vi.CompanyName.Trim() }
        }
    } catch { }
    return ''
}

function Get-AstraStartupEntries {
    $list = @()
    foreach ($src in (Get-AstraStartupSources)) {
        if ($src.Kind -eq 'reg') {
            $r = Get-AstraRegBase $src.Source
            try {
                $key = $r.Base.OpenSubKey($r.SubKey, $false)
                if (-not $key) { continue }
                try {
                    foreach ($n in $key.GetValueNames()) {
                        if (-not $n) { continue }
                        $cmd = [string]$key.GetValue($n)
                        $list += @{ Name = $n; Command = $cmd; Scope = $src.Scope; Approved = $src.Approved; ValueName = $n
                                    Enabled = (Test-AstraStartupEnabled $src.Approved $n); Company = (Get-AstraExeCompany $cmd) }
                    }
                } finally { $key.Close() }
            } finally { $r.Base.Close() }
        } elseif ($src.Source -and (Test-Path -LiteralPath $src.Source)) {
            foreach ($f in (Get-ChildItem -LiteralPath $src.Source -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'desktop.ini' })) {
                $list += @{ Name = [IO.Path]::GetFileNameWithoutExtension($f.Name); Command = $f.FullName; Scope = $src.Scope; Approved = $src.Approved; ValueName = $f.Name
                            Enabled = (Test-AstraStartupEnabled $src.Approved $f.Name); Company = '' }
            }
        }
    }
    return , @($list | Sort-Object { -not $_.Enabled }, { $_.Name })
}

function Set-AstraStartupEnabled {
    param([string]$Approved, [string]$ValueName, [bool]$Enabled)
    $bytes = New-Object byte[] 12
    if ($Enabled) { $bytes[0] = 2 }
    else {
        $bytes[0] = 3
        [BitConverter]::GetBytes((Get-Date).ToFileTime()).CopyTo($bytes, 4)
    }
    Set-AstraRegValue -Path $Approved -Name $ValueName -Type Binary -Value $bytes
}
