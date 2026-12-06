# Gera dist\AstraCleaner.ps1 (arquivo único) a partir de src\ e config\
# Uso: powershell -ExecutionPolicy Bypass -File .\build.ps1
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$version = (Get-Content (Join-Path $root 'VERSION') -Raw).Trim()
$sb = New-Object System.Text.StringBuilder
function Add-Text([string]$t) { [void]$sb.AppendLine($t) }
function Add-File([string]$rel) { Add-Text "# ===== $rel ====="; Add-Text (Get-Content (Join-Path $root $rel) -Raw -Encoding UTF8) }

Add-Text (Get-Content (Join-Path $root 'src\Header.ps1') -Raw -Encoding UTF8)
Add-Text "`$AstraVersion = '$version'"
Add-Text "`$AstraTweaksJson = @'"
Add-Text (Get-Content (Join-Path $root 'config\tweaks.json') -Raw -Encoding UTF8).TrimEnd()
Add-Text "'@"
Add-Text "`$AstraXaml = @'"
Add-Text (Get-Content (Join-Path $root 'src\ui\MainWindow.xaml') -Raw -Encoding UTF8).TrimEnd()
Add-Text "'@"
foreach ($f in 'src\core\Logging.ps1', 'src\core\Registry.ps1', 'src\core\System.ps1', 'src\core\Tweaks.ps1', 'src\core\Cleanup.ps1', 'src\core\Diagnostics.ps1', 'src\core\Startup.ps1', 'src\core\Tools.ps1', 'src\core\Events.ps1', 'src\core\Autoruns.ps1', 'src\core\Apps.ps1', 'src\core\Bench.ps1', 'src\core\Downloads.ps1', 'src\core\Maint.ps1', 'src\core\Extra.ps1', 'src\core\Game.ps1', 'src\core\Game2.ps1', 'src\core\Game3.ps1', 'src\core\Fixs.ps1', 'src\ui\Gui.ps1', 'src\ui\GuiV10.ps1', 'src\ui\GuiV11.ps1', 'src\ui\GuiV12.ps1', 'src\ui\GuiV15.ps1', 'src\ui\GuiV16.ps1', 'src\ui\GuiFixs.ps1', 'src\ui\GuiSearch.ps1', 'src\Main.ps1') { Add-File $f }

$out = Join-Path $root 'dist\AstraCleaner.ps1'
New-Item -ItemType Directory -Force -Path (Split-Path $out) | Out-Null
# UTF-8 COM BOM: sem ele o Windows PowerShell 5.1 lê acentos errado
[System.IO.File]::WriteAllText($out, $sb.ToString(), (New-Object System.Text.UTF8Encoding($true)))

$errors = $null
[void][System.Management.Automation.Language.Parser]::ParseFile($out, [ref]$null, [ref]$errors)
if ($errors.Count) { $errors | ForEach-Object { Write-Host "ERRO de sintaxe: $($_.Message) (linha $($_.Extent.StartLineNumber))" -ForegroundColor Red }; exit 1 }
Write-Host "OK: $out" -ForegroundColor Green
