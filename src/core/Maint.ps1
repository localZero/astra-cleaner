# Astra Cleaner Optimizations - Windows Update manual, discos, duplicados, rede, manutenção agendada, backup de drivers e kit

# ---------- Windows Update manual (funciona mesmo com o Windows Update desligado) ----------
function Use-AstraWuService {
    param([scriptblock]$Body)
    $prev = Get-AstraServiceStartup -Name 'wuauserv'
    $changed = $false
    try {
        if ($prev -eq 'Disabled') { Set-AstraServiceStartup -Name 'wuauserv' -Startup 'Manual'; $changed = $true; Write-AstraLog 'Windows Update: ligando o serviço só durante esta tarefa...' }
        try { Start-Service -Name wuauserv -ErrorAction Stop } catch { throw "Não consegui iniciar o serviço do Windows Update: $($_.Exception.Message)" }
        return (& $Body)
    } finally {
        if ($changed) {
            try { Set-AstraServiceStartup -Name 'wuauserv' -Startup 'Disabled'; Write-AstraLog 'Windows Update: serviço desligado de novo, como estava.' 'OK' } catch { Write-AstraLog "Windows Update: não consegui desligar o serviço de novo: $($_.Exception.Message)" 'AVISO' }
        }
    }
}

function ConvertTo-AstraWuItem {
    param($U)
    $cats = @($U.Categories | ForEach-Object { [string]$_.Name })
    $kb = @($U.KBArticleIDs | ForEach-Object { "KB$_" }) -join ', '
    $title = [string]$U.Title
    $kind = 'outro'
    if ([int]$U.Type -eq 2 -or ($cats -match '^Drivers?$')) { $kind = 'driver' }
    elseif ($title -match 'Defender|Antimalware|Security Intelligence|Intelig.ncia de Seguran') { $kind = 'defender' }
    elseif ($cats -match 'Security|Seguran|Critical|Cr.ticas' -or $title -match 'Cumulative|Cumulativa|Seguran|Security') { $kind = 'seguranca' }
    if ($title -match 'Preview|Pr.via|Visualiza') { $kind = 'previa' }
    $size = [int64]0
    try { $size = [int64]$U.MaxDownloadSize } catch { }
    return @{ Id = [string]$U.Identity.UpdateID; Title = $title; Kb = $kb; Size = $size; Kind = $kind; Severity = [string]$U.MsrcSeverity; Reboot = [bool]$U.InstallationBehavior.RebootBehavior }
}

function Get-AstraWuUpdates {
    Write-AstraLog 'Windows Update: procurando atualizações (pode levar alguns minutos)...'
    return (Use-AstraWuService {
            $s = New-Object -ComObject Microsoft.Update.Session
            $s.ClientApplicationID = 'Astra Cleaner'
            $res = $s.CreateUpdateSearcher().Search('IsInstalled=0 and IsHidden=0')
            $list = New-Object System.Collections.Generic.List[object]
            foreach ($u in $res.Updates) { $list.Add((ConvertTo-AstraWuItem $u)) }
            $order = @{ seguranca = 0; defender = 1; driver = 2; outro = 3; previa = 4 }
            Write-AstraLog "Windows Update: $($list.Count) atualização(ões) disponível(is)." 'OK'
            @{ Items = @($list.ToArray() | Sort-Object { $order[$_.Kind] }, { $_.Title }) }
        })
}

