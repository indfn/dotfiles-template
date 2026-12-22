# gcx: short-lived Google Cloud machines for coding agents

`gcx` (in `bin/.local/bin`) lets agents run heavy jobs (builds, full test suites, Windows builds) on
VMs that live minutes to hours, in the project `gcloud config get project` names (or `GCX_PROJECT`).
VMs go to the first region in `GCX_REGIONS` (default: six Asian regions starting at `GCX_REGION`, `asia-southeast1`)
and machine family (N2D, then N2, then C2D) with quota free; quota is per region and family, so this multiplies
capacity. When every region is full, gcx waits up to `GCX_WAIT_MIN` (30) minutes for VMs to end. Agents learn it from the
`gcx` skill.

## Setup (once per machine)

`bootstrap.sh` installs the gcloud CLI under `~/.local/opt/google-cloud-sdk`. Then:

```sh
gcloud auth login --no-launch-browser
gcloud config set project <your-project-id>
gcloud services enable compute.googleapis.com
gcx image linux      # optional, ~15 min: a warm image with the toolchains below
gcx image windows    # optional, ~60 min
```

gcx makes its own ssh key (`~/.ssh/gcx_ed25519`) the first time.

## Profiles

| Profile | Machine | OS | Disk |
|---|---|---|---|
| small | n2d-standard-4 (4 vCPU, 16 GB) | Ubuntu 24.04 | 50 GB |
| linux | n2d-standard-16 (16 vCPU, 64 GB) | Ubuntu 24.04 | 100 GB |
| linux-32 | n2d-standard-32 (32 vCPU, 128 GB) | Ubuntu 24.04 | 150 GB |
| big-ram | n2d-highmem-16 (16 vCPU, 128 GB) | Ubuntu 24.04 | 100 GB |
| windows | n2d-standard-16 | Windows Server 2025 | 200 GB |
| windows-32 | n2d-standard-32 | Windows Server 2025 | 200 GB |
| windows-8g | n2d-highcpu-8 | Windows Server 2025 | 200 GB |

`gcx profiles` prints them with spot and standard prices (Singapore list prices, 2026-12, Windows licence
included; edit `price()` in `gcx` for another region). Spot is the default; `--std` buys a VM that is not
preempted. To change machines, edit `profile()` in `gcx`.

Warm images (`gcx image linux|windows`, families `gcx-linux` / `gcx-windows`, the two newest kept):
- linux (`gcp/image-linux.sh`): build-essential, clang, cmake, ninja, GTK dev, Node 24/22/20 via mise, Flutter
  (version in `FLUTTER=`, precached).
- windows (`gcp/image-windows.ps1`): VS 2026 Build Tools with the C++ workload, CMake, Ninja, Node 24, Git, gh;
  Defender off, long paths on.

Edit the scripts for your toolchains and rebake when a pin changes. Without an image, gcx uses the plain OS
image and says so.

## Running a job

```bash
gcx run linux --src . --ttl 1h -- 'npm ci && npm test'
gcx run linux --src . --ttl 1h --get dist -- 'npm ci && npm run build'     # dist lands in ~/.cache/gcx/out/<vm>/
gcx run linux --src . --shards 8 -- 'npm ci && npx vitest run --shard=$((GCX_SHARD + 1))/$GCX_SHARDS'
gcx up windows --ttl 4h --job build        # -> gcx-build-1a2b3c
gcx push gcx-build-1a2b3c .; gcx sh gcx-build-1a2b3c 'npm ci; npm run build'; gcx get gcx-build-1a2b3c out; gcx rm gcx-build-1a2b3c
gcx run windows --put big.zip --src . -- '...'   # big.zip goes to C:\Users\gcx\ first
gcx ssh NAME 'dir'; gcx reboot NAME          # plain ssh (cmd.exe on Windows); restart and wait
```

On Windows, commands run in PowerShell in `C:\src` (or `GCX_WIN_SRC`); on Linux, in bash in `~/src`. Each Windows VM
signs in a local admin `gcxrun` at boot, with a random password only that VM holds (`gcp/windows-specialize.ps1`),
and jobs run on that desktop as a scheduled task with their output streamed back (`gcp/windows-launch.ps1`), the
session a CI runner has: sandboxed (AppContainer) processes and windows fail without one. `GCX_NO_DESKTOP=1`
runs over plain ssh. The desktop has a virtual display (resizable, e.g. 1920x1080), and nothing opens over it at
sign-in (no Server Manager, no network-discovery sidebar), so apps that check their window is visible work.
`GCX_EXACT=1` keeps every VM on one machine family: when its quota is full gcx tries another region or waits.

`--shards N` starts N VMs at once, runs the same command on each with `GCX_SHARD` (0..N-1) and `GCX_SHARDS` set,
and prints a pass/fail line per shard (logs in `~/.cache/gcx/out/shards-<time>/`). A suite that takes 15 min on one
big VM often takes 4 min as 8 shards, boot included. A warm `linux` VM answers ssh in ~75 s, a `windows` one in ~2 min.

`--env K=V` sets a variable for the job. `--env-cmd K=CMD` runs CMD on your machine just before the job and passes
its output: use it for short-lived signed download URLs, never for tokens.

The job is sent as a script file that deletes itself when it starts. ssh goes straight to the VM's ephemeral IP as
user `gcx`, with gcx's own key, set only in each VM's metadata (project-wide ssh keys are blocked on gcx VMs).
Upload is a gzip'd tar of the checkout's git files.

## Cleanup

- Each VM is created with `--max-run-duration=<ttl> --instance-termination-action=DELETE`: Google deletes
  it (disk included) at the TTL even if your machine is off. The default TTL is 2h and the maximum is 12h.
- `gcx run` deletes its VM when the command ends, unless you pass `--keep`.
- `gcx ls` lists gcx VMs (labels `owner=<your hostname>,gcx=1`). `gcx rm NAME` or `gcx rm --all` deletes them.
  gcx never touches VMs without those labels, so it is safe in a shared project.
- No cap by default; set `GCX_MAX_VMS` / `GCX_MAX_CPUS` to add one. Your region's vCPU quota is the real limit:
  when N2D quota is full, gcx falls back to C2D.

## Cost

`gcx cost` shows the hourly burn of running VMs and an estimate for the last 24h and 30 days, from a ledger
in `~/.cache/gcx`. It uses list prices with the TTL as the upper bound. The real bill is in the Cloud
console (Billing).

## Rules for agents

1. Always pass a `--ttl` that fits the job. Delete with `gcx rm` when you used `gcx up`.
2. No secrets on VMs: no tokens, `.env`, keys, service-account JSON, cloud credentials. VMs run with no
   Google service account.
3. No production data or user data on VMs. Repo code is fine.
4. Ask the user before anything that needs a GitHub token on a VM.
