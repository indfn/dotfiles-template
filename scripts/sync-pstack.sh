#!/usr/bin/env bash
# Vendor Lauren Tan's pstack (cursor/plugins) into the shared skills dir, adapted for Claude Code + opencode.
# Re-run to pick up upstream changes; the shared skills dir is the only place it writes skills.
set -euo pipefail
D=$(cd "$(dirname "$0")/.." && pwd)
SK=$D/agents/.agents/skills
AG=$D/claude/.claude/agents
DROP="setup-pstack recall reflect automate-me make-bot-ui poteto-help" # Cursor-only: model rules file, Cursor transcripts, Cursor automations
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

git clone -q --depth 1 --filter=blob:none --sparse https://github.com/cursor/plugins "$TMP/p"
git -C "$TMP/p" sparse-checkout set --no-cone /pstack/
P=$TMP/p/pstack
echo "pstack $(sed -n 's/.*"version": "\(.*\)".*/\1/p' "$P/plugin.json") @ $(git -C "$TMP/p" rev-parse --short HEAD)"

for d in $DROP; do rm -rf "$P/skills/$d"; done
rm -rf "$P/skills"/*/scripts/node_modules

# Path and vocabulary swaps that hold for every file.
grep -rlE '\.cursor/|generalPurpose' "$P/skills" "$P/agents" | xargs -r sed -i \
  -e 's#~/\.cursor/projects/#~/.claude/projects/#g' \
  -e 's#\.cursor/skills/#.claude/skills/#g' \
  -e 's#generalPurpose#general-purpose#g'

NOTE='> **Claude Code / opencode adaptation (vendored by ~/dotfiles/scripts/sync-pstack.sh).** This skill was written for Cursor. Read it with these swaps: `Task` call = the Agent tool. Model slugs map to aliases: `claude-opus-*` = `opus`, `claude-fable-*` = `fable`, `claude-sonnet-*` = `sonnet`; drop the effort suffix. Gemini/GPT seats are not available in Claude Code: run that seat through `opencode run -m <model>` or leave it out and say so. `~/.cursor/rules/pstack-models.mdc` and `/setup-pstack` do not exist: use the defaults. `environment: "cloud"` = omit it (local), or `isolation: "worktree"` when workers write. `/deslop` from `cursor-team-kit` = the **unslop** and **no-comments** skills. `control-ui` / `control-cli` = the **browser-harness** skill or driving the CLI directly. Cursor `/loop` = Claude Code `/loop`. Transcripts live in `~/.claude/projects/<slug>/*.jsonl`. **recall**, **reflect** and **setup-pstack** are not installed.'
for s in poteto-mode swarm arena; do
  f=$P/skills/$s/SKILL.md
  awk -v note="$NOTE" 'BEGIN{n=0} {print} /^---$/ && ++n==2 {print ""; print note}' "$f" > "$f.new" && mv "$f.new" "$f"
done

# Subagents: Claude Code frontmatter takes a model alias and has no is_background.
sed -i -e 's/^model: claude-opus-.*/model: opus/' -e '/^is_background:/d' \
  -e 's#search `~/\.cursor/plugins/` for a file whose path ends in `skills/poteto-mode/SKILL.md`.*If no such file exists#read `~/.agents/skills/poteto-mode/SKILL.md`. If it does not exist#' "$P/agents/"*.md

mkdir -p "$SK" "$AG"
for s in "$P/skills"/*/; do n=$(basename "$s"); rm -rf "${SK:?}/$n"; cp -r "$s" "$SK/$n"; done
cp "$P/agents/"*.md "$AG/"
cp "$P/LICENSE" "$SK/PSTACK-LICENSE"
echo "installed $(ls -d "$P/skills"/*/ | wc -l) skills, $(ls "$P/agents" | wc -l) agents"
grep -rlE 'cursor-team-kit|\.cursor/' "$SK" --include=*.md | sed "s#$SK/##" | sed 's/^/  still mentions Cursor (covered by the note or harmless): /' || true
