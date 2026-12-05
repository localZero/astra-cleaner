# Astra Cleaner Optimizations - teste de desempenho (antes e depois) e temperaturas

function Get-AstraBenchPath { return (Join-Path (Get-AstraDataPath) 'bench.json') }

function Get-AstraBenchHistory {
    $p = Get-AstraBenchPath
    try {
        if (Test-Path -LiteralPath $p) {
            $o = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json
            return @($o | ForEach-Object { $_ })
        }
    } catch { }
    return @()
}

function Initialize-AstraBenchNative {
    if ('AstraBench' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.Diagnostics;
public static class AstraBench {
    // Trabalho fixo de CPU em 1 núcleo: quanto menor o tempo, melhor
    public static double CpuMs() {
        var sw = Stopwatch.StartNew();
        double acc = 0;
        for (int r = 0; r < 3; r++) {
            for (int i = 1; i < 12000000; i++) { acc += Math.Sqrt(i) * (i % 7) / (i % 13 + 1); }
        }
        sw.Stop();
        if (acc == 42) Console.Write("");
        return sw.Elapsed.TotalMilliseconds;
    }
}
'@
}

function Invoke-AstraBenchmark {
    param([string]$Label = '')
    $m = [ordered]@{}
    Write-AstraLog 'Teste: medindo processador (1 núcleo)...'
    try { Initialize-AstraBenchNative; [void][AstraBench]::CpuMs(); $m['cpu'] = [math]::Round(([AstraBench]::CpuMs() + [AstraBench]::CpuMs()) / 2) } catch { $m['cpu'] = $null }

    Write-AstraLog 'Teste: medindo tempo para abrir programas...'
    $times = @()
    for ($i = 0; $i -lt 6; $i++) {
        $sw = [Diagnostics.Stopwatch]::StartNew()
        $p = Start-Process -FilePath "$env:SystemRoot\System32\cmd.exe" -ArgumentList '/c exit' -WindowStyle Hidden -PassThru
        $p.WaitForExit()
        $sw.Stop()
        $times += $sw.Elapsed.TotalMilliseconds
    }
    $m['launch'] = [math]::Round((($times | Sort-Object | Select-Object -Skip 1 -First 4) | Measure-Object -Average).Average, 1)

    Write-AstraLog 'Teste: medindo velocidade de gravação do disco...'
    try {
        $file = Join-Path $env:TEMP 'astra-bench.tmp'
        $buf = New-Object byte[] (4MB)
        (New-Object Random).NextBytes($buf)
        $sw = [Diagnostics.Stopwatch]::StartNew()
        $fs = New-Object IO.FileStream($file, [IO.FileMode]::Create, [IO.FileAccess]::Write, [IO.FileShare]::None, [int]4MB, [IO.FileOptions]::WriteThrough)
        try { for ($i = 0; $i -lt 64; $i++) { $fs.Write($buf, 0, $buf.Length) }; $fs.Flush($true) } finally { $fs.Close() }
        $sw.Stop()
        $m['disk'] = [math]::Round(256 / $sw.Elapsed.TotalSeconds)
        Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
    } catch { $m['disk'] = $null }

    Write-AstraLog 'Teste: medindo latência de rede...'
    try {
        $png = New-Object Net.NetworkInformation.Ping
        $vals = @()
        for ($i = 0; $i -lt 6; $i++) { $r = $png.Send('1.1.1.1', 1500); if ($r.Status -eq 'Success') { $vals += $r.RoundtripTime } }
        $m['ping'] = if ($vals) { [math]::Round(($vals | Measure-Object -Average).Average, 1) } else { $null }
    } catch { $m['ping'] = $null }

    Write-AstraLog 'Teste: lendo memória, processos e serviços...'
    $os = Get-CimInstance Win32_OperatingSystem
    $m['ram'] = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB, 2)
    $m['procs'] = @(Get-Process).Count
    $m['services'] = @(Get-Service | Where-Object { $_.Status -eq 'Running' }).Count
    try {
        $ev = Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Diagnostics-Performance/Operational'; Id = 100 } -MaxEvents 1 -ErrorAction Stop
        $d = Get-AstraEventData $ev
        $m['boot'] = [math]::Round([double]$d['BootTime'] / 1000, 1)
    } catch { $m['boot'] = $null }

    $hist = @(Get-AstraBenchHistory)
    if (-not $Label) { $Label = if ($hist.Count -eq 0) { 'Antes' } else { 'Depois' } }
    $entry = [pscustomobject]@{ time = (Get-Date).ToString('s'); label = $Label; m = [pscustomobject]$m }
    $hist = @($hist) + $entry
    if ($hist.Count -gt 20) { $hist = $hist[($hist.Count - 20)..($hist.Count - 1)] }
    ConvertTo-Json -InputObject @($hist) -Depth 5 | Set-Content -LiteralPath (Get-AstraBenchPath) -Encoding UTF8
    Write-AstraLog 'Teste de desempenho concluído.' 'OK'
    return @{ History = @($hist) }
}

