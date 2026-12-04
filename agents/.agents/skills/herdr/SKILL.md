---
name: herdr
description: Start, watch and steer other coding agents and long-running programs in persistent herdr-core terminals with `hc` (e.g. launch a Codex/opencode reviewer, run tests in the background, read another agent's screen, run on another machine). Use when asked to spawn, delegate to, or check on agents or terminals outside this session, or to change the Herdr app.
---

`hc` (herdr-core) is installed. Its manual changes with each release, so load the current one before acting:

- `hc --skill` for terminals and agents (`hc run`, `hc ls`, `hc read`, `hc send`, `hc wait`, machines over ssh).
- `herdr-app --skill` for the Herdr app itself (layouts, keys, themes, mods in `~/.config/herdr-app`).

Use `hc wait` instead of sleep. Terminals you start end with you unless you pass `--outlive-parent`.
