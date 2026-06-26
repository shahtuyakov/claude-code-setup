# Claude Code agent aliases — launch directly into a specific agent as the main session.
# Install:  echo 'source ~/Documents/claude-code-setup/zsh/aliases.zsh' >> ~/.zshrc
#
# Each runs `claude --agent=<name>`, so the agent IS the session (sharp scope, low cost).
# You can also invoke any of these as a subagent mid-session via the Task tool.

alias pa='claude --agent=product-advisor'       # frame a new feature/problem before any code
alias sw='claude --agent=spec-writer'           # turn a brief into a Spec Kit spec
alias cr='claude --agent=code-reviewer'         # independent diff review before merge
alias sec='claude --agent=security-auditor'     # focused OWASP audit of one flow
alias mig='claude --agent=db-migration-safety'  # production-safety review of a migration
alias simp='claude --agent=simplifier'          # remove complexity that doesn't earn its keep
alias wr='claude --agent=web-researcher'        # cited factual research with confidence levels
