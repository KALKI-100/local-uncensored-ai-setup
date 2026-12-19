<#
.SYNOPSIS
    Installs the Hugging Face CLI (if missing) and downloads only the Q6_K GGUF
    file for Huihui-Qwen3.5-2B-abliterated into LM Studio's local models folder.
#>
param(
    [string]$Repo = "mradermacher/Huihui-Qwen3.5-2B-abliterated-GGUF",
    [string]$FilePattern = "Huihui-Qwen3.5-2B-abliterated.Q6_K.gguf"
)

$ErrorActionPreference = "Stop"

# Find hf.exe on PATH or in the default Python user Scripts folder
$hfCmd = Get-Command hf -ErrorAction SilentlyContinue
if ($hfCmd) {
    $hfPath = $hfCmd.Source
} else {
    $userScripts = Get-ChildItem "$env:APPDATA\Python\Python*\Scripts\hf.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $userScripts) {
        Write-Host "Installing huggingface_hub CLI..."
        python -m pip install --user -U huggingface_hub
        $userScripts = Get-ChildItem "$env:APPDATA\Python\Python*\Scripts\hf.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    }
    if (-not $userScripts) {
        throw "Could not locate hf.exe after installing huggingface_hub."
    }
    $hfPath = $userScripts.FullName
}

$targetDir = Join-Path $env:USERPROFILE (".lmstudio\models\" + ($Repo -replace "/", "\"))
New-Item -ItemType Directory -Force -Path $targetDir | Out-Null

Write-Host "Downloading $FilePattern from $Repo"
Write-Host "Destination: $targetDir"
& $hfPath download $Repo --include $FilePattern --local-dir $targetDir
Write-Host "Done."
