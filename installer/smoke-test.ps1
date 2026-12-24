# Starts the Debug build of ScreenDeck normally (real monitors and windows), waits, captures its window and
# fails if it exited or wrote a crash log. Used by CI; run make-screenshots.ps1 first (it builds Debug).
param([string]$OutDir = "$PSScriptRoot\..\screenshots", [int]$Seconds = 10)
$ErrorActionPreference = 'Stop'
$root = Resolve-Path "$PSScriptRoot\.."
$exe = "$root\src\ScreenDeck\bin\Debug\net9.0-windows\ScreenDeck.exe"
$log = Join-Path $env:APPDATA 'ScreenDeck\crash.log'
New-Item -ItemType Directory -Force $OutDir | Out-Null
if (Test-Path $log) { Remove-Item $log }

# Something to list and move: a Notepad window.
$np = Start-Process notepad -PassThru
Start-Sleep -Seconds 2

$p = Start-Process $exe -PassThru
Start-Sleep -Seconds $Seconds
$alive = -not $p.HasExited

Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
$b = [System.Windows.Forms.SystemInformation]::VirtualScreen
$bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.X, $b.Y, 0, 0, $bmp.Size)
$bmp.Save((Join-Path $OutDir '10-smoke-desktop.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()

if ($alive) { Stop-Process -Id $p.Id }
Stop-Process -Id $np.Id -ErrorAction SilentlyContinue

if (Test-Path $log) {
    Copy-Item $log (Join-Path $OutDir 'crash.log')
    Get-Content $log | Write-Host
    throw "ScreenDeck wrote a crash log"
}
if (-not $alive) { throw "ScreenDeck exited during the smoke test (exit code $($p.ExitCode))" }
"ScreenDeck ran $Seconds s without errors"
