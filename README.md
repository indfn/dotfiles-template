# dotfiles

A setup for Linux (Ubuntu/Kubuntu) and Windows 11 built around coding agents: Claude Code and opencode
with shared skills and a "verify before done" hook, plus bash/PowerShell, git, mise, starship, Neovim
and [Herdr](https://herdr.dev) for running agents in persistent terminals across machines.

Fork it, clone it to `~/dotfiles`, run one script, then make it yours.

## What's in it

| Folder | What it is | Ends up at |
| --- | --- | --- |
| `bash/` | `.bashrc`, `.profile`, `.bash_profile` | `~` |
| `powershell/` | PowerShell profile: starship, zoxide, eza, history suggestions | both PowerShell profile paths |
| `git/` | `.gitconfig` (gh as credential helper), global ignore | `~` |
| `mise/` | tool versions (node 24) | `~/.config/mise` |
| `starship/` | prompt | `~/.config/starship.toml` |
| `nvim/` | Neovim: fzf-lua, LSP, treesitter | `~/.config/nvim` |
| `claude/` | Claude Code: global `CLAUDE.md`, settings, two agents, status line | `~/.claude` |
| `opencode/` | opencode config and a plugin that runs the verify hook | `~/.config/opencode` |
| `agents/` | skills shared by Claude Code and opencode (pstack principles, `poteto-mode`, herdr, gcx, frontend design, …) | `~/.agents`, one link per skill in `~/.claude/skills` |
| `bin/` | `doctor` (health check), `up` (update everything), `agent-verify`, `gmail-mcp`, `gcx` (cloud VMs), `claude-ask` (question queue) | `~/.local/bin` |
| `gcp/` | `gcx` docs and the scripts that bake its VM images | – |
| `hosts/<name>/` | one folder per machine, made from `hosts/example` on first setup | `~/.config/host` |
| `scripts/` | Windows setup, skill linking, pstack sync, Herdr Glass / Konsole Glass install | – |

**Per machine.** `hosts/<name>` is named after the machine (`hostname` on Linux, `$env:COMPUTERNAME` on
Windows). The setup scripts copy `hosts/example` there the first time. In it:

- `claude.md`: what agents should know about this computer. The global `CLAUDE.md` pulls it in.
- `own`: files under `~` this machine keeps as its own copy instead of a link (`.claude/settings.json`,
  which plugins edit with local paths).
- `env`, `bashrc` (Linux): sourced for every shell / for interactive shells.

Commit your host folders to your fork, or keep them out of it if they describe more than you'd like public.

**The verify hook.** When an agent finishes with uncommitted changes, `agent-verify` runs the repo's own
check, an executable `.agents/verify` (say, typecheck + lint), and hands failures back to the agent.
Claude Code gets it as a Stop hook, opencode through `opencode/.../plugins/agent-verify.js`. Repos
without one are skipped.

**Secrets** never go in the repo: put them in `~/.secrets.env` (`chmod 600`, git-ignored), which
`.bashrc` loads. `doctor` checks the repo for anything key-shaped.

## Linux (Ubuntu / Kubuntu)

```sh
git clone https://github.com/<you>/dotfiles ~/dotfiles && cd ~/dotfiles
./bootstrap.sh
```

It installs the apt packages in `packages.txt` (asks for sudo), mise and its tools, the npm/uv/go tools,
the latest Neovim, the gcloud CLI and Herdr with the Konsole Glass layout, makes your host folder, stows
every package into `~`, and links the skills.
Then:

```sh
git config --file ~/.gitconfig.local user.name "Your Name"
git config --file ~/.gitconfig.local user.email "you@example.com"
touch ~/.secrets.env && chmod 600 ~/.secrets.env     # add keys as you need them (below)
gh auth login
$EDITOR hosts/$(hostname)/claude.md                  # describe the machine
doctor                                               # tools, links, secrets
```

Later, `up` pulls the dotfiles repo and re-stows it (changes from your other machines), updates apt, mise,
npm, uv, Claude Code, its plugins, opencode, Herdr, Konsole Glass and Neovim plugins, then runs `doctor`.

## Windows 11

In an **admin** PowerShell (file symlinks need it, or turn on Developer Mode):

```powershell
winget install --silent --accept-package-agreements --accept-source-agreements Git.Git GitHub.cli jdx.mise jqlang.jq Microsoft.PowerShell Starship.Starship eza-community.eza ajeetdsouza.zoxide junegunn.fzf sharkdp.bat sharkdp.fd BurntSushi.ripgrep.MSVC JesseDuffield.lazygit
# open a new admin PowerShell so the new tools are on PATH
git clone https://github.com/<you>/dotfiles $HOME\dotfiles; cd $HOME\dotfiles
mise use -g node@24
powershell -ExecutionPolicy Bypass -File scripts\windows-setup.ps1
```

Put `%LOCALAPPDATA%\mise\shims` first on your user PATH so node comes from mise.

`windows-setup.ps1` makes your host folder, links `CLAUDE.md`, the agents, skills, git, mise and starship
config and the PowerShell profile, sets your execution policy to RemoteSigned (so the profile can load),
writes `~\.claude\settings.json` with Windows paths the first time, and, if Herdr is installed, registers a
sign-in task that starts Herdr's core unelevated (see below). Then set your git name and email as on
Linux, `gh auth login`, and describe the machine in `hosts\<COMPUTERNAME>\claude.md`.

On Windows 11 IoT / LTSC (no Store), `winget` over SSH works only by its full path:
`C:\Program Files\WindowsApps\Microsoft.DesktopAppInstaller_*_x64__8wekyb3d8bbwe\winget.exe`.

## Claude Code

Install [Claude Code](https://docs.claude.com/en/docs/claude-code), then the plugins `settings.json`
enables:

```sh
claude plugin marketplace add mksglu/context-mode
claude plugin marketplace add guillaumemeyer/watermarks-remover
claude plugin install context-mode@context-mode
claude plugin install matematic-humanizer@anthropic-plugin-directory
claude plugin install watermarks-remover@watermarks-remover
```

`CLAUDE.md` sets the working style: engineering principles from Lauren Tan's
[pstack](https://github.com/cursor/plugins) skills (`/poteto-mode` turns on the full style), smallest change
that works, done means verified, ask before anything irreversible. Edit it to taste.

## opencode (optional)

The config uses the same skills and verify hook, plus these MCP servers. Each needs a key in
`~/.secrets.env`, or remove it from `opencode/.config/opencode/opencode.json`:

| Server | Key |
| --- | --- |
| context7 (library docs) | `CONTEXT7_API_KEY` |
| parallel-search (web search) | `PARALLEL_API_KEY` |
| 21st (UI components) | `TWENTYFIRST_API_KEY` |
| gmail (off by default) | `GOOGLE_OAUTH_CLIENT_ID`, `GOOGLE_OAUTH_CLIENT_SECRET`: a Desktop OAuth client with the Gmail, Drive, Docs and Sheets APIs on. Set `"enabled": true`; for Claude Code, `claude mcp add -s user gmail -- gmail-mcp`. |

## Herdr

`bootstrap.sh` installs Herdr on Linux; on Windows use the installer from [herdr.dev](https://herdr.dev).
On Linux it also sets up the Konsole Glass look (Konsole colours on glass panels, shader backgrounds,
Questions/PRs/Todo panels): `scripts/herdr-glass.sh` installs [Herdr Glass](https://github.com/noah4520/herdr-glass)
at a reviewed commit, then `scripts/konsole-glass.sh` clones
[herdr-konsole-glass](https://github.com/indfn/herdr-konsole-glass) and links its files into Herdr's config, so
`up` (a `git pull`) is the whole update. Restart Herdr to see it. On Windows, run that repo's
`scripts\install.ps1` after opening Herdr once. It expects
[FiraCode Nerd Font](https://github.com/ryanoasis/nerd-fonts/releases/latest) and
[Geist](https://github.com/vercel/geist-font/releases/latest).

**Questions from agents.** Every Claude Code session's AskUserQuestion goes to a queue on its machine
(`claude-ask`, a PreToolUse hook in `claude/.claude/settings.json`) instead of blocking in the session. Answer it
from Konsole Glass's Questions panel (it opens by itself, from any Herdr machine), from a terminal with
`claude-ask pick`, or hand it back to the session's own dialog. Unanswered after 15 minutes (or the question's own
`[wait 45m]`, up to 110), the session takes the option marked "(Recommended)" and says it was auto-picked, so no
session waits for hours. `CLAUDE_ASK=off` turns it off for a session; Linux and macOS only.

## Cloud machines (optional)

`gcx` runs a heavy job (a full test suite, a Windows build) on a short-lived Google Cloud VM: it creates the VM,
uploads your checkout, runs the command, fetches results and deletes the VM. Every VM has a TTL that Google
enforces, so nothing is left running.

```sh
gcloud auth login && gcloud config set project <your-project-id>
gcx run linux --src . --ttl 1h -- 'npm ci && npm test'
gcx run linux --src . --shards 8 -- 'npm ci && npx vitest run --shard=$((GCX_SHARD + 1))/$GCX_SHARDS'
```

Agents learn it from the `gcx` skill. Profiles, images, costs and rules: [`gcp/README.md`](gcp/README.md).

## Several machines

Herdr's `hc` runs and reads terminals on other machines over SSH: `hc machine add user@host --name host`
on each one, for each other one ([Tailscale](https://tailscale.com) makes them reachable). What I learnt
connecting Windows boxes:

- Make PowerShell the SSH login shell (cmd is the default), in an admin PowerShell:
  `New-ItemProperty HKLM:\SOFTWARE\OpenSSH -Name DefaultShell -Value C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -PropertyType String -Force`
- An admin account's authorized keys go in `C:\ProgramData\ssh\administrators_authorized_keys`, not
  `~\.ssh\authorized_keys`.
- An admin's SSH sessions are elevated. If another machine's `hc` reaches a Windows box before its Herdr
  core runs, it starts the core elevated, and the Herdr window is then denied its pipe ("access is
  denied"). The sign-in task from `windows-setup.ps1` starts the core first; if it happens anyway, end
  the `herdr-core` processes and reopen Herdr.
- An SSH session can't read the Windows Credential Manager, so gh and git there can't use your login. To
  run something in the desktop session, register a one-off scheduled task with
  `New-ScheduledTaskPrincipal -LogonType Interactive` and `New-ScheduledTaskSettingsSet
  -AllowStartIfOnBatteries` (without it, a laptop on battery never starts the task).
- `ssh` run inside an SSH session waits on stdin; give it `-n`.
- `gh auth setup-git` on Windows rewrites the credential helper in `.gitconfig` to gh's full path. The
  plain `!gh auth git-credential` here already works on Windows, so don't keep that change.

## Credits

The `principle-*`, `poteto-mode` and related skills are Lauren Tan's pstack (MIT,
`agents/.agents/skills/PSTACK-LICENSE`), vendored and adapted by `scripts/sync-pstack.sh`.

`design-taste-frontend`, `high-end-visual-design`, `minimalist-ui` and `redesign-existing-projects` come from
Leonxlnx's [taste-skill](https://github.com/Leonxlnx/taste-skill) and
[taste-skill-classics](https://github.com/Leonxlnx/taste-skill-classics) (MIT,
`agents/.agents/skills/TASTE-SKILL-LICENSE`).