function Clear-AstraBenchHistory {
    Remove-Item -LiteralPath (Get-AstraBenchPath) -Force -ErrorAction SilentlyContinue
}

function Get-AstraBenchMetrics {
    # Key, rótulo, unidade, menor é melhor?
    return @(
        @{ Key = 'boot'; Label = 'Tempo de boot (último)'; Unit = 's'; Lower = $true }
        @{ Key = 'launch'; Label = 'Tempo para abrir um programa'; Unit = 'ms'; Lower = $true }
        @{ Key = 'cpu'; Label = 'Teste de CPU (1 núcleo)'; Unit = 'ms'; Lower = $true }
        @{ Key = 'disk'; Label = 'Gravação no disco'; Unit = 'MB/s'; Lower = $false }
        @{ Key = 'ping'; Label = 'Ping (1.1.1.1)'; Unit = 'ms'; Lower = $true }
        @{ Key = 'ram'; Label = 'RAM em uso'; Unit = 'GB'; Lower = $true }
        @{ Key = 'procs'; Label = 'Processos abertos'; Unit = ''; Lower = $true }
        @{ Key = 'services'; Label = 'Serviços rodando'; Unit = ''; Lower = $true }
    )
}

# ---------- Temperaturas (runspace próprio, leve) ----------
$Script:AstraTempScript = @'
param($Sync)
$smi = @("$env:SystemRoot\System32\nvidia-smi.exe", "$env:ProgramFiles\NVIDIA Corporation\NVSMI\nvidia-smi.exe") | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
$acpiOk = $true
while (-not $Sync.Stop) {
    $cpu = $null
    if ($acpiOk) {
        try {
            $z = @(Get-CimInstance -Namespace root/wmi -ClassName MSAcpi_ThermalZoneTemperature -ErrorAction Stop)
            $vals = @($z | ForEach-Object { [double]$_.CurrentTemperature / 10 - 273.15 } | Where-Object { $_ -gt 5 -and $_ -lt 125 })
            if ($vals) { $cpu = [math]::Round(($vals | Measure-Object -Maximum).Maximum) } else { $acpiOk = $false }
        } catch { $acpiOk = $false }
    }
    $gpu = $null; $gpuLoad = $null
    if ($smi) {
        try {
            $o = (& $smi --query-gpu=temperature.gpu,utilization.gpu --format=csv,noheader,nounits 2>$null | Select-Object -First 1)
            if ($o) { $p = $o -split ','; $gpu = [int]$p[0].Trim(); $gpuLoad = [int]$p[1].Trim() }
        } catch { }
    }
    $Sync.Temps = @{ Cpu = $cpu; Gpu = $gpu; GpuLoad = $gpuLoad; HasSmi = [bool]$smi; At = [DateTime]::Now }
    for ($i = 0; $i -lt 20 -and -not $Sync.Stop; $i++) { Start-Sleep -Milliseconds 100 }
}
'@

function Start-AstraTempMonitor {
    try {
        $rs = [runspacefactory]::CreateRunspace()
        $rs.Open()
        $ps = [powershell]::Create()
        $ps.Runspace = $rs
        [void]$ps.AddScript($Script:AstraTempScript).AddArgument($Script:Sync)
        $Script:TempMon = @{ PS = $ps; RS = $rs; Handle = $ps.BeginInvoke() }
    } catch { Write-AstraLog "Monitor de temperatura indisponível: $($_.Exception.Message)" 'AVISO' }
}

function Stop-AstraTempMonitor {
    $Script:Sync.Stop = $true
    if ($Script:TempMon) {
        try { [void]$Script:TempMon.Handle.AsyncWaitHandle.WaitOne(2500); $Script:TempMon.PS.Dispose(); $Script:TempMon.RS.Dispose() } catch { }
    }
}
