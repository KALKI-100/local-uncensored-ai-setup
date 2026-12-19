<#
.SYNOPSIS
    Unloads any currently loaded LM Studio model, loads the chosen model onto the
    GPU with a 32k context window, and starts the server bound strictly to localhost.
#>
param(
    [string]$ModelKey = "huihui-qwen3.5-2b-abliterated",
    [int]$ContextLength = 32768,
    [int]$Port = 1234
)

$ErrorActionPreference = "Stop"

$lmsCmd = Get-Command lms -ErrorAction SilentlyContinue
if ($lmsCmd) {
    $lms = $lmsCmd.Source
} else {
    $lms = Join-Path $env:USERPROFILE ".lmstudio\bin\lms.exe"
}

if (-not (Test-Path $lms)) {
    throw "LM Studio CLI (lms) not found. Install LM Studio and open it once first."
}

Write-Host "Unloading any previously loaded models..."
& $lms unload --all

Write-Host "Loading $ModelKey with context length $ContextLength and full GPU offload..."
& $lms load $ModelKey --context-length $ContextLength --gpu max --parallel 1 -y
if ($LASTEXITCODE -ne 0 -and $ContextLength -gt 16384) {
    Write-Warning "Failed at context $ContextLength; retrying with 16384..."
    & $lms load $ModelKey --context-length 16384 --gpu max --parallel 1 -y
}

Write-Host "Starting server strictly on 127.0.0.1:$Port (localhost only)..."
& $lms server start --bind 127.0.0.1 --port $Port
& $lms ps
& $lms server status
