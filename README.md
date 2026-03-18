# NemoClaw on WSL2

This repository distributes the PDF guide [Getting Started with NemoClaw on Windows (WSL2)](./nemoclaw.pdf), a plain-text summary of the setup flow it documents, and helper scripts that make the workaround reproducible.

The guide explains how to run NVIDIA NemoClaw on Windows with WSL2, why the default onboarding flow currently fails on WSL2 systems with NVIDIA GPUs, and how to work around that limitation with a manual OpenShell and OpenClaw setup.

## What NemoClaw Is

NemoClaw is NVIDIA's sandboxing layer for OpenClaw. It combines:

- Nemotron models for coding and reasoning
- OpenShell for sandbox lifecycle and policy enforcement
- Declarative YAML security policies

The goal is to let an AI coding agent read files, run commands, and make approved network requests without giving it unrestricted access to your machine.

## Why This Guide Exists

On WSL2 with an NVIDIA GPU, the standard:

```bash
nemoclaw onboard
```

flow is currently unreliable. According to the guide, the onboarding script detects the GPU, adds `--gpu` to the OpenShell gateway and sandbox configuration, and then fails because that GPU passthrough setup does not work correctly inside Docker Desktop's internal `k3s` environment on WSL2.

The result is a sandbox that never becomes ready.

## Quickstart Scripts

If the guide felt too manual, use the scripts in [`scripts/`](./scripts):

### 1. Install OpenShell inside WSL

```bash
bash scripts/install-openshell-wsl.sh
```

This uses NVIDIA's current recommended OpenShell installer.

### 2. Check whether WSL2 + Docker GPU passthrough is healthy

```bash
bash scripts/check-wsl2-gpu.sh
```

Optional Docker smoke test:

```bash
bash scripts/check-wsl2-gpu.sh --docker-smoke-test
```

This checks general WSL2/Docker GPU support only. It does not mean NemoClaw's current WSL2 onboarding path is safe to run with `--gpu`.

### 3. Set up the current WSL2-safe NemoClaw path

Export your NVIDIA API key first:

```bash
export NVIDIA_API_KEY=nvapi-YOUR_KEY_HERE
```

Then run:

```bash
bash scripts/setup-nemoclaw-wsl.sh --cleanup-stale-state
```

That script:

- starts the OpenShell gateway without `--gpu`
- creates the NVIDIA provider
- sets the default inference model
- creates the OpenClaw sandbox
- prints the remaining `openclaw onboard` steps for inside the sandbox

## Recommended WSL2 Setup

Use the manual CPU-safe path described in the PDF instead of `nemoclaw onboard`.

### 1. Start the OpenShell gateway without GPU support

```bash
openshell gateway start --name nemoclaw
```

The gateway does not need GPU access. Leaving out `--gpu` avoids the WSL2 passthrough issue.

### 2. Register an inference provider

The guide uses NVIDIA NIM:

```bash
openshell provider create \
  --name nvidia-nim \
  --type nvidia \
  --credential NVIDIA_API_KEY=nvapi-YOUR_KEY_HERE
```

Replace `nvapi-YOUR_KEY_HERE` with your NVIDIA API key.

### 3. Set the default model

```bash
openshell inference set \
  --provider nvidia-nim \
  --model nvidia/nemotron-3-super-120b-a12b
```

### 4. Create the sandbox from the OpenClaw template

```bash
openshell sandbox create \
  --name my-sandbox \
  --from openclaw
```

This creates a sandbox without `--gpu`, which the guide reports works reliably on WSL2.

### 5. Finish onboarding inside the sandbox

Run:

```bash
openclaw onboard
```

When prompted for the model provider, choose `Custom Provider` and use:

```text
https://inference.local/v1
```

That endpoint is OpenAI-compatible and is exposed internally by OpenShell, which keeps all inference traffic behind the sandbox and policy layer.

## Common Pitfalls

### `ANTHROPIC_API_KEY` overrides your intended provider

If `ANTHROPIC_API_KEY` is set in your shell, the guide warns that OpenClaw may silently route inference to Anthropic instead of your configured NVIDIA provider.

Check:

```bash
echo $ANTHROPIC_API_KEY
```

Unset it if needed:

```bash
unset ANTHROPIC_API_KEY
```

### OpenShell gateway vs. OpenClaw gateway

The guide distinguishes two separate components:

- The OpenShell gateway runs on the host and manages sandboxes and network policy.
- The OpenClaw gateway runs inside the sandbox and performs agent actions.

If troubleshooting, make sure you are checking the correct gateway.

## Security Model Highlighted in the Guide

The PDF describes NemoClaw's sandboxing model as a combination of:

- Landlock for filesystem isolation
- Seccomp for syscall filtering
- Network namespaces for controlled outbound access

Even with the manual WSL2 setup above, the guide says those isolation guarantees still apply.

## What "CPU-Safe" Means Here

WSL2 itself is not CPU-only. NVIDIA GPU support in WSL2 and Docker Desktop GPU passthrough both exist.

The limitation is narrower: the current NemoClaw onboarding path on WSL2 forces `--gpu` in a way that can create a dead sandbox. Until that is fixed upstream, this repository recommends the CPU-safe OpenShell path for NemoClaw on WSL2 even if your machine's GPU works fine in WSL2 and Docker generally.

## Repository Contents

- [nemoclaw.pdf](./nemoclaw.pdf): the full guide
- [README.md](./README.md): a quick summary of the setup and workaround
- [scripts/install-openshell-wsl.sh](./scripts/install-openshell-wsl.sh): installs OpenShell in WSL
- [scripts/check-wsl2-gpu.sh](./scripts/check-wsl2-gpu.sh): checks general WSL2 and Docker GPU readiness
- [scripts/setup-nemoclaw-wsl.sh](./scripts/setup-nemoclaw-wsl.sh): sets up the current WSL2-safe NemoClaw flow
- [tests/test_scripts.sh](./tests/test_scripts.sh): smoke tests for the helper scripts

## Source

This README is based on the contents of `nemoclaw.pdf` included in this repository.
