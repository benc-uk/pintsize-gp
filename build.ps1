param(
    [string] $Godot,
    [switch] $WebOnly
)

$ErrorActionPreference = 'Stop'
if (-not $Godot) {
    $Godot = (Get-Command godot -ErrorAction SilentlyContinue).Source
}
if (-not $Godot) {
    $Godot = (Get-ChildItem 'C:\Apps\godot' -Filter 'Godot_v4*console.exe' |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
}
if (-not $Godot) { throw 'Pass -Godot with the path to your Godot 4 console executable.' }

function Invoke-Godot {
    $log = & $Godot --headless --path . --quiet @args 2>&1
    $code = $LASTEXITCODE
    $log | Out-Host
    if ($code -or $log -match '^(SCRIPT )?ERROR:') {
        throw "Godot failed: $args"
    }
}

Push-Location "$PSScriptRoot\game"
try {
    New-Item -ItemType Directory -Force -Path '..\build\web' | Out-Null
    Invoke-Godot --import
    Invoke-Godot --script res://tests/race_test.gd
    Invoke-Godot --script res://tests/time_trial_test.gd
    Invoke-Godot --script res://tests/controls_test.gd
    if (-not $WebOnly) {
        Invoke-Godot --export-release Windows
        Compress-Archive -LiteralPath '..\build\Pintsize GP.exe' -DestinationPath '..\build\Pintsize-GP-Windows-x64.zip' -Force
    }
    Invoke-Godot --export-release Web
    Compress-Archive -Path '..\build\web\*' -DestinationPath '..\build\Pintsize-GP-Web.zip' -Force
} finally {
    Pop-Location
}
