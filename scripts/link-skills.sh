#!/usr/bin/env bash
# Claude Code only reads ~/.claude/skills; opencode also reads ~/.agents/skills (dedupes by ID). Link shared skills in.
mkdir -p ~/.claude/skills
for s in ~/.agents/skills/*/; do ln -sfn "${s%/}" ~/.claude/skills/; done
find ~/.claude/skills -maxdepth 1 -xtype l -delete # drop links to skills that were removed
