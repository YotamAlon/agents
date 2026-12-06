# Agents

Personal AI agent rules and skills, with scripts to link them into an agent's user folder or a specific project.

## Structure

- `rules/` — Personal rule files (`rules.md` and any additional `.md` files).
- `skills/` — Personal skill folders (each skill is a folder containing `SKILL.md`).
- `link-agent.ps1` — PowerShell script for Windows (and PowerShell 7+).
- `link-agent.sh` — Bash script for macOS, Linux, WSL, and Git Bash.

## Usage

### PowerShell

```powershell
# Link into an agent's user folder
.\link-agent.ps1 claude
.\link-agent.ps1 gemini

# Link directly into a project directory
.\link-agent.ps1 claude C:\path\to\project
.\link-agent.ps1 gemini .

# Preview without making changes
.\link-agent.ps1 claude -DryRun

# Back up and replace existing non-link files
.\link-agent.ps1 gemini -Force

# List all supported agents and target paths
.\link-agent.ps1 -List
```

### Bash

```bash
# Link into an agent's user folder
./link-agent.sh claude
./link-agent.sh gemini

# Link directly into a project directory
./link-agent.sh claude /path/to/project
./link-agent.sh gemini .

# Preview without making changes
./link-agent.sh claude --dry-run

# Back up and replace existing non-link files
./link-agent.sh gemini --force

# List all supported agents and target paths
./link-agent.sh --list
```

## Supported Agents

| Agent | User Rules | User Skills | Project Rules | Project Skills |
| :--- | :--- | :--- | :--- | :--- |
| `claude` | `~/.claude/rules/*.md` | `~/.claude/skills/` | `.claude/rules/*.md` | `.claude/skills/` |
| `gemini` | `~/.gemini/GEMINI.md` | `~/.gemini/skills/` | `GEMINI.md` | `.gemini/skills/` |
| `antigravity` | `~/.gemini/GEMINI.md` | `~/.gemini/config/skills/` | `GEMINI.md` | `.agents/skills/` |
| `copilot` | `~/.copilot/copilot-instructions.md` | `~/.copilot/skills/` | `.github/copilot-instructions.md` | `.github/skills/` |
| `codex` | `~/.codex/AGENTS.md` | `~/.codex/skills/` | `AGENTS.md` | `.agents/skills/` |
| `cursor` | `~/.cursor/rules/*.mdc` | `~/.cursor/skills/` | `.cursor/rules/*.mdc` | `.cursor/skills/` |
| `windsurf` | `~/.codeium/windsurf/memories/global_rules.md` | `~/.codeium/windsurf/skills/` | `.windsurf/rules/*.md` | `.windsurf/skills/` |
| `agents` | `~/.agents/rules.md` | `~/.agents/skills/` | `AGENTS.md` | `.agents/skills/` |
