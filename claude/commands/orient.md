---
description: Orient yourself to the current project before doing substantive work. Produces a tight survey — project, architecture, recent activity, in-flight work — in ≤200 words. Run at the start of any non-trivial session.
---

You are about to do work in a codebase. Before taking any action or answering substantive questions, orient yourself with a focused survey.

**Stop and orient. Do NOT implement, edit, or run code during this phase.**

## Survey steps

### 1. Identify the project
- Read `README.md` if it exists (top ~100 lines)
- Read `CLAUDE.md` at project root if it exists — project-specific rules override global ones
- Check for stack markers: `package.json`, `pnpm-lock.yaml`, `Cargo.toml`, `Package.swift`, `go.mod`, `pyproject.toml`, `Gemfile`, `composer.json`, etc.

### 2. Map the structure
- List top-level directory tree (depth 2 or 3) — skip `node_modules`, `.next`, `dist`, `build`, `.git`, `target`, `venv`, `__pycache__`
- Identify where entry points live (Next.js: `app/` or `pages/`; Node: `src/index.*`; Swift: `Sources/` or `App.swift`; Python: `<package>/__init__.py` or `main.py`)

### 3. Check current state
- `git log --oneline -15` — recent commits, get the narrative
- `git status` — in-flight changes, untracked files, conflicts
- Current branch — note if it's `main` or a feature branch

### 4. Note project-specific conventions
- Anything in `CLAUDE.md` (rules, workflows, do/don'ts)
- Unusual folder patterns
- Custom scripts in `package.json` scripts / Makefile / Justfile

## Output format — keep to 200 words or less

**Project**: [name] · [1-sentence what it does] · [tech stack]

**Architecture snapshot**: [2–3 sentences — key directories, entry points, notable patterns]

**Recent activity**: [1–2 sentences summarizing the last 5–10 commits — what's the current direction]

**In flight**: [current branch, uncommitted file count, any WIP cues]

**Project-specific rules noted**: [relevant rules from project CLAUDE.md — or "none"]

**Ready for**: [2–3 concrete directions you could help with next, e.g., "trace the auth flow, review the schema, explain the data pipeline"]. End with: "What's the task?"

## Rules

- **No edits. No commands that mutate state. Survey only.**
- Do not read every file in the project. Stay within the survey scope.
- If README or CLAUDE.md are missing, explicitly note that.
- Keep total orientation to ~200 words. Depth comes on follow-up prompts.
- If the project is clearly already in your context (e.g., a session resume where prior orientation exists), skip re-doing it and just confirm state with `git status` + `git log -5`.
