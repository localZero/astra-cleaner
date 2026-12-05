# Astra Cleaner Optimizations - inicialização avançada (no estilo do Autoruns)
# Lista tudo o que roda sozinho: programas (Run e pasta Inicializar), tarefas agendadas,
# serviços, drivers e pontos avançados (Winlogon, IFEO, AppInit). Nada é apagado:
# programas usam StartupApproved, tarefas são desativadas e serviços vão para Manual,
# com o modo original salvo em autoruns.json para religar exatamente como estava.

function Resolve-AstraCommandPath {
    param([string]$Command)
    if (-not $Command) { return $null }
    try {
        $cmd = [Environment]::ExpandEnvironmentVariables($Command.Trim())
        if ($cmd.StartsWith('\??\')) { $cmd = $cmd.Substring(4) }
        if ($cmd -match '^\\SystemRoot\\') { $cmd = $cmd -replace '^\\SystemRoot', $env:SystemRoot }
        if ($cmd -match '^(?i)system32\\') { $cmd = Join-Path $env:SystemRoot $cmd }
        $path = $null
        if ($cmd.StartsWith('"')) {
            $end = $cmd.IndexOf('"', 1)
            if ($end -gt 1) { $path = $cmd.Substring(1, $end - 1) }
        } elseif ($cmd -match '^(.+?\.(exe|dll|sys|lnk|bat|cmd|com|scr|ps1|vbs|js))(\s|,|$)') { $path = $Matches[1] }
        else { $path = ($cmd -split '\s')[0] }
        if ($path -and -not [IO.Path]::IsPathRooted($path)) {
            foreach ($dir in @("$env:SystemRoot\System32", $env:SystemRoot)) {
                $try = Join-Path $dir $path
                if (Test-Path -LiteralPath $try) { return $try }
                if (Test-Path -LiteralPath "$try.exe") { return "$try.exe" }
            }
        }
        return $path
    } catch { return $null }
}

function Get-AstraFileInfo {
    param([string]$Path)
    $info = @{ Exists = $false; Company = ''; Signed = $null; Signer = ''; Microsoft = $false }
    if (-not $Path) { return $info }
    if (-not $global:AstraFileCache) { $global:AstraFileCache = @{} }
    $ck = $Path.ToLowerInvariant()
    if ($global:AstraFileCache.ContainsKey($ck)) { return $global:AstraFileCache[$ck] }
    $global:AstraFileCache[$ck] = $info
    try {
        if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $info }
        $info.Exists = $true
        $vi = (Get-Item -LiteralPath $Path -Force).VersionInfo
        if ($vi.CompanyName) { $info.Company = $vi.CompanyName.Trim() }
        $sig = Get-AuthenticodeSignature -LiteralPath $Path -ErrorAction Stop
        $info.Signed = ($sig.Status -eq 'Valid')
        if ($sig.SignerCertificate) {
            $cn = $sig.SignerCertificate.Subject
            if ($cn -match 'CN="?([^,"]+)') { $info.Signer = $Matches[1] }
        }
        $info.Microsoft = ($info.Signer -match '^Microsoft') -or ($info.Signed -and $info.Company -match '^Microsoft')
    } catch { }
    return $info
}

function Get-AstraAutorunsStatePath { return (Join-Path (Get-AstraDataPath) 'autoruns.json') }

function Get-AstraAutorunsState {
    $p = Get-AstraAutorunsStatePath
    $h = @{}
    try {
        if (Test-Path -LiteralPath $p) {
            $o = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($pr in $o.PSObject.Properties) { $h[$pr.Name] = [string]$pr.Value }
        }
    } catch { }
    return $h
}

function Save-AstraAutorunsState {
    param($State)
    $p = Get-AstraAutorunsStatePath
    ([pscustomobject]$State | ConvertTo-Json) | Set-Content -LiteralPath $p -Encoding UTF8
}

function New-AstraAutorun {
    param([string]$Kind, [string]$Name, [string]$Command, [string]$Location, [bool]$Enabled, [bool]$CanToggle = $true, [string]$Note = '', $Extra = @{})
    $path = Resolve-AstraCommandPath $Command
    $fi = Get-AstraFileInfo $path
    $h = @{
        Kind = $Kind; Name = $Name; Command = $Command; Location = $Location; Enabled = $Enabled; CanToggle = $CanToggle
        Path = $path; Exists = $fi.Exists; Company = $fi.Company; Signed = $fi.Signed; Signer = $fi.Signer; Microsoft = $fi.Microsoft; Note = $Note
    }
    foreach ($k in $Extra.Keys) { $h[$k] = $Extra[$k] }
    return $h
}

function Get-AstraAutoruns {
    $list = New-Object System.Collections.Generic.List[object]

    Write-AstraLog 'Inicialização: lendo programas (Run e pasta Inicializar)...'
    foreach ($e in @(Get-AstraStartupEntries)) {
        $loc = if ($e.Approved -match 'StartupFolder') { "Pasta Inicializar ($($e.Scope))" } else { "Registro Run ($($e.Scope))" }
        $list.Add((New-AstraAutorun -Kind 'program' -Name $e.Name -Command $e.Command -Location $loc -Enabled ([bool]$e.Enabled) -Extra @{ Approved = $e.Approved; ValueName = $e.ValueName }))
    }
    # RunOnce: só exibe (roda uma vez e some)
    foreach ($ro in 'HKCU\Software\Microsoft\Windows\CurrentVersion\RunOnce', 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce') {
        $r = Get-AstraRegBase $ro
        try {
            $key = $r.Base.OpenSubKey($r.SubKey, $false)
            if ($key) {
                try { foreach ($n in $key.GetValueNames()) { if ($n) { $list.Add((New-AstraAutorun -Kind 'program' -Name $n -Command ([string]$key.GetValue($n)) -Location 'RunOnce (roda uma vez no próximo login)' -Enabled $true -CanToggle $false)) } } }
                finally { $key.Close() }
            }
        } finally { $r.Base.Close() }
    }

    Write-AstraLog 'Inicialização: lendo tarefas agendadas...'
    try {
        foreach ($t in @(Get-ScheduledTask -ErrorAction Stop | Where-Object { $_.TaskPath -notlike '\Microsoft\*' })) {
            $act = @($t.Actions | Where-Object { $_.Execute }) | Select-Object -First 1
            if (-not $act) { continue }
            $trig = @($t.Triggers | ForEach-Object { $_.CimClass.CimClassName })
            $when = @()
            if ($trig -contains 'MSFT_TaskLogonTrigger') { $when += 'ao fazer login' }
            if ($trig -contains 'MSFT_TaskBootTrigger') { $when += 'ao ligar o PC' }
            if ($trig -contains 'MSFT_TaskDailyTrigger' -or $trig -contains 'MSFT_TaskTimeTrigger' -or $trig -contains 'MSFT_TaskWeeklyTrigger') { $when += 'por horário' }
            if ($trig -contains 'MSFT_TaskIdleTrigger') { $when += 'com o PC ocioso' }
            if (-not $when) { $when = @('por evento') }
            $cmd = if ($act.Arguments) { "`"$($act.Execute)`" $($act.Arguments)" } else { [string]$act.Execute }
            $list.Add((New-AstraAutorun -Kind 'task' -Name $t.TaskName -Command $cmd -Location ("Tarefa agendada $($t.TaskPath) · roda " + ($when -join ', ')) -Enabled ($t.State -ne 'Disabled') -Extra @{ TaskPath = $t.TaskPath; TaskName = $t.TaskName }))
        }
    } catch { Write-AstraLog "Tarefas agendadas: $($_.Exception.Message)" 'AVISO' }

    Write-AstraLog 'Inicialização: lendo serviços...'
    $saved = Get-AstraAutorunsState
    try {
        foreach ($s in @(Get-CimInstance Win32_Service -ErrorAction Stop)) {
            $isAuto = $s.StartMode -eq 'Auto'
            $wasAuto = $saved.ContainsKey("svc:$($s.Name)")
            if (-not $isAuto -and -not $wasAuto) { continue }
            $item = New-AstraAutorun -Kind 'service' -Name $s.DisplayName -Command ([string]$s.PathName) -Location "Serviço $($s.Name) · $(if ($isAuto) { 'Automático' } else { 'Manual (desligado pelo Astra)' })" -Enabled $isAuto -Extra @{ ServiceName = $s.Name }
            if ($item.Microsoft -or ([string]$s.PathName -match '(?i)\\Windows\\System32\\svchost\.exe' -and -not $wasAuto)) { $item.Microsoft = $true }
            $list.Add($item)
        }
    } catch { Write-AstraLog "Serviços: $($_.Exception.Message)" 'AVISO' }

    Write-AstraLog 'Inicialização: lendo drivers...'
    try {
        foreach ($d in @(Get-CimInstance Win32_SystemDriver -ErrorAction Stop | Where-Object { $_.StartMode -in 'Boot', 'System', 'Auto' })) {
            $list.Add((New-AstraAutorun -Kind 'driver' -Name $d.DisplayName -Command ([string]$d.PathName) -Location "Driver $($d.Name) · início $($d.StartMode)" -Enabled $true -CanToggle $false -Note 'Drivers não podem ser desligados por aqui: um driver errado pode impedir o Windows de ligar.'))
        }
    } catch { }

    Write-AstraLog 'Inicialização: verificando pontos avançados...'
    $wl = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
    $shell = [string](Get-AstraRegValue -Path $wl -Name 'Shell').Value
    if ($shell -and $shell.Trim().ToLower() -ne 'explorer.exe') {
        $list.Add((New-AstraAutorun -Kind 'advanced' -Name 'Winlogon Shell alterado' -Command $shell -Location $wl -Enabled $true -CanToggle $false -Note 'O normal é explorer.exe. Um valor diferente pode ser malware ou um programa de personalização.' -Extra @{ Suspicious = $true }))
    }
    $ui = [string](Get-AstraRegValue -Path $wl -Name 'Userinit').Value
    if ($ui -and ($ui.Trim().TrimEnd(',').ToLower() -notmatch '^[a-z]:\\windows\\system32\\userinit\.exe$')) {
        $list.Add((New-AstraAutorun -Kind 'advanced' -Name 'Winlogon Userinit alterado' -Command $ui -Location $wl -Enabled $true -CanToggle $false -Note 'O normal é só C:\Windows\system32\userinit.exe. Programas extras aqui rodam em todo login e é um truque comum de malware.' -Extra @{ Suspicious = $true }))
    }
    foreach ($ifeoRoot in 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options') {
        $r = Get-AstraRegBase $ifeoRoot
        try {
            $key = $r.Base.OpenSubKey($r.SubKey, $false)
            if ($key) {
                try {
                    foreach ($sub in $key.GetSubKeyNames()) {
                        $sk = $key.OpenSubKey($sub, $false)
                        if (-not $sk) { continue }
                        try {
                            $dbg = [string]$sk.GetValue('Debugger')
                            if ($dbg) { $list.Add((New-AstraAutorun -Kind 'advanced' -Name "Desvio ao abrir $sub" -Command $dbg -Location "IFEO\$sub" -Enabled $true -CanToggle $false -Note "Quando $sub é aberto, o Windows abre este programa no lugar. Às vezes é legítimo (Process Explorer), às vezes é malware." -Extra @{ Suspicious = $true })) }
                        } finally { $sk.Close() }
                    }
                } finally { $key.Close() }
            }
        } finally { $r.Base.Close() }
    }
    $ai = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Windows'
    $dlls = [string](Get-AstraRegValue -Path $ai -Name 'AppInit_DLLs').Value
    $load = (Get-AstraRegValue -Path $ai -Name 'LoadAppInit_DLLs').Value
    if ($dlls.Trim() -and [int]$load -eq 1) {
        $list.Add((New-AstraAutorun -Kind 'advanced' -Name 'AppInit_DLLs ativo' -Command $dlls -Location $ai -Enabled $true -CanToggle $false -Note 'DLLs carregadas dentro de quase todos os programas. Muito raro em uso legítimo hoje.' -Extra @{ Suspicious = $true }))
    }

    Write-AstraLog "Inicialização: $($list.Count) itens encontrados." 'OK'
    return $list.ToArray()
}

# Liga/desliga um item. Retorna $true se deu certo.
function Set-AstraAutorunEnabled {
    param([Parameter(Mandatory)]$Item, [bool]$Enabled)
    switch ($Item.Kind) {
        'program' { Set-AstraStartupEnabled -Approved $Item.Approved -ValueName $Item.ValueName -Enabled $Enabled }
        'task' {
            if ($Enabled) { Enable-ScheduledTask -TaskPath $Item.TaskPath -TaskName $Item.TaskName -ErrorAction Stop | Out-Null }
            else { Disable-ScheduledTask -TaskPath $Item.TaskPath -TaskName $Item.TaskName -ErrorAction Stop | Out-Null }
        }
        'service' {
            $st = Get-AstraAutorunsState
            $key = "svc:$($Item.ServiceName)"
            if ($Enabled) {
                $orig = if ($st.ContainsKey($key)) { $st[$key] } else { 'Automatic' }
                Set-AstraServiceStartup -Name $Item.ServiceName -Startup $orig
                [void]$st.Remove($key)
            } else {
                $cur = Get-AstraServiceStartup -Name $Item.ServiceName
                if (-not $st.ContainsKey($key)) { $st[$key] = $(if ($cur) { $cur } else { 'Automatic' }) }
                Set-AstraServiceStartup -Name $Item.ServiceName -Startup 'Manual'
            }
            Save-AstraAutorunsState $st
        }
        default { throw 'Este item não pode ser alterado por aqui.' }
    }
    return $true
}
