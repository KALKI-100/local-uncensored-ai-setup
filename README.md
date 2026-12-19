# Local Uncensored AI Setup (LM Studio + OpenCode)

Scripts and notes for running a small, uncensored local model on a Windows PC with a 4 GB GPU and connecting it to the [OpenCode](https://opencode.ai) desktop app. Everything binds strictly to `127.0.0.1:1234`, so it stays off your local network.

Only use security-testing workflows against apps you own or have permission to test.

## My Setup

Tested on a laptop with:
- Windows 11 Home (26H2)
- AMD Ryzen 5 4600H
- NVIDIA GeForce GTX 1650 (4 GB VRAM)
- 8 GB RAM (~7.37 GB usable)
- ~60 GB free on `C:`

With a 4 GB card, the rule of thumb is to keep the model file under ~2 GB so you still have headroom for the context window and background apps.

## Model

- Repo: [`mradermacher/Huihui-Qwen3.5-2B-abliterated-GGUF`](https://huggingface.co/mradermacher/Huihui-Qwen3.5-2B-abliterated-GGUF)
- File: `Huihui-Qwen3.5-2B-abliterated.Q6_K.gguf` (1.45 GiB / 1.56 GB)

Qwen3.5 handles tool calling well for OpenCode, it's in plain GGUF format (no custom code needed), and the hybrid attention keeps 32k context inside 4 GB of VRAM. I skipped the `mmproj` vision files since OpenCode only needs text. Weights aren't included in this repo—the download script grabs them directly from Hugging Face.

## Files

- `download-model.ps1` – installs `hf` if you don't have it and downloads the single `Q6_K` file into LM Studio's models folder
- `start-local-model.ps1` – unloads anything running, loads the model at 32k context on the GPU, and starts the localhost-only server
- `test-local-model.ps1` – checks the API and runs a quick speed test

## Setup

### 1. Install LM Studio
```powershell
winget install ElementLabs.LMStudio --accept-package-agreements --accept-source-agreements
```
Open LM Studio once so it finishes setting up and installs the `lms` CLI at `%USERPROFILE%\.lmstudio\bin\lms.exe`, then verify:
```powershell
lms version
```

### 2. Download the model
```powershell
.\download-model.ps1
```

### 3. Load the model and start the server
```powershell
.\start-local-model.ps1
```
This basically runs:
```powershell
lms unload --all
lms load huihui-qwen3.5-2b-abliterated --context-length 32768 --gpu max --parallel 1 -y
lms server start --bind 127.0.0.1 --port 1234
```
If 32k context doesn't fit on your GPU, run it with `-ContextLength 16384` instead.

### 4. Test it
```powershell
.\test-local-model.ps1
```

## Connecting OpenCode

Point OpenCode at the local server:
- Base URL: `http://127.0.0.1:1234/v1`
- Model ID: `huihui-qwen3.5-2b-abliterated`
- API Key: any placeholder (like `lm-studio`) — nothing leaves your PC

## Numbers from my machine

- Load time: 6.21 s
- Context length: 32,768 tokens (100% GPU offload, `--parallel 1`)
- VRAM used: ~2,027 MiB / 4,096 MiB (~1,909 MiB free)
- Speed (thinking on): 256 tokens in 4.17 s (~61 tokens/sec)
- Short reply (thinking off): 0.61 s for 11 tokens

## Quick note on thinking loops

Since Qwen3.5 is a reasoning model, this smaller 2B abliterated build can sometimes get stuck looping in its hidden scratchpad and eat up the whole context before replying:
- In LM Studio's UI, turn the **Think** toggle off and start a fresh chat.
- Over the API, add `"reasoning_effort": "none"` to the request body (like `test-local-model.ps1` does).