# Claude Code Setup

An opinionated, batteries-included [Claude Code](https://claude.com/claude-code) configuration:
7 focused sub-agents, 6 safety/quality hooks, 10 pattern skills, a custom status line,
agent launch aliases, and a CLAUDE.md template — plus a one-command installer.

Built around a simple idea: **let the harness enforce your rules** (no accidental
`push`/`commit`/`rm -rf`, lint+typecheck before "done") so you don't have to police
the model, and **give each kind of review its own sharp-scoped agent** instead of one
do-everything prompt.

---

## What's inside

| Piece | What it does |
|-------|--------------|
| **7 agents** | Independent, single-purpose reviewers/advisors (code review, security, migrations, product framing, specs, simplification, research) |
| **6 hooks** | Force-approval guards for git/destructive commands, a lint+typecheck gate, git context + date injection, desktop notifications |
| **10 skills** | On-demand pattern libraries (React, Swift, Node, DB, design, DevOps, system design, API review, task breakdown, skill authoring) |
| **status line** | `project · branch* · model · context% · $cost`, color-coded |
| **aliases** | `pa`/`sw`/`cr`/`sec`/`mig`/`simp`/`wr` — launch straight into an agent |
| **CLAUDE.md.example** | A tight, ready-to-customize global instruction file |

---

## Requirements

- [Claude Code](https://claude.com/claude-code) CLI
- [`jq`](https://jqlang.github.io/jq/) — the hooks parse JSON with it (`brew install jq`)
- macOS for the notification hook (`osascript`); harmless no-op elsewhere
- Node + a `lint`/`typecheck` script for the Stop gate (skips quietly if absent)
- Optional: `gtimeout` (`brew install coreutils`) so the Stop gate can time-box long runs

---

## Install

```bash
git clone https://github.com/shahtuyakov/claude-code-setup.git ~/Documents/claude-code-setup
cd ~/Documents/claude-code-setup
./install.sh            # symlinks into ~/.claude (use --copy for a static snapshot)
```

The installer **backs up** anything it would replace into `~/.claude/.backup-setup-<timestamp>/`,
and **never overwrites** an existing `settings.json` or `CLAUDE.md` — it tells you what to merge.

Then wire up the aliases:

```bash
echo 'source ~/Documents/claude-code-setup/zsh/aliases.zsh' >> ~/.zshrc && source ~/.zshrc
```

---

## The agents

Each is independent (no memory of the conversation that produced a change) and tightly scoped —
they say "looks good" when it's good and refuse to invent issues to seem useful.

| Alias | Agent | Use it for |
|-------|-------|-----------|
| `pa`  | **product-advisor** | Framing a new feature — interrogates the problem before any code |
| `sw`  | **spec-writer** | Turning a brief into a [Spec Kit](https://github.com/github/spec-kit)-format spec |
| `cr`  | **code-reviewer** | Independent diff review before merge (correctness/security/maintainability) |
| `sec` | **security-auditor** | Focused OWASP audit of one flow (auth, uploads, webhooks, PII) |
| `mig` | **db-migration-safety** | Production safety of a migration (locks, data loss, rollback) |
| `simp`| **simplifier** | Removing complexity that doesn't earn its keep |
| `wr`  | **web-researcher** | Cited, cross-checked factual research with confidence levels |

Run as a dedicated session (`cr`), or invoke any of them mid-task as a subagent via the Task tool.

---

## The hooks (your safety net)

Configured in `settings.json`, scripts in `claude/hooks/`:

| Hook | Event | Effect |
|------|-------|--------|
| `pretool-git-guard.sh` | PreToolUse | Forces approval on `git push` / `commit` / `--force` / `--no-verify` — **even via `git -C`** |
| `pretool-danger-guard.sh` | PreToolUse | Forces approval on `rm -rf`, `reset --hard`, `clean -fd`, `branch -D`, `DROP/TRUNCATE` |
| `stop-lint-gate.sh` | Stop | Runs `lint` + `typecheck` on tracked changes; blocks "done" until they pass |
| `session-start-git.sh` | SessionStart | Injects branch / dirty-count / last-commit context |
| `userprompt-date.sh` | UserPromptSubmit | Injects today's date so the model isn't guessing "now" |
| `notification-macos.sh` | Notification | Desktop ping on approval/idle prompts |

These force an **approval prompt** — they never auto-execute or auto-block anything destructive.

---

## The skills

On-demand pattern libraries the model pulls in when relevant:
`react-patterns` · `swift-patterns` · `node-backend` · `database-patterns` · `design-patterns` ·
`devops-patterns` · `system-design` · `api-design-reviewer` · `task-breakdown` · `skill-creator`

---

## Status line

```
project · branch* · model · context% · $cost
```

Branch turns yellow with a `*` when the tree is dirty; context % goes dim → yellow → red as it fills.

---

## Customizing

- **`effortLevel`** in `settings.json` is `xhigh` (max reasoning). Dial down to `high`/`medium` to cut cost.
- **`CLAUDE.md`** — `claude/CLAUDE.md.example` is a starting point; rewrite the "About me" section.
- **Hooks** — pure bash; edit freely. To disable one, remove its block from `settings.json`.
- **Spec Kit** — the `spec-writer` agent references a Spec Kit template path; point it at your install.

---

## Recommended workflow

```
idea → pa → sw → /speckit.plan → implement (Plan Mode) → cr → simp → [sec | mig] → ship
```

Frame with `pa`, spec with `sw`, plan in Plan Mode (`shift+tab` twice), gate with `cr`
(plus `sec`/`mig` when triggered), trim with `simp` — and let the hooks enforce the rest.
See [`docs/best-practices.md`](docs/best-practices.md) for the full reference.

---

## License

MIT — see [LICENSE](LICENSE). Use it, fork it, make it yours.
