# Global instructions (Claude Code + opencode)

opencode reads this file too (it falls back to ~/.claude/CLAUDE.md when there is no global AGENTS.md). Keep it short: a rule that a hook, lint, type or test can enforce belongs there, not here.

## Working style
- Engineering principles come from pstack (`~/.agents/skills/principle-*`). When a principle shapes a decision, read its leaf skill first. `/poteto-mode` switches on the full style.
- Smallest change that solves the problem. Deletion beats addition.
- Done means verified against the real artifact: run the tests, the typecheck, or the app (browser-harness for web UI). "It compiles" is not done.
- A repo's own check lives in an executable `.agents/verify` (e.g. typecheck + lint). A Stop hook (Claude Code) and a plugin (opencode) run it when you finish with uncommitted changes. If a repo you change has none, propose one.
- A correction I make twice should become a lint rule, a hook or a script, not another line of prose. Propose one.
- Ask before irreversible or outward-facing actions: pushes to shared branches, deploys, deleting data, messages to people.
- AskUserQuestion goes to a shared queue (`claude-ask`, a panel in the Herdr app with Konsole Glass). Unanswered after 15 min, the option labelled "(Recommended)" (else the first) is picked and the answer says "auto-picked": so always mark the safe choice "(Recommended)", and carry on with it. For a longer wait, end the question with `[wait 45m]` (max 110).

## This machine
@~/.config/host/claude.md