function Install-AstraWuUpdates {
    param([string[]]$Ids)
    return (Use-AstraWuService {
            $s = New-Object -ComObject Microsoft.Update.Session
            $s.ClientApplicationID = 'Astra Cleaner'
            Write-AstraLog 'Windows Update: preparando as atualizações escolhidas...'
            $res = $s.CreateUpdateSearcher().Search('IsInstalled=0 and IsHidden=0')
            $todo = @($res.Updates | Where-Object { $Ids -contains [string]$_.Identity.UpdateID })
            $ok = 0; $fail = 0; $reboot = $false; $i = 0
            foreach ($u in $todo) {
                $i++
                $title = [string]$u.Title
                try {
                    if (-not $u.EulaAccepted) { $u.AcceptEula() }
                    $col = New-Object -ComObject Microsoft.Update.UpdateColl
                    [void]$col.Add($u)
                    if (-not $u.IsDownloaded) {
                        Write-AstraLog "Baixando ($i de $($todo.Count)): $title"
                        $d = $s.CreateUpdateDownloader(); $d.Updates = $col
                        $dr = $d.Download()
                        if ($dr.ResultCode -ne 2 -and $dr.ResultCode -ne 3) { throw "download falhou (código $($dr.ResultCode))" }
                    }
                    Write-AstraLog "Instalando ($i de $($todo.Count)): $title"
                    $inst = $s.CreateUpdateInstaller(); $inst.Updates = $col
                    $ir = $inst.Install()
                    if ($ir.ResultCode -eq 2 -or $ir.ResultCode -eq 3) {
                        $ok++
                        if ($ir.RebootRequired) { $reboot = $true }
                        Write-AstraLog "  Instalada: $title" 'OK'
                    } else { throw "instalação falhou (código $($ir.ResultCode), HResult $('0x{0:X8}' -f $ir.HResult))" }
                } catch { $fail++; Write-AstraLog "  $title : $($_.Exception.Message)" 'ERRO' }
            }
            Write-AstraLog "Windows Update: $ok instalada(s), $fail com problema." 'OK'
            @{ Ok = $ok; Fail = $fail; Reboot = $reboot }
        })
}

# ---------- Saúde dos discos ----------
function Get-AstraDiskHealth {
    Write-AstraLog 'Discos: lendo a saúde dos SSDs e HDs...'
    $trim = $null
    try { $q = (& fsutil.exe behavior query DisableDeleteNotify 2>$null) -join ' '; if ($q -match 'NTFS DisableDeleteNotify = (\d)') { $trim = ($Matches[1] -eq '0') } } catch { }
    $fail = @{}
    try { foreach ($f in @(Get-CimInstance -Namespace root/wmi -ClassName MSStorageDriver_FailurePredictStatus -ErrorAction Stop)) { if ($f.PredictFailure) { $fail[$f.InstanceName] = $true } } } catch { }
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($d in @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Sort-Object DeviceId)) {
        $rc = $null
        try { $rc = $d | Get-StorageReliabilityCounter -ErrorAction Stop } catch { }
        $media = switch ([string]$d.MediaType) { 'SSD' { 'SSD' } 'HDD' { 'HD' } default { 'Disco' } }
        if ([string]$d.BusType -eq 'NVMe') { $media = 'SSD NVMe' }
        $vol = @()
        try { foreach ($p in @(Get-Partition -DiskNumber ([int]$d.DeviceId) -ErrorAction Stop | Where-Object DriveLetter)) { $vol += "$($p.DriveLetter):" } } catch { }
        $x = @{
            Name = [string]$d.FriendlyName; Media = $media; Bus = [string]$d.BusType
            SizeGb = [math]::Round([double]$d.Size / 1GB); Health = [string]$d.HealthStatus; Op = (@($d.OperationalStatus) -join ', ')
            Temp = $null; Wear = $null; Hours = $null; ReadErr = $null; Drives = ($vol -join ' ')
        }
        if ($rc) {
            if ($rc.Temperature -gt 0) { $x.Temp = [int]$rc.Temperature }
            if ($null -ne $rc.Wear) { $x.Wear = [int]$rc.Wear }
            if ($rc.PowerOnHours -gt 0) { $x.Hours = [int]$rc.PowerOnHours }
            if ($null -ne $rc.ReadErrorsUncorrected) { $x.ReadErr = [int64]$rc.ReadErrorsUncorrected }
        }
        $issues = @()
        if ($x.Health -and $x.Health -ne 'Healthy') { $issues += "o Windows marca este disco como '$($x.Health)'" }
        if ($fail.Count -gt 0 -and $x.Bus -ne 'NVMe') { $issues += 'o SMART de um dos discos SATA avisa que ele pode falhar em breve (confira no CrystalDiskInfo qual é)' }
        if ($x.Wear -ge 80) { $issues += "desgaste em $($x.Wear)%" }
        if ($x.ReadErr -gt 0) { $issues += "$($x.ReadErr) erros de leitura não corrigidos" }
        if ($x.Temp -ge 60) { $issues += "temperatura alta ($($x.Temp) °C)" }
        $x.Issues = $issues
        $x.Level = if ($issues.Count -eq 0) { 'ok' } elseif ($x.Health -ne 'Healthy' -or $x.ReadErr -gt 0 -or $x.Wear -ge 90) { 'ruim' } else { 'atencao' }
        $list.Add($x)
    }
    Write-AstraLog "Discos: $($list.Count) verificado(s)." 'OK'
    return @{ Disks = $list.ToArray(); Trim = $trim }
}

