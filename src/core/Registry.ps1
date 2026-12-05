# Astra Cleaner Optimizations - acesso ao registro via .NET (sempre na visão 64 bits)

function Get-AstraRegBase {
    param([Parameter(Mandatory)][string]$Path)
    $parts = $Path -split '\\', 2
    $hive = switch ($parts[0].ToUpperInvariant()) {
        'HKLM' { [Microsoft.Win32.RegistryHive]::LocalMachine }
        'HKCU' { [Microsoft.Win32.RegistryHive]::CurrentUser }
        'HKCR' { [Microsoft.Win32.RegistryHive]::ClassesRoot }
        'HKU'  { [Microsoft.Win32.RegistryHive]::Users }
        default { throw "Hive de registro inválida: $($parts[0])" }
    }
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($hive, [Microsoft.Win32.RegistryView]::Registry64)
    $sub = ''
    if ($parts.Count -gt 1) { $sub = $parts[1].Trim('\') }
    return [pscustomobject]@{ Base = $base; SubKey = $sub }
}

function Test-AstraRegKey {
    param([Parameter(Mandatory)][string]$Path)
    $r = Get-AstraRegBase $Path
    try {
        $k = $r.Base.OpenSubKey($r.SubKey, $false)
        if ($k) { $k.Close(); return $true }
        return $false
    } finally { $r.Base.Close() }
}

# Lista as chaves que NÃO existem no caminho (da mais próxima da raiz até a mais profunda).
# Usado para que o desfazer apague apenas as chaves que o Astra criou.
function Get-AstraMissingRegKeys {
    param([Parameter(Mandatory)][string]$Path)
    $parts = $Path -split '\\'
    $missing = New-Object System.Collections.Generic.List[string]
    $current = $parts[0]
    for ($i = 1; $i -lt $parts.Count; $i++) {
        if ($parts[$i] -eq '') { continue }
        $current = "$current\$($parts[$i])"
        if ($missing.Count -gt 0 -or -not (Test-AstraRegKey $current)) { $missing.Add($current) }
    }
    return $missing.ToArray()
}

function ConvertTo-AstraRegData {
    param(
        [Parameter(Mandatory)][Microsoft.Win32.RegistryValueKind]$Kind,
        $Value
    )
    switch ($Kind) {
        'DWord' {
            $n = [int64]$Value
            if ($n -gt [int32]::MaxValue) { return [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$n), 0) }
            return [int32]$n
        }
        'QWord' { return [int64]$Value }
        'Binary' {
            if ($Value -is [string]) { return [Convert]::FromBase64String($Value) }
            return [byte[]]$Value
        }
        'MultiString' { return [string[]]@($Value) }
        default { if ($null -eq $Value) { return '' } return [string]$Value }
    }
}

# Lê um valor e devolve algo serializável em JSON (Binary vira base64)
function Get-AstraRegValue {
    param([Parameter(Mandatory)][string]$Path, [AllowEmptyString()][string]$Name = '')
    $r = Get-AstraRegBase $Path
    try {
        $key = $r.Base.OpenSubKey($r.SubKey, $false)
        if (-not $key) { return [pscustomobject]@{ KeyExists = $false; Exists = $false; Type = $null; Value = $null } }
        try {
            if (@($key.GetValueNames()) -notcontains $Name) {
                return [pscustomobject]@{ KeyExists = $true; Exists = $false; Type = $null; Value = $null }
            }
            $kind = $key.GetValueKind($Name)
            $val = $key.GetValue($Name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            if ($kind -eq [Microsoft.Win32.RegistryValueKind]::Binary -and $val) { $val = [Convert]::ToBase64String([byte[]]$val) }
            if ($kind -eq [Microsoft.Win32.RegistryValueKind]::MultiString) { $val = @($val) }
            return [pscustomobject]@{ KeyExists = $true; Exists = $true; Type = [string]$kind; Value = $val }
        } finally { $key.Close() }
    } finally { $r.Base.Close() }
}

function Set-AstraRegValue {
    param(
        [Parameter(Mandatory)][string]$Path,
        [AllowEmptyString()][string]$Name = '',
        [Parameter(Mandatory)][string]$Type,
        $Value
    )
    $kind = [Microsoft.Win32.RegistryValueKind]$Type
    $data = ConvertTo-AstraRegData -Kind $kind -Value $Value
    $r = Get-AstraRegBase $Path
    try {
        $key = $r.Base.CreateSubKey($r.SubKey, [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree)
        try { $key.SetValue($Name, $data, $kind) } finally { $key.Close() }
    } finally { $r.Base.Close() }
}

function Remove-AstraRegValue {
    param([Parameter(Mandatory)][string]$Path, [AllowEmptyString()][string]$Name = '')
    $r = Get-AstraRegBase $Path
    try {
        $key = $r.Base.OpenSubKey($r.SubKey, $true)
        if ($key) { try { $key.DeleteValue($Name, $false) } finally { $key.Close() } }
    } finally { $r.Base.Close() }
}

# Remove a chave somente se estiver vazia (sem valores e sem subchaves)
function Remove-AstraRegKeyIfEmpty {
    param([Parameter(Mandatory)][string]$Path)
    $r = Get-AstraRegBase $Path
    try {
        $key = $r.Base.OpenSubKey($r.SubKey, $false)
        if (-not $key) { return }
        $empty = ($key.SubKeyCount -eq 0 -and $key.ValueCount -eq 0)
        $key.Close()
        if ($empty) { $r.Base.DeleteSubKey($r.SubKey, $false) }
    } finally { $r.Base.Close() }
}

function Test-AstraRegValueEquals {
    param([Parameter(Mandatory)]$Current, [Parameter(Mandatory)][string]$Type, $Expected)
    if (-not $Current.Exists) { return $false }
    $kind = [Microsoft.Win32.RegistryValueKind]$Type
    $exp = ConvertTo-AstraRegData -Kind $kind -Value $Expected
    $cur = $Current.Value
    if ($kind -eq [Microsoft.Win32.RegistryValueKind]::MultiString) { return ((@($cur) -join "`n") -eq (@($exp) -join "`n")) }
    if ($kind -eq [Microsoft.Win32.RegistryValueKind]::Binary) { return ($cur -eq [Convert]::ToBase64String([byte[]]$exp)) }
    if ($kind -eq [Microsoft.Win32.RegistryValueKind]::DWord -or $kind -eq [Microsoft.Win32.RegistryValueKind]::QWord) {
        try { return ([int64]$cur -eq [int64]$exp) } catch { return $false }
    }
    return ([string]$cur -eq [string]$exp)
}
