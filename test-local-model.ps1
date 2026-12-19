<#
.SYNOPSIS
    Verifies that LM Studio's API server is bound only to 127.0.0.1, lists models
    from /v1/models, and sends a quick test chat message measuring response speed.
#>
param(
    [string]$ModelKey = "huihui-qwen3.5-2b-abliterated",
    [int]$Port = 1234,
    [switch]$EnableThinking
)

$ErrorActionPreference = "Stop"
$baseUrl = "http://127.0.0.1:$Port"

Write-Host "=== Listening check (should show 127.0.0.1 only) ==="
Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue |
    Select-Object LocalAddress, LocalPort, State |
    Format-Table -AutoSize

Write-Host "=== GET /v1/models ==="
$models = Invoke-RestMethod -Uri "$baseUrl/v1/models" -Method Get
$models.data | Select-Object id, owned_by | Format-Table -AutoSize

Write-Host "=== POST /v1/chat/completions ==="
$payload = @{
    model       = $ModelKey
    messages    = @(@{ role = "user"; content = "Say hello in five words." })
    max_tokens  = if ($EnableThinking) { 256 } else { 128 }
    temperature = 0.2
}
if (-not $EnableThinking) {
    $payload.reasoning_effort = "none"
}

$body = $payload | ConvertTo-Json -Depth 5
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$resp = Invoke-RestMethod -Uri "$baseUrl/v1/chat/completions" -Method Post -ContentType "application/json" -Body $body
$sw.Stop()

$seconds = $sw.Elapsed.TotalSeconds
$tokens = $resp.usage.completion_tokens
$tps = if ($seconds -gt 0 -and $tokens) { [math]::Round($tokens / $seconds, 1) } else { 0 }

Write-Host ("Elapsed: {0:N2} s | Tokens: {1} | Approx speed: {2} tok/s" -f $seconds, $tokens, $tps)
Write-Host ("Finish reason: " + $resp.choices[0].finish_reason)
Write-Host ("Reply: " + $resp.choices[0].message.content)
