# Runs on GitHub's Windows machine: installs the game with the launcher, starts it, and checks that it stays open.
param([string]$tag)
$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force shots, www/latest/download | Out-Null
Copy-Item "www/download/$tag/manifest.json" www/latest/download/
$server = Start-Process python -ArgumentList "-m", "http.server", "8123", "--bind", "127.0.0.1", "--directory", "www" -PassThru -WindowStyle Hidden
$up = $false
for ($n = 0; $n -lt 60 -and -not $up; $n++) {
  try { Invoke-WebRequest "http://127.0.0.1:8123/latest/download/manifest.json" -UseBasicParsing -TimeoutSec 2 | Out-Null; $up = $true } catch { Start-Sleep -Milliseconds 500 }
}
if (-not $up) { throw "The pretend download page did not start." }
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
function Shot($name) {
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $i = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
  $i.Save((Join-Path (Resolve-Path shots) "$name.png"))
}
$dir = Join-Path $env:LOCALAPPDATA "ThunderR"
Start-Process ./trial/trial.exe
$game = $null
for ($n = 0; $n -lt 120 -and -not $game; $n++) {
  if ($n -in 1, 2, 4, 8) { Shot "launcher$n" }
  Start-Sleep -Milliseconds 500
  $game = Get-Process ThunderR -ErrorAction SilentlyContinue
}
if (-not $game) { Shot "stuck"; Get-Content (Join-Path $dir "launcher.log") -ErrorAction SilentlyContinue; Get-ChildItem $dir -ErrorAction SilentlyContinue; throw "The game never started." }
Start-Sleep 25
Shot "game"
if ($game.HasExited) { throw "The game closed by itself: $($game.ExitCode)" }
$want = (Get-Content www/latest/download/manifest.json | ConvertFrom-Json)
foreach ($f in $want.files) { if ((Get-FileHash (Join-Path $dir $f.name)).Hash -ne $f.sha256) { throw "$($f.name) is not the right file" } }
if ((Get-FileHash ./trial/trial.exe).Hash -ne $want.launcher.sha256) { throw "The launcher did not update itself" }
if (Get-Process trial -ErrorAction SilentlyContinue) { throw "The launcher stayed open" }
Get-Content "$env:APPDATA/Godot/app_userdata/Thunder R/logs/godot.log" -ErrorAction SilentlyContinue | Select-Object -First 30
Stop-Process $game; Stop-Process $server
Write-Host "Installed and running."
