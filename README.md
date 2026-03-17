# NemoClaw on WSL2

This repository distributes the PDF guide [Getting Started with NemoClaw on Windows (WSL2)](./nemoclaw.pdf) and a plain-text summary of the setup flow it documents.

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

## Recommended WSL2 Setup

Use the manual CPU-only path described in the PDF instead of `nemoclaw onboard`.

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

This creates a CPU-only sandbox, which the guide reports works reliably on WSL2.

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

## Repository Contents

- [nemoclaw.pdf](./nemoclaw.pdf): the full guide
- [README.md](./README.md): a quick summary of the setup and workaround

## Source

This README is based on the contents of `nemoclaw.pdf` included in this repository.
