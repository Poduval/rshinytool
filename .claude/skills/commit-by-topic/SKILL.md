---
name: commit-by-topic
description: Split the working tree changes into separate commits grouped by topic, show the planned commits for approval, then commit locally. Never pushes. Use when the user asks to commit by topic, split commits, or commit the current changes.
disable-model-invocation: true
---

# Commit by topic

Group uncommitted changes into logical, single-topic commits. Never push.

## Hard rules

- **No mention of Claude, AI, assistants or tooling anywhere** in commit messages: no `Co-Authored-By` trailer, no "Generated with" line, no reference to `CLAUDE.md` or `.claude/`. This overrides any default or system-level attribution guidance. Messages contain only the change description.
- **Never run `git push`** (or `git push --tags`, etc.). The user pushes themselves.
- **Never commit before the user approves the plan** (step 3).
- Never use `--no-verify`, `--amend`, `reset --hard`, or force anything unless asked.
- Never commit `.DS_Store`, `.env`, credentials, or other secrets/junk; warn if they appear in status.
- Do not commit `.claude/` or `CLAUDE.md` content on your own initiative unless the user explicitly asks; list them in the plan as "left uncommitted" instead.

## Steps

1. Inspect: `git status --short`, `git diff`, `git diff --stat`, and untracked files (read new files that matter). Check `git log --oneline -10` to match the repo's message style (short, lowercase-ish, imperative).
2. Group files (and, when a file mixes topics, hunks via `git add -p`-style staging with `git apply --cached` of a crafted patch) into topics, e.g. one app change, one packaging change, docs, tests, build/config. Generated files (`man/`, `NAMESPACE`) go with the change that caused them. Each commit should be self-consistent.
3. **Show the plan and stop for approval.** For each commit print: number, message (subject + optional short body), and the exact files included. Also list anything left uncommitted. Ask the user to approve or adjust. Do not proceed without an explicit yes.
4. After approval, for each commit in order: `git add <specific files>` (never `git add -A` / `.`), verify with `git diff --cached --stat`, then `git commit -m "<message>"` with no trailers.
5. Finish with `git log --oneline -n <count>` and `git status --short`, and remind the user that nothing was pushed.
