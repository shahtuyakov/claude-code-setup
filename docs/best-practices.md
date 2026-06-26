# Claude Code — Personal Best Practices

Living reference for this Claude Code setup. Updated as new features are adopted.

Last updated: 2026-06-22

---

## 1. Current setup summary

### Global config
- **`~/.claude/CLAUDE.md`** — collaboration rules, code style, hard rules (never push/commit without asking, always lint+typecheck before done, no README docs)
- **`~/.claude/settings.json`** — `effortLevel: xhigh`, `voice.enabled: true`, status line + hooks wired
- **`~/.claude/statusline.sh`** — project · branch* · model · context% · $cost
- **Hooks** (`~/.claude/hooks/`):
  - `session-start-git.sh` — SessionStart: inject git metadata
  - `userprompt-date.sh` — UserPromptSubmit: inject current date
  - `pretool-git-guard.sh` — PreToolUse: git push/commit/force/no-verify guard (global-option aware — `git -C …` can't bypass)
  - `pretool-danger-guard.sh` — PreToolUse: rm -rf, reset --hard, clean -fd, branch -D, DROP TABLE guard (same global-option hardening)
  - `stop-lint-gate.sh` — Stop: enforce lint+typecheck before done (triggers on tracked changes only)
  - `notification-macos.sh` — Notification: desktop ping on approval/idle
- **`~/.claude/commands/orient.md`** — `/orient` slash command for focused project survey

### Global agents (`~/.claude/agents/`)
| Agent | Model | Purpose |
|-------|-------|---------|
| product-advisor | opus | Problem framing → product brief |
| spec-writer | opus | Brief → Spec Kit spec |
| web-researcher | sonnet | Factual research with sources + confidence |
| code-reviewer | opus | Independent diff review |
| security-auditor | opus | Focused OWASP audit of a flow |
| db-migration-safety | opus | Production-safety review of a migration |
| simplifier | sonnet | Remove complexity that doesn't earn its keep |

### Global skills (`~/.claude/skills/`)
react-patterns · swift-patterns · node-backend · database-patterns · design-patterns · devops-patterns · system-design · task-breakdown · api-design-reviewer · skill-creator

### MCP servers (user-scope, global)
- **context7** — library docs (https://mcp.context7.com/mcp)
- **claude.ai integrations** — Vercel, tldraw, Figma, Gmail, Gcal, Gdrive, Similarweb

### Enabled plugins
- frontend-design@claude-code-plugins
- swift-lsp@claude-plugins-official

### Spec Kit
- `~/Documents/spec-kit` — referenced by CLAUDE.md for spec-driven workflow

---

## 2. Agent aliases — reference card

All aliases live in `~/.zshrc`. Each launches Claude Code with the agent as the main session (not a subagent).

| Alias | Agent | When to use |
|-------|-------|-------------|
| `pa` | product-advisor | New feature idea; frame the problem first |
| `sw` | spec-writer | Brief in hand; produce the spec |
| `cr` | code-reviewer | Before merge; independent diff review |
| `sec` | security-auditor | Auth, PII, uploads, webhooks shipped |
| `mig` | db-migration-safety | Any schema change on a real DB |
| `simp` | simplifier | Code passed review; look for dead weight |
| `wr` | web-researcher | External facts with citations |

### Examples (using this user's actual repos)

**`pa` — product-advisor**
```bash
cd ~/Documents/your-app && pa
> "I want users to share a pin with a public link so anyone can view it without an account"
```
Agent asks: who's the user, what job, what's painful today, what does success look like. Won't let you jump to implementation.

**`sw` — spec-writer**
```bash
cd ~/Documents/your-app && sw
> "Here's the brief: <paste product-advisor output>"
```
Agent produces `specs/public-pin-sharing/spec.md` with prioritized user stories, FR-xxx, SC-xxx, `[NEEDS CLARIFICATION: ...]` markers.

**`cr` — code-reviewer**
```bash
cd ~/Documents/your-app && git checkout feature/pin-sharing && cr
> "Review git diff main...HEAD"
```
Agent reads the diff, returns Blocking / Important / Nits with `file:line` refs. Says LGTM if nothing's wrong.

**`sec` — security-auditor**
```bash
cd ~/Documents/your-app && sec
> "Audit the /api/pins/[id]/share endpoint. Threat model: unauthenticated attacker trying to access private pins."
```
Agent traces auth flow, checks for IDOR, leaky errors, rate limits. Returns findings by severity.

**`mig` — db-migration-safety**
```bash
cd ~/Documents/your-app && mig
> "Review drizzle/0015_add_share_token.sql. Pins table is ~500k rows, low write volume, zero downtime required."
```
Agent evaluates locks, runtime estimate, rollback path. Verdict: SAFE / CAUTION / UNSAFE AS WRITTEN.

**`simp` — simplifier**
```bash
cd ~/Documents/your-app && simp
> "Review src/app/api/pins/route.ts"
```
Agent flags dead code, single-caller helpers, redundant guards. Shows before/after with line count delta. Caps at 5 suggestions.

**`wr` — web-researcher**
```bash
wr
> "Is pgvector's HNSW index still considered experimental in Postgres 17? What's the current production-ready status?"
```
Agent searches, cross-checks primary sources, returns brief with confidence labels and URLs.

---

## 3. Status line — what each field means

Format: `project · branch* · model · context% · $cost`

- **project** (bold cyan) — last segment of cwd (e.g., `your-app`, `another-app`)
- **branch** — current git branch
  - **green** = clean working tree
  - **yellow + `*` suffix** = uncommitted changes (safety cue)
- **model** (magenta) — `Opus` / `Sonnet` / `Haiku`
- **context%** — used percentage of context window
  - **dim** ≤60% (healthy)
  - **yellow** 60–80% (start wrapping up)
  - **red** >80% (consider `/clear` or `/compact`)
- **$cost** (dim) — session spend in USD

Script: `~/.claude/statusline.sh` (uses jq; safe to edit)

---

## 4. Boris Cherny's tips — implementation tracker

Boris Cherny (@bcherny) is one of the creators of Claude Code. Tips from his March 2026 thread, adapted to this user's workflow.

### ✅ #1 — `--agent=<name>` to launch directly into an agent
**Status**: Implemented. 7 aliases in `~/.zshrc`.
**Why**: Agent IS the session. No orchestration layer. Sharper scope, lower cost.
**See**: section 2 above.

### ✅ #2 — `--add-dir` for multi-repo context
**Status**: Known. No config needed — flag + slash command.
**What**: `claude --add-dir <path>` at startup, or `/add-dir <path>` mid-session, gives Claude access to another directory (read + write).

**When to use**:
- Port a pattern from one repo to another
- Debug a cross-service flow (e.g., your-app ↔ another-service)
- Reference past implementations without copy-paste

**Examples**:
```bash
# Port pattern across repos
cd ~/Documents/your-app
claude --add-dir ~/Documents/another-app
> "Adapt the JWT refresh pattern from another-app to your-app's src/lib/auth.ts"

# Cross-service debugging
cd ~/Documents/your-app
claude --add-dir ~/Documents/another-service
> "Trace POST /api/pins to another-service's consumer. Where are messages dropping?"

# Mid-session add
claude
> "/add-dir ~/Documents/another-app"

# Combine with agent
claude --agent=code-reviewer --add-dir ~/Documents/another-app
> "Review your-app's auth.ts against another-app's pattern"
```

**Gotchas**:
- Added dirs are read + write. Say "read-only" in prompt if needed.
- Big multi-repo sessions eat context faster — watch status line %.
- Both repos' CLAUDE.md files load; usually global CLAUDE.md dominates.
- Keep git commits scoped per repo.

### ✅ #3 — `/btw` for side queries
**Status**: Known. No config needed.
**What**: Single-shot question against current session context. Sees everything the main thread has seen. **Has NO tool access** (no read/bash/search/fetch). Reply shown in dismissible overlay, not saved to conversation history. Runs even while Claude is working.

**Good fits**:
- "What did we decide about X earlier?"
- "Remind me what the schema looks like" (already loaded)
- Checking past decisions mid-task

**Bad fits**:
- Anything needing tools (read files, grep, web) → use main thread or `wr`
- Back-and-forth questions → main thread
- Fresh info Claude hasn't seen → won't work

**Example**:
```
# While code-reviewer is crawling a large diff:
/btw what did we agree the JWT expiry should be?
> "24 hours, per the spec from earlier this session."
# Overlay dismissed; code-reviewer continues uninterrupted.
```

**Contrast**:
| Tool | Sees main context | Has tools |
|------|-------------------|-----------|
| `/btw` | ✅ | ❌ |
| Subagent (`Task`) | ❌ | ✅ |
| `wr` separate session | ❌ | ✅ |

### 📖 #4 — Git worktrees + `claude -w`
**Status**: Documented, adoption deferred. Re-visit when comfortable.
**What**: Parallel Claude sessions on the same repo, each on its own branch and working directory. Multiple Claudes, zero file conflicts.

**Mechanics**:
- `claude -w <name>` or `claude -w` (auto-generated name like `bright-running-fox`)
- Auto-runs `git worktree add .claude/worktrees/<name>`
- Creates new branch `worktree-<name>` from `origin/HEAD`
- On exit:
  - **No changes** → worktree + branch auto-deleted
  - **Changes exist** → prompts keep/discard

**Pre-flight setup (required per repo)**:
```bash
echo ".claude/worktrees/" >> .gitignore
```
Otherwise worktree checkouts show as untracked files in main repo.

**Optional — copy env files into new worktrees**:
Create `.worktreeinclude` at project root (uses `.gitignore` syntax):
```
.env
.env.local
```

**Common flows**:

```bash
# Parallel feature + review
# Terminal 1
cd ~/Documents/your-app
claude -w pin-sharing --agent=spec-writer

# Terminal 2 (same repo, different branch)
cd ~/Documents/your-app
claude -w review-auth --agent=code-reviewer

# Risky spike, throwaway on exit
claude -w spike
# "Try migrating from Drizzle to Prisma"
# Exit → "discard" → vanishes

# Combined with agent + add-dir
claude -w debug --add-dir ~/Documents/another-service --agent=web-researcher
```

**Mid-session worktree hop**:
- `/resume` picker shows worktree sessions
- Selecting one auto-`cd`s you into its directory

**Gotchas**:
- **`.gitignore` first** — critical or main repo pollutes
- **Stale `origin/HEAD`** → `git remote set-head origin -a` if wrong branch gets used as base
- **`.env` missing** in new worktrees unless using `.worktreeinclude`
- **Orphaned subagent worktrees** auto-clean after 7 days with no unpushed commits
- **Session picker is per-dir** — `/resume` only shows sessions from current cwd
- **Port conflicts** if running `pnpm dev` in multiple worktrees simultaneously
- **Status line shows branch** as `worktree-<name>*` — helps avoid committing from wrong terminal

**Subagent worktree isolation**:
When invoking a subagent via Task tool, passing `isolation: "worktree"` puts it in its own worktree using the same machinery. Auto-cleaned if no changes.

**Docs**: https://code.claude.com/docs/en/common-workflows.md#run-parallel-claude-code-sessions-with-git-worktrees

### ✅ #5 — `/loop` — recurring tasks (fixed or dynamic)
**Status**: Known. No config needed.

**Two modes**:
- **Fixed**: `/loop 5m <task>` — runs every N time units (cron-like)
- **Dynamic**: `/loop <task>` (no interval) — Claude self-paces based on state

**Dynamic mode mechanics**:
- Claude does the work each tick, picks the next delay based on what's happening
- Can use the `Monitor` tool to stream events from background processes (bypasses polling entirely)
- Delay window: 60s–3600s (auto-clamped)
- Avoid ~300s (cache TTL is 5 min — worst cost)

**When to use which**:
| Use case | Mode |
|----------|------|
| "Check every 5 min until X" | Fixed |
| "Tell me when X finishes" | Dynamic |
| "Run 5 times, evenly spaced" | Fixed |
| "Poll flaky service with backoff" | Dynamic |
| "Tail a long-running log" | Dynamic + Monitor |

**Examples**:
```
# Wait for deploy
/loop watch my latest Vercel deploy for your-app. Report when it finishes or fails.

# PR CI check with failure tailing
/loop check CI on PR #42. Surface any failures as they appear.

# Long Modal worker job
/loop check my Modal jobs. Ping when 'your-worker' finishes.

# Fixed cadence — flaky test stability
/loop 30s run pnpm test auth and report after 5 consecutive passes

# Sanity test
/loop check git status, tell me if anything changes, give up after 3 ticks
```

**Gotchas**:
- Loops survive `/clear`. Stop with `/stop` or kill session.
- Dynamic mode needs a concrete stop condition — e.g., "until build succeeds or fails."
- Avoid ~300s intervals — cache TTL pitfall.
- Monitor beats polling when the signal is a stdout line or process exit.
- Cost accumulates — 2-min polls over 8 hours = 240 turns.

### 🚫 #6 — `/batch` for large changesets
**Status**: Skipped by choice.
**What**: Fan-out work across many worktree agents for large refactors/migrations (renames across 100+ files, cross-cutting migrations).
**Why skipped**: User prefers manual control over every change. Revisit only if a genuinely parallelizable migration comes up (e.g., "move every API route to new auth middleware") where manual review would still happen per-batch.

### 📖 #7 — `--bare` for minimal SDK / non-interactive startup
**Status**: Documented. Adopt only when writing scripts or hooks.
**What**: For `claude -p "<prompt>"` and the TS/Python SDKs, `--bare` skips auto-loading of CLAUDE.md, settings.json, and MCP servers. Up to 10x faster startup. You explicitly specify what to load.

**Does not apply to interactive `claude` sessions — only `claude -p` and SDKs.**

**When to use**:
- Pre-commit / pre-push hooks that invoke Claude
- CI integrations
- Batch scripts running Claude across many files
- Anywhere startup overhead matters

**Examples**:
```bash
# Pre-commit secret scan
git diff --cached | claude -p --bare --model=haiku \
  "Scan this diff for hardcoded secrets. Reply 'OK' or list findings."

# Batch file summaries
for file in src/**/*.ts; do
  claude -p --bare --model=haiku "One-line summary" < "$file" >> summaries.md
done

# CI with explicit settings (no env leak)
claude -p --bare --model=sonnet --settings=./ci-settings.json \
  "Review this PR: $(git diff origin/main)"
```

**Gotchas**:
- Nothing auto-loads — no CLAUDE.md, no MCP, no settings. Pass explicitly if needed: `--settings`, `--mcp-config`.
- Set `--model` explicitly (usually `haiku` for cheap/fast).
- Doesn't apply to interactive `claude` — only `claude -p` and SDKs.

**Note**: the commit/push guardrails this anticipated got built as plain bash hooks (no `--bare` needed) — see §5b. `--bare` still awaits its first real use (a Claude-in-a-script scenario).

### ⏳ #8 — `/autofix-pr` for PR autofix
**Status**: Not yet covered.
**What**: Kick off cloud autofix on CI failures from CLI after finishing a PR.

### ✅ #9 — `/voice` for voice input
**Status**: Enabled via the `voice` object in settings (`voice.enabled: true`, `voice.mode: hold`). Run `/voice` in-session.

---

## 5. Underrated features worth knowing

### Plan Mode
- Hard-blocks edits until you exit the mode
- Toggle: `shift+tab` twice
- Matches CLAUDE.md's "plan before acting" rule — makes it mechanical

### `/rewind` checkpoints
- Undo exploration branches
- Essential before risky multi-file changes

### Thinking budgets in prompts
- Say "think harder" or "ultrathink" in a prompt → routes to extended thinking
- Free quality boost on architectural decisions
- Don't use on routine work (slower, more expensive)

### Manual `/compact`
- Forces compaction before auto-compaction hits
- Useful when status line shows context creeping past 60%

### MCP tool prefixes
- Scope a query to a specific MCP server
- Example: `@context7 what's the Drizzle ORM migration API?`

---

## 5b. Enforcement & orientation — hooks

### SessionStart: lightweight git context
**Script**: `~/.claude/hooks/session-start-git.sh`
**Fires**: once per session start / resume

**What it injects into context** (if cwd is a git repo):
```
Repo context (from SessionStart hook):
- Project: your-app
- Branch: main · 3 uncommitted file(s) (up to date with origin/main)
- Last commit: 5080a83 Update .gitignore for Claude worktrees (39 minutes ago)
```

**Cheap**: 3 lines, runs `git` only (no file reads). Not an orientation — just metadata.

**Silent on non-git directories**: exits without injecting anything.

**Use alongside `/orient`**: the hook gives free metadata every session; `/orient` is the opt-in deep survey when you're about to do substantive work.

---

### PreToolUse: git safety guard
**Script**: `~/.claude/hooks/pretool-git-guard.sh`
**Matches**: `Bash` tool calls

Forces "ask" permission on:
- `git push` (any form) / `git push --force` / `git push -f`
- `git commit` (any form, incl. `--amend`)
- Any git subcommand with `--no-verify`

**Global-option aware**: a `GITOPT` group lets the matcher skip `git` global options (`-C <path>`, `-c k=v`, `--git-dir=`, `--work-tree=`, `--no-pager`, `-p`) sitting between `git` and the subcommand — so `git -C /repo commit` and `git -c user.email=x push` are caught, not bypassed.

Silent pass-through for: `git status`, `git diff`, `git log`, `git show`, `git checkout`, `git fetch`, `git pull`.

---

### PreToolUse: destructive command guard
**Script**: `~/.claude/hooks/pretool-danger-guard.sh`
**Matches**: `Bash` tool calls

Forces "ask" permission on:
- `rm -rf` (any path)
- `git reset --hard`
- `git clean -fd` (or equivalent flag combos)
- `git checkout .` / `git restore .`
- `git branch -D` (force-delete)
- `DROP TABLE` / `TRUNCATE TABLE` (SQL)

The git rules share the same `GITOPT` hardening as the git guard — `git -C /repo reset --hard` is caught, not bypassed. Known gap: `rm` long-form flags (`--recursive --force`) aren't matched; the `-rf` / `-fr` / `-r -f` combos are.

---

### Stop: lint + typecheck gate
**Script**: `~/.claude/hooks/stop-lint-gate.sh`
**Fires**: when Claude finishes a response

**What it does**: if the project has **tracked** (staged or unstaged) changes and a `package.json` with lint/typecheck scripts, runs them before letting Claude finalize. If either fails, blocks the stop and feeds failures back — Claude must address them.

**Trigger fix (2026-06-22)**: gate now checks `git diff` / `git diff --cached` (tracked changes) instead of `git status --porcelain`. Untracked files (scratch scripts, a fresh `.claude/`, etc.) no longer count as "dirty" — previously they kept the tree perpetually dirty and ran the full lint+typecheck on *every* turn, including Q&A-only ones.

**Skips** when:
- `stop_hook_active=true` (avoids infinite loop on retry)
- Not a git repo
- No tracked changes (an untracked-only working tree is treated as clean)
- No `package.json`
- No `lint` or `typecheck` scripts (or `tsconfig.json` fallback missing)

**Run order**: lint first (usually faster), then typecheck. Both must pass.

**Commands used**:
- `pnpm run lint` if `package.json` has `scripts.lint`
- `pnpm run typecheck` / `type-check` if available, else `pnpm exec tsc --noEmit` if `tsconfig.json` exists
- Falls back to `npm run` if pnpm not installed

**Timeout**: 90s per step. If exceeded, treats as failure.

**Output size**: tails last 50 lines of failure output into the block message so Claude has enough to act on without being flooded.

**Why**: enforces CLAUDE.md hard rule "always run lint + typecheck before claiming a task is done." Was advisory; now mechanical.

**To disable for a single session** if it's fighting you: tell me "skip the stop hook this turn" and I can add a temp marker, or comment out the `Stop` block in settings.json.

---

### UserPromptSubmit: date injection
**Script**: `~/.claude/hooks/userprompt-date.sh`
**Fires**: every prompt you submit

Injects one line of context: `Today's date: YYYY-MM-DD (Weekday) TZ`

**Why**: training data goes stale. Explicit date avoids wrong assumptions about "now" in time-sensitive work.

---

### Notification: desktop ping
**Script**: `~/.claude/hooks/notification-macos.sh`
**Fires**: on permission prompts, idle waits, MCP elicitation

Uses `osascript` for macOS native notifications. Shows `Claude · <project>` with message ("Needs approval", "Waiting for your input", etc.).

**Why**: when running parallel worktree sessions or long agent tasks, you don't want to sit watching the terminal. OS notification pulls you back when needed.

**Disable**: remove the `Notification` block from settings.json, or replace the script content with `exit 0` to silence.

---

## 5c. Slash commands

### `/orient` — project survey on demand
**File**: `~/.claude/commands/orient.md`

**Heads-up**: a bundled `orient` *skill* of the same name also exists (same purpose). Resolution order between a custom command and a same-named skill isn't formally documented — the custom command appears to win, but verify before editing one and expecting the other to fire.

**What it does**: tells Claude to stop, survey the project (README, CLAUDE.md, config files, dir structure, git log, git status), and produce a ≤200-word orientation report. No edits, no mutating commands — survey only.

**Output structure**:
- Project: name · 1-sentence description · tech stack
- Architecture snapshot (2–3 sentences)
- Recent activity (summary of last 5–10 commits)
- In flight (current branch, uncommitted count)
- Project-specific rules noted
- Ready for: 2–3 concrete directions for follow-up

**When to use**: start of any session where you'll do substantive work in an unfamiliar or long-unvisited project.

**Not needed when**: you're asking a quick question, or the SessionStart hook has already given enough context, or you know the project well.

**Future extension — per-project overrides**:
A project-specific `.claude/commands/orient.md` in a repo overrides the global version when you're in that repo. Useful for:
- your-app → tune to read src/lib/db/schema + src/app/api routes
- another-app → tune to auth + billing flows

Not built yet. Add when the global version feels too generic for a specific project.

---

## 6. Things skipped (with reasons)

- **Agent teams (experimental flag)** — parallel multi-reviewer is overkill for solo work. Revisit if hiring.
- **PostCompact hook** — edge case; easier to not run 10-hour sessions.
- **Non-interactive CI mode** — no CI loop yet needs it.
- **Per-skill model overrides** — premature tuning.
- **Skill invocability tweaks** — micro-optimization.

---

## 7. Open questions

- Thinking-budget usage — when exactly to use "think harder" vs "ultrathink"? Experiment in real sessions.
- Worktree patterns for solo work — Boris runs "dozens" of Claudes; what's the realistic ceiling for 1 person?
- Checkpoint workflow for risky DB migrations — formalize a pattern?

---

## Appendix — file locations

| What | Where |
|------|-------|
| Global instructions | `~/.claude/CLAUDE.md` |
| This doc | `~/.claude/cc-best-practices.md` |
| Global settings | `~/.claude/settings.json` |
| Status line script | `~/.claude/statusline.sh` |
| Hook scripts | `~/.claude/hooks/*.sh` |
| Global agents | `~/.claude/agents/*.md` |
| Global skills | `~/.claude/skills/*/SKILL.md` |
| Shell aliases | `~/.zshrc` |
| Spec Kit | `~/Documents/spec-kit` |
