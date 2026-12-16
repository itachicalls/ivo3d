# From the project root: .\tools\package.ps1 [-Godot 'C:\path\to\godot_console.exe']
# Requires the standard Godot 4.7 stable editor and matching Windows templates.
[CmdletBinding()]
param([string]$Godot = $env:GODOT)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root 'game'
$build = Join-Path $root 'build'
$licenses = Join-Path $root 'licenses'

if (-not $Godot) {
    $Godot = 'Godot_v4.7-stable_win64_console.exe'
    if (-not (Get-Command $Godot -CommandType Application -ErrorAction SilentlyContinue)) {
        $Godot = 'godot.exe'
    }
}
$editor = (Get-Command $Godot -CommandType Application).Source
$version = & $editor --version
if ($LASTEXITCODE -ne 0 -or "$version" -notmatch '^4\.7\.stable(\.|$)') {
    throw "Expected Godot 4.7 stable. Pass -Godot with the console executable path. Got: $version"
}

$credits = Join-Path $game 'assets\audio\credits.json'
$audio = Get-Content -LiteralPath $credits -Raw -Encoding UTF8 | ConvertFrom-Json
$notices = Get-Content -LiteralPath (Join-Path $licenses 'CREDITS.txt') -Raw -Encoding UTF8
foreach ($credit in $audio.music_attribution) {
    if (-not $notices.Contains($credit)) { throw "Missing music attribution: $credit" }
}
foreach ($recording in $audio.recordings) {
    if (-not $notices.Contains($recording.page)) { throw "Missing audio source: $($recording.page)" }
}

$dest = Join-Path $build 'licenses'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
foreach ($notice in 'CREDITS.txt', 'Cormorant-OFL.txt', 'Godot-MIT.txt') {
    Copy-Item -LiteralPath (Join-Path $licenses $notice) -Destination $dest -Force
}
Copy-Item -LiteralPath $credits -Destination $dest -Force

# Only refresh these two generated files; never mistake a previous export for a new one.
$outputs = 'IVO.exe', 'IVO.pck' | ForEach-Object { Join-Path $build $_ }
foreach ($file in $outputs) {
    if (Test-Path -LiteralPath $file -PathType Leaf) { Remove-Item -LiteralPath $file }
}
& $editor --headless --path $game --export-release 'Windows Desktop' '../build/IVO.exe' | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Windows export failed (exit $LASTEXITCODE)." }
foreach ($file in $outputs) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf) -or (Get-Item -LiteralPath $file).Length -eq 0) {
        throw "Missing or empty export: $file"
    }
}
Write-Host "Windows x64 release: $build. Keep the EXE, PCK, runtime DLLs and licenses together."
