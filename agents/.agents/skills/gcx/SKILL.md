---
name: gcx
description: Run heavy work (builds, full test suites, typechecks, big npm/git jobs, Windows/MSVC builds) on a short-lived Google Cloud VM with `gcx` instead of queueing on this machine or on CI. Use when a command would take more than a few minutes, needs lots of CPU/RAM, needs Windows, or would make this machine swap.
---

`gcx` creates a VM from a profile, uploads your checkout, runs a command, fetches results and deletes the VM, all in one call:

```bash
gcx run linux --src . --ttl 1h -- 'npm ci && npm test'
# fetch build output back (paths relative to the checkout)
gcx run linux --src . --ttl 1h --get dist -- 'npm ci && npm run build'
# split a suite over N VMs at once: each gets GCX_SHARD (0..N-1) and GCX_SHARDS
gcx run linux --src . --shards 8 -- 'npm ci && npx vitest run --shard=$((GCX_SHARD + 1))/$GCX_SHARDS'
# Windows: the command runs in PowerShell
gcx run windows --src . --ttl 2h -- 'npm ci; if ($LASTEXITCODE) { exit 1 }; npm test'
```

- The exit code is the command's. Output streams to you and is saved in `~/.cache/gcx/out/<vm>/log`; `--get PATH` (relative to the checkout) lands next to it.
- Profiles (`gcx profiles` prints live prices): `small` 4 vCPU, `linux` 16 vCPU/64 GB, `linux-32`, `big-ram` 16 vCPU/128 GB, `windows` 16 vCPU, `windows-32`, `windows-8g` 8 vCPU/8 GB (a small laptop). Linux has Node 24 (`mise exec node@20 -- …` for 20/22), Flutter, build-essential, clang, cmake. Windows has VS 2022 Build Tools (C++), CMake, Ninja, Node 24, Git.
- `--src DIR` sends git-tracked and untracked (not ignored) files only: no `node_modules`, no `.git` history (a one-commit snapshot repo is made on Linux).
- Long multi-step work: `gcx up PROFILE --ttl 3h --job NAME` prints a VM name, then `gcx push NAME DIR`, `gcx sh NAME 'cmd'` (repeatable), `gcx get NAME PATH`, and always `gcx rm NAME` at the end.
- `--put FILE` uploads a big extra to the VM's home dir first. `gcx ssh NAME [CMD]` is plain ssh (Windows: cmd.exe, not the desktop session); `gcx reboot NAME` restarts a VM and waits for it. `GCX_EXACT=1` keeps one machine family (another region or a wait, never N2/C2D) for tests calibrated on one shape.
- Spot VMs can be preempted (ssh drops, exit 255): rerun, or add `--std` (about 4x the price) for a job that must not be interrupted.

Rules:
- Always set `--ttl` to a little more than the job needs (max 12h). Google deletes the VM at the TTL whatever happens. After `gcx up`, run `gcx rm` yourself.
- Never put secrets, tokens, `.env` files, service-account keys, cloud credentials or user data on a VM. VMs have no Google service account and no GitHub access. For private downloads, pass short-lived signed URLs with `--env-cmd`, never a token; anything else, ask the user first.
- `gcx ls` lists only this machine's gcx VMs. Don't touch other VMs in the project.
- Prefer `--shards N` (or several background `gcx run` calls) over one bigger VM: a test suite rarely scales past 16 cores on one machine, but splits well across VMs. Run long jobs in the background.

Docs, costs and cleanup: `~/dotfiles/gcp/README.md`.