function Enable-AstraTrim {
    & fsutil.exe behavior set DisableDeleteNotify 0 | Out-Null
    Write-AstraLog 'TRIM ativado para SSDs.' 'OK'
}

# ---------- Arquivos duplicados ----------
function Find-AstraDuplicates {
    param([string]$Root, [int64]$MinBytes = 1MB)
    Write-AstraLog "Duplicados: lendo arquivos em $Root (pode demorar em pastas grandes)..."
    $skip = '\\(Windows|Program Files|Program Files \(x86\)|ProgramData|\$Recycle\.Bin|System Volume Information|AppData)\\'
    $bySize = @{}
    $count = 0
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($Root)
    while ($stack.Count -gt 0) {
        $dir = $stack.Pop()
        if (($dir + '\') -match $skip) { continue }
        try { foreach ($s in [IO.Directory]::EnumerateDirectories($dir)) { $a = [IO.File]::GetAttributes($s); if (-not ($a -band [IO.FileAttributes]::ReparsePoint)) { $stack.Push($s) } } } catch { }
        try {
            foreach ($f in [IO.Directory]::EnumerateFiles($dir)) {
                try {
                    $fi = New-Object IO.FileInfo($f)
                    if ($fi.Length -lt $MinBytes) { continue }
                    $count++
                    if (-not $bySize.ContainsKey($fi.Length)) { $bySize[$fi.Length] = New-Object System.Collections.Generic.List[object] }
                    $bySize[$fi.Length].Add($fi)
                } catch { }
            }
        } catch { }
    }
    Write-AstraLog "Duplicados: $count arquivo(s) de 1 MB ou mais. Comparando conteúdo..."
    $sha = [Security.Cryptography.SHA256]::Create()
    $groups = New-Object System.Collections.Generic.List[object]
    $hashOf = {
        param($fi, [int]$Limit)
        $fs = [IO.File]::Open($fi.FullName, 'Open', 'Read', 'ReadWrite')
        try {
            if ($Limit -gt 0) { $buf = New-Object byte[] ([math]::Min($Limit, $fi.Length)); [void]$fs.Read($buf, 0, $buf.Length); return [BitConverter]::ToString($sha.ComputeHash($buf)) }
            return [BitConverter]::ToString($sha.ComputeHash($fs))
        } finally { $fs.Close() }
    }
    foreach ($size in @($bySize.Keys | Sort-Object -Descending)) {
        $cands = $bySize[$size]
        if ($cands.Count -lt 2) { continue }
        # 1º passo: só o começo do arquivo; 2º passo: arquivo inteiro
        $quick = @{}
        foreach ($fi in $cands) { try { $h = & $hashOf $fi 65536; if (-not $quick.ContainsKey($h)) { $quick[$h] = New-Object System.Collections.Generic.List[object] }; $quick[$h].Add($fi) } catch { } }
        foreach ($q in $quick.Values) {
            if ($q.Count -lt 2) { continue }
            $full = @{}
            foreach ($fi in $q) { try { $h = & $hashOf $fi 0; if (-not $full.ContainsKey($h)) { $full[$h] = New-Object System.Collections.Generic.List[object] }; $full[$h].Add($fi) } catch { } }
            foreach ($g in $full.Values) {
                if ($g.Count -lt 2) { continue }
                $files = @($g.ToArray() | Sort-Object LastWriteTime | ForEach-Object { @{ Path = $_.FullName; Date = $_.LastWriteTime.ToString('dd/MM/yyyy') } })
                $groups.Add(@{ Size = [int64]$size; Files = $files; Waste = [int64]$size * ($files.Count - 1) })
                if ($groups.Count -ge 300) { break }
            }
        }
        if ($groups.Count -ge 300) { break }
    }
    $sha.Dispose()
    $waste = [int64]0; foreach ($g in $groups) { $waste += $g.Waste }
    Write-AstraLog "Duplicados: $($groups.Count) grupo(s), $(Format-AstraSize $waste) podem ser liberados." 'OK'
    return @{ Groups = @($groups.ToArray() | Sort-Object { $_.Waste } -Descending); Waste = $waste; Scanned = $count }
}

function Remove-AstraDuplicates {
    param([string[]]$Paths)
    $ok = 0; $fail = 0; $bytes = [int64]0
    foreach ($p in $Paths) {
        try { $len = (Get-Item -LiteralPath $p).Length; Remove-AstraToRecycle -Path $p; $ok++; $bytes += $len }
        catch { $fail++; Write-AstraLog "  $p : $($_.Exception.Message)" 'AVISO' }
    }
    Write-AstraLog "Duplicados: $ok arquivo(s) enviados para a Lixeira ($(Format-AstraSize $bytes))." 'OK'
    return @{ Ok = $ok; Fail = $fail; Bytes = $bytes }
}

# ---------- DNS ----------
function Get-AstraDnsProviders {
    return @(
        @{ Key = 'cloudflare'; Name = 'Cloudflare'; Servers = @('1.1.1.1', '1.0.0.1') }
        @{ Key = 'google'; Name = 'Google'; Servers = @('8.8.8.8', '8.8.4.4') }
        @{ Key = 'quad9'; Name = 'Quad9'; Servers = @('9.9.9.9', '149.112.112.112') }
        @{ Key = 'opendns'; Name = 'OpenDNS'; Servers = @('208.67.222.222', '208.67.220.220') }
        @{ Key = 'adguard'; Name = 'AdGuard (bloqueia anúncios)'; Servers = @('94.140.14.14', '94.140.15.15') }
    )
}

function Get-AstraActiveAdapters {
    $cfg = @(Get-NetIPConfiguration -ErrorAction SilentlyContinue | Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' })
    return @($cfg | Where-Object { $_.InterfaceDescription -notmatch 'VPN|TAP|WireGuard|Wintun|Virtual|Hyper-V|Loopback' })
}

function Test-AstraDnsServer {
    param([string]$Server)
    $domains = 'google.com', 'youtube.com', 'wikipedia.org', 'microsoft.com', 'amazon.com', 'netflix.com', 'globo.com', 'github.com'
    $times = @()
    $fails = 0
    foreach ($d in $domains) {
        $sw = [Diagnostics.Stopwatch]::StartNew()
        try { [void](Resolve-DnsName -Name $d -Server $Server -DnsOnly -NoHostsFile -QuickTimeout -Type A -ErrorAction Stop); $sw.Stop(); $times += $sw.Elapsed.TotalMilliseconds }
        catch { $fails++ }
    }
    if ($times.Count -eq 0) { return @{ Ms = $null; Fails = $fails } }
    $sorted = @($times | Sort-Object)
    return @{ Ms = [math]::Round($sorted[[int][math]::Floor($sorted.Count / 2)]); Fails = $fails }
}

function Invoke-AstraDnsBenchmark {
    Write-AstraLog 'DNS: medindo a velocidade de cada servidor na sua internet...'
    $ad = @(Get-AstraActiveAdapters)
    $current = @()
    foreach ($a in $ad) { $current += @(Get-DnsClientServerAddress -InterfaceIndex $a.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | ForEach-Object { $_.ServerAddresses }) }
    $current = @($current | Where-Object { $_ } | Select-Object -Unique)
    $res = New-Object System.Collections.Generic.List[object]
    if ($current.Count -gt 0) {
        $t = Test-AstraDnsServer $current[0]
        $res.Add(@{ Key = 'atual'; Name = "Atual ($($current -join ', '))"; Servers = $current; Ms = $t.Ms; Fails = $t.Fails; Current = $true })
    }
    foreach ($p in (Get-AstraDnsProviders)) {
        # 2 rodadas: a 1ª aquece o cache do servidor
        [void](Test-AstraDnsServer $p.Servers[0])
        $t = Test-AstraDnsServer $p.Servers[0]
        $x = $p.Clone(); $x.Ms = $t.Ms; $x.Fails = $t.Fails; $x.Current = (@($current) -contains $p.Servers[0])
        $res.Add($x)
        Write-AstraLog "  $($p.Name): $(if ($null -ne $t.Ms) { "$($t.Ms) ms" } else { 'sem resposta' })"
    }
    $sorted = @($res.ToArray() | Sort-Object { if ($null -eq $_.Ms) { 99999 } else { $_.Ms } })
    Write-AstraLog 'DNS: teste concluído.' 'OK'
    return @{ Items = $sorted; Adapters = @($ad | ForEach-Object { $_.InterfaceAlias }) }
}

function Get-AstraDnsBackupPath { return (Join-Path (Get-AstraDataPath) 'dns-backup.json') }

function Set-AstraDns {
    param([string[]]$Servers)
    $bk = Get-AstraDnsBackupPath
    $ad = @(Get-AstraActiveAdapters)
    if ($ad.Count -eq 0) { throw 'Nenhuma conexão de internet ativa encontrada.' }
    if (-not (Test-Path -LiteralPath $bk)) {
        $save = @()
        foreach ($a in $ad) {
            $dhcp = $true
            try { $dhcp = -not (Get-ItemProperty -LiteralPath "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$($a.NetAdapter.InterfaceGuid)" -Name NameServer -ErrorAction Stop).NameServer } catch { }
            $cur = @(Get-DnsClientServerAddress -InterfaceIndex $a.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | ForEach-Object { $_.ServerAddresses })
            $save += @{ Alias = $a.InterfaceAlias; Dhcp = $dhcp; Servers = $cur }
        }
        ($save | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath $bk -Encoding UTF8
    }
    foreach ($a in $ad) {
        Set-DnsClientServerAddress -InterfaceIndex $a.InterfaceIndex -ServerAddresses $Servers -ErrorAction Stop
        Write-AstraLog "DNS de '$($a.InterfaceAlias)' agora é $($Servers -join ', ')." 'OK'
    }
    Clear-DnsClientCache -ErrorAction SilentlyContinue
}

function Restore-AstraDns {
    $bk = Get-AstraDnsBackupPath
    if (-not (Test-Path -LiteralPath $bk)) { return $false }
    $items = @(Get-Content -LiteralPath $bk -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })
    foreach ($s in $items) {
        $a = Get-NetAdapter -Name $s.Alias -ErrorAction SilentlyContinue
        if (-not $a) { continue }
        if ($s.Dhcp -or -not $s.Servers) { Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ResetServerAddresses }
        else { Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ServerAddresses @($s.Servers) }
        Write-AstraLog "DNS de '$($s.Alias)' voltou ao que era antes." 'OK'
    }
    Remove-Item -LiteralPath $bk -Force -ErrorAction SilentlyContinue
    Clear-DnsClientCache -ErrorAction SilentlyContinue
    return $true
}

# ---------- Reparo de internet com 1 clique ----------
function Test-AstraInternet {
    $ping = $false; $dns = $false; $web = $false
    try { $ping = [bool](Test-Connection -ComputerName 1.1.1.1 -Count 2 -Quiet -ErrorAction Stop) } catch { }
    try { [void](Resolve-DnsName -Name 'www.microsoft.com' -DnsOnly -QuickTimeout -ErrorAction Stop); $dns = $true } catch { }
    try {
        $r = [Net.WebRequest]::Create('http://www.msftconnecttest.com/connecttest.txt'); $r.Timeout = 6000
        $resp = $r.GetResponse(); $sr = New-Object IO.StreamReader($resp.GetResponseStream()); $txt = $sr.ReadToEnd(); $resp.Close()
        $web = $txt -match 'Microsoft Connect Test'
    } catch { }
    return @{ Ping = $ping; Dns = $dns; Web = $web; Ok = ($ping -and $dns -and $web) }
}

function Repair-AstraInternet {
    Write-AstraLog 'Internet: testando a conexão antes do reparo...'
    $before = Test-AstraInternet
    Write-AstraLog "  Antes: ping $(if ($before.Ping) { 'ok' } else { 'falhou' }), DNS $(if ($before.Dns) { 'ok' } else { 'falhou' }), sites $(if ($before.Web) { 'ok' } else { 'falharam' })"
    Write-AstraLog 'Internet: limpando o cache de DNS...'
    & ipconfig.exe /flushdns | Out-Null
    Write-AstraLog 'Internet: removendo proxy do sistema esquecido (WinHTTP)...'
    & netsh.exe winhttp reset proxy | Out-Null
    Write-AstraLog 'Internet: renovando o endereço IP...'
    & ipconfig.exe /release | Out-Null
    & ipconfig.exe /renew | Out-Null
    Write-AstraLog 'Internet: reiniciando as placas de rede...'
    foreach ($a in @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up')) {
        try { Restart-NetAdapter -Name $a.Name -Confirm:$false -ErrorAction Stop } catch { }
    }
    Start-Sleep -Seconds 8
    & ipconfig.exe /registerdns | Out-Null
    $after = Test-AstraInternet
    for ($i = 0; $i -lt 3 -and -not $after.Ok; $i++) { Start-Sleep -Seconds 4; $after = Test-AstraInternet }
    Write-AstraLog "  Depois: ping $(if ($after.Ping) { 'ok' } else { 'falhou' }), DNS $(if ($after.Dns) { 'ok' } else { 'falhou' }), sites $(if ($after.Web) { 'ok' } else { 'falharam' })" $(if ($after.Ok) { 'OK' } else { 'AVISO' })
    if ($after.Ok -and -not $before.Ok) { return 'Internet consertada. A conexão voltou a funcionar.' }
    if ($after.Ok) { return 'Reparo feito e a internet está funcionando normalmente (ela já estava ok antes do teste).' }
    if ($after.Ping -and -not $after.Dns) { return 'A conexão existe, mas o DNS não responde. Use o Teste de DNS aqui em Ferramentas e escolha outro servidor.' }
    return 'O reparo rápido não resolveu. Tente "Resetar a rede" (pede reinício) ou reinicie o modem/roteador.'
}

# ---------- Manutenção agendada ----------
function Get-AstraMaintPath { return (Join-Path (Get-AstraDataPath) 'maintenance.json') }

function Get-AstraMaintConfig {
    $p = Get-AstraMaintPath
    $cfg = @{ Enabled = $false; Day = 'Sunday'; Hour = 20; Items = @('user-temp', 'win-temp', 'wu-cache', 'do-cache', 'thumbs', 'crash'); LastRun = ''; LastFreed = 0 }
    try {
        if (Test-Path -LiteralPath $p) {
            $j = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($k in @($cfg.Keys)) { if ($j.PSObject.Properties[$k]) { $cfg[$k] = $j.$k } }
            $cfg.Items = @($cfg.Items)
        }
    } catch { }
    $t = Get-ScheduledTask -TaskName 'Astra Cleaner - Manutenção' -ErrorAction SilentlyContinue
    $cfg.Enabled = [bool]$t
    return $cfg
}

function Save-AstraMaintConfig {
    param([hashtable]$Cfg)
    ($Cfg | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath (Get-AstraMaintPath) -Encoding UTF8
}

function Set-AstraMaintSchedule {
    param([bool]$Enabled, [string]$Day, [int]$Hour, [string]$ScriptPath)
    $name = 'Astra Cleaner - Manutenção'
    Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue
    $cfg = Get-AstraMaintConfig
    $cfg.Day = $Day; $cfg.Hour = $Hour
    if ($Enabled) {
        if (-not $ScriptPath -or -not (Test-Path -LiteralPath $ScriptPath)) { throw 'Não encontrei o arquivo do Astra para agendar.' }
        # A tarefa roda como administrador. Se apontasse para a pasta onde você baixou o Astra
        # (ex.: D:\ ou Downloads), qualquer programa sem permissão de admin poderia trocar o arquivo
        # e ganhar acesso de admin na próxima execução. Por isso ela usa uma cópia em pasta protegida.
        $safe = Update-AstraMaintCopy -Source $ScriptPath -Force
        $act = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$safe`" -Maintenance"
        $trg = New-ScheduledTaskTrigger -Weekly -DaysOfWeek $Day -At ([datetime]::Today.AddHours($Hour))
        $user = [Security.Principal.WindowsIdentity]::GetCurrent().Name
        $pr = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Highest
        $set = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 1)
        Register-ScheduledTask -TaskName $name -Action $act -Trigger $trg -Principal $pr -Settings $set -Description 'Limpeza semanal de arquivos temporários feita pelo Astra Cleaner.' -Force | Out-Null
        Write-AstraLog "Manutenção agendada: toda semana, $Day às $($Hour)h." 'OK'
    } else { Write-AstraLog 'Manutenção agendada desligada.' 'OK' }
    Save-AstraMaintConfig $cfg
}

function Get-AstraMaintCopyPath { return (Join-Path (Join-Path (Get-AstraDataPath) 'bin') 'AstraCleaner.ps1') }

# Mantém a cópia protegida usada pela tarefa agendada igual à versão que você abriu
function Update-AstraMaintCopy {
    param([string]$Source, [switch]$Force)
    $dst = Get-AstraMaintCopyPath
    if (-not $Force -and -not (Test-Path -LiteralPath $dst)) { return $null }
    if (-not $Source -or -not (Test-Path -LiteralPath $Source)) { return $dst }
    if ([IO.Path]::GetFullPath($Source) -eq [IO.Path]::GetFullPath($dst)) { return $dst }
    New-Item -ItemType Directory -Path (Split-Path -Parent $dst) -Force | Out-Null
    $same = (Test-Path -LiteralPath $dst) -and ((Get-FileHash -LiteralPath $Source).Hash -eq (Get-FileHash -LiteralPath $dst).Hash)
    if (-not $same) { Copy-Item -LiteralPath $Source -Destination $dst -Force }
    return $dst
}

# Executado pela tarefa agendada (sem janela)
function Invoke-AstraMaintenance {
    $cfg = Get-AstraMaintConfig
    Write-AstraLog 'Manutenção agendada: começando a limpeza...'
    $total = [int64]0
    foreach ($c in (Get-AstraCleanupTargets | Where-Object { @($cfg.Items) -contains $_.Id })) {
        try { $total += [int64](Invoke-AstraCleanupTarget -Target $c) } catch { Write-AstraLog "$($c.Name): $($_.Exception.Message)" 'AVISO' }
    }
    Add-AstraFreed -Bytes $total
    $cfg.LastRun = (Get-Date).ToString('dd/MM/yyyy HH:mm'); $cfg.LastFreed = $total
    Save-AstraMaintConfig $cfg
    Write-AstraLog "Manutenção agendada: $(Format-AstraSize $total) liberados." 'OK'
}

# ---------- Backup e restauração de drivers ----------
function Backup-AstraDrivers {
    param([string]$Dest)
    if (-not (Test-Path -LiteralPath $Dest)) { New-Item -ItemType Directory -Path $Dest -Force | Out-Null }
    Write-AstraLog "Drivers: copiando os drivers instalados para $Dest (pode levar alguns minutos)..."
    $out = & pnputil.exe /export-driver * "$Dest" 2>&1
    $code = $LASTEXITCODE
    $n = @(Get-ChildItem -LiteralPath $Dest -Filter *.inf -Recurse -ErrorAction SilentlyContinue).Count
    if ($n -eq 0) {
        Write-AstraLog 'pnputil não exportou nada, tentando com o DISM...' 'AVISO'
        try { Export-WindowsDriver -Online -Destination $Dest -ErrorAction Stop | Out-Null } catch { throw "Falha ao exportar drivers: $($_.Exception.Message)" }
        $n = @(Get-ChildItem -LiteralPath $Dest -Filter *.inf -Recurse -ErrorAction SilentlyContinue).Count
    }
    $size = [int64]0
    foreach ($f in @(Get-ChildItem -LiteralPath $Dest -File -Recurse -ErrorAction SilentlyContinue)) { $size += $f.Length }
    @{ Created = (Get-Date).ToString('dd/MM/yyyy HH:mm'); Computer = $env:COMPUTERNAME; Drivers = $n } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $Dest 'astra-drivers.json') -Encoding UTF8
    Write-AstraLog "Drivers: $n driver(s) salvos ($(Format-AstraSize $size))." 'OK'
    return @{ Count = $n; Size = $size; Path = $Dest }
}

function Restore-AstraDrivers {
    param([string]$Source)
    $n = @(Get-ChildItem -LiteralPath $Source -Filter *.inf -Recurse -ErrorAction SilentlyContinue).Count
    if ($n -eq 0) { throw 'Essa pasta não tem drivers (.inf). Escolha a pasta criada pelo backup.' }
    Write-AstraLog "Drivers: instalando $n driver(s) do backup (pode levar vários minutos)..."
    $out = & pnputil.exe /add-driver (Join-Path $Source '*.inf') /subdirs /install 2>&1
    $added = @($out | Where-Object { $_ -match 'Added|Adicionad|successfully|êxito' }).Count
    Write-AstraLog "Drivers: restauração concluída. Pacotes processados: $n." 'OK'
    return @{ Count = $n; Reboot = (@($out | Where-Object { $_ -match 'reboot|reinicia' }).Count -gt 0) }
}

# ---------- Kit pós-formatação ----------
function Get-AstraWingetExport {
    Write-AstraLog 'Kit: listando programas instalados que o winget sabe reinstalar...'
    $tmp = Join-Path (Get-AstraSecureDir -Name 'kit') 'winget-export.json'
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    [void](Invoke-AstraWinget @('export', '-o', $tmp, '--source', 'winget', '--accept-source-agreements', '--disable-interactivity'))
    $ids = @()
    if (Test-Path -LiteralPath $tmp) {
        $j = Get-Content -LiteralPath $tmp -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($s in @($j.Sources)) { foreach ($p in @($s.Packages)) { if ($p.PackageIdentifier) { $ids += [string]$p.PackageIdentifier } } }
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    }
    $names = @{}
    foreach ($c in (Get-AstraWingetCatalog)) { $names[$c.Id] = $c.Name }
    $list = @($ids | Sort-Object -Unique | Where-Object { $_ -notmatch '^Microsoft\.(VCRedist|DotNet|UI\.Xaml|VCLibs|WindowsAppRuntime|AppInstaller|Edge|EdgeWebView)' } | ForEach-Object { @{ Id = $_; Name = $(if ($names.ContainsKey($_)) { $names[$_] } else { $_ }) } })
    Write-AstraLog "Kit: $($list.Count) programa(s) encontrados." 'OK'
    return @{ Items = $list }
}
