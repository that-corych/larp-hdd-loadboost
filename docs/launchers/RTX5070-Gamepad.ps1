param(
    [string]$Package = $PSScriptRoot,
    [string]$BinaryRoot = $Package,
    [string]$CacheRoot = (Join-Path $Package 'cache'),
    [string]$StreamCacheRoot,
    [switch]$Check
)
$ErrorActionPreference = 'Stop'
$packageBin = Join-Path $Package 'bin'
$forkBin = Join-Path $BinaryRoot 'bin'
$engine = Join-Path $forkBin 'larp.exe'
$gameDir = (Get-Content -LiteralPath (Join-Path $Package 'game-dir.txt') -Encoding UTF8 -TotalCount 1).Trim().Trim('"')
if (-not [IO.Path]::IsPathRooted($gameDir)) { $gameDir = Join-Path $Package $gameDir }
$title = Join-Path $gameDir 'game_scarlett_master.exe'
foreach ($file in @($engine, $title)) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing file: $file" }
}

$env:LARP_GAME_DIR = $gameDir
$env:LARP_CACHE_DIR = $CacheRoot
$env:LARP_DATA_DIR = Join-Path $Package 'data'
$env:LARP_SHADER_REPLACE = Join-Path $forkBin 'shader-replace'
$env:LARP_DLSS_PATH = Join-Path $packageBin 'dlss'
$env:LARP_FSR_PATH = Join-Path $packageBin 'fsr'
if (Test-Path -LiteralPath (Join-Path $packageBin 'SDL3.dll')) { $env:LARP_SDL_PATH = $packageBin }
$env:LARP_CONTROLS = 'pad'
$env:LARP_PROMPTS = 'auto'
$env:LARP_RESOLUTION = '1920x1080'
$env:LARP_FRAME_RATE = '60'
$env:LARP_FRAME_GENERATION = 'off'
$env:LARP_REFLEX = 'on'
$env:LARP_REFLEX_SLEEP = '1'
$env:LARP_UPSCALER = 'dlss'
$env:LARP_UPSCALER_SCALE = 'balanced'
Remove-Item Env:LARP_INPUT_SCRIPT -ErrorAction SilentlyContinue

$launchArgs = @('run', $title, '--console', 'series-s', '--execute')
$options = Join-Path $Package 'options.ini'
if (Test-Path -LiteralPath $options) {
    foreach ($line in Get-Content -LiteralPath $options) {
        if (($line -replace '[;#].*$', '') -match '^\s*stream_budget\s*=\s*(.*?)\s*$') {
            $budget = $Matches[1]
        }
    }
    if ($budget -match '^[1-9][0-9]{0,6}$') { $launchArgs += @('--stream-budget', $budget) }
}
if ($StreamCacheRoot) {
    $env:LARP_DSTORAGE_CACHE_GB = '4'
    $launchArgs += @('--stream-cache-root', $StreamCacheRoot)
}
$launchArgs += @('--', '-skipToIIS')
if ($Check) {
    Write-Output "Executable: $engine"
    Write-Output "Title: $title"
    Write-Output "Input: $env:LARP_CONTROLS / 1080p / DLSS $env:LARP_UPSCALER_SCALE / Reflex $env:LARP_REFLEX / FG $env:LARP_FRAME_GENERATION"
    Write-Output "Cache: $CacheRoot"
    if ($StreamCacheRoot) { Write-Output "Decoded streaming cache: $StreamCacheRoot\dstorage (4 GiB)" }
    return
}
Push-Location -LiteralPath $Package
try {
    & $engine @launchArgs
    $result = $LASTEXITCODE
} finally {
    Pop-Location
}
exit $result
