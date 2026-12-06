#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RULES_SOURCE_DIR="${SCRIPT_DIR}/rules"
SKILLS_SOURCE_DIR="${SCRIPT_DIR}/skills"

FORCE=0
DRY_RUN=0
LIST=0
AGENT=""
PROJECT_DIR=""

usage() {
    cat <<'EOF'
Usage: ./link-agent.sh <agent> [project_dir] [--force] [--dry-run]
       ./link-agent.sh --list

Links personal rules and skills from this repository into an AI agent's user
folder, or directly into a project directory when project_dir is provided.

Options:
  -f, --force     Back up and replace existing non-link files or directories
  -n, --dry-run   Show links that would be created without making changes
  -l, --list      List supported AI agents and their target paths
  -h, --help      Show this help message

Examples:
  ./link-agent.sh claude
  ./link-agent.sh gemini ~/projects/my-app
  ./link-agent.sh claude . --force
EOF
}

resolve_agent_config() {
    local agent="$1"
    local base_dir="$2"
    local is_project="$3"

    RULES_MODE=""
    RULES_EXT=".md"
    RULES_PATH=""
    SKILLS_DIR=""

    if [ "$is_project" -eq 1 ]; then
        case "$agent" in
            claude)
                RULES_MODE="dir"
                RULES_EXT=".md"
                RULES_PATH="${base_dir}/.claude/rules"
                SKILLS_DIR="${base_dir}/.claude/skills"
                ;;
            gemini)
                RULES_MODE="file"
                RULES_PATH="${base_dir}/GEMINI.md"
                SKILLS_DIR="${base_dir}/.gemini/skills"
                ;;
            antigravity)
                RULES_MODE="file"
                RULES_PATH="${base_dir}/GEMINI.md"
                SKILLS_DIR="${base_dir}/.agents/skills"
                ;;
            copilot)
                RULES_MODE="file"
                RULES_PATH="${base_dir}/.github/copilot-instructions.md"
                SKILLS_DIR="${base_dir}/.github/skills"
                ;;
            codex)
                RULES_MODE="file"
                RULES_PATH="${base_dir}/AGENTS.md"
                SKILLS_DIR="${base_dir}/.agents/skills"
                ;;
            cursor)
                RULES_MODE="dir"
                RULES_EXT=".mdc"
                RULES_PATH="${base_dir}/.cursor/rules"
                SKILLS_DIR="${base_dir}/.cursor/skills"
                ;;
            windsurf)
                RULES_MODE="dir"
                RULES_EXT=".md"
                RULES_PATH="${base_dir}/.windsurf/rules"
                SKILLS_DIR="${base_dir}/.windsurf/skills"
                ;;
            agents)
                RULES_MODE="file"
                RULES_PATH="${base_dir}/AGENTS.md"
                SKILLS_DIR="${base_dir}/.agents/skills"
                ;;
            *)
                return 1
                ;;
        esac
    else
        case "$agent" in
            claude)
                RULES_MODE="dir"
                RULES_EXT=".md"
                RULES_PATH="${base_dir}/.claude/rules"
                SKILLS_DIR="${base_dir}/.claude/skills"
                ;;
            gemini)
                RULES_MODE="file"
                RULES_PATH="${base_dir}/.gemini/GEMINI.md"
                SKILLS_DIR="${base_dir}/.gemini/skills"
                ;;
            antigravity)
                RULES_MODE="file"
                RULES_PATH="${base_dir}/.gemini/GEMINI.md"
                SKILLS_DIR="${base_dir}/.gemini/config/skills"
                ;;
            copilot)
                RULES_MODE="file"
                RULES_PATH="${base_dir}/.copilot/copilot-instructions.md"
                SKILLS_DIR="${base_dir}/.copilot/skills"
                ;;
            codex)
                RULES_MODE="file"
                RULES_PATH="${base_dir}/.codex/AGENTS.md"
                SKILLS_DIR="${base_dir}/.codex/skills"
                ;;
            cursor)
                RULES_MODE="dir"
                RULES_EXT=".mdc"
                RULES_PATH="${base_dir}/.cursor/rules"
                SKILLS_DIR="${base_dir}/.cursor/skills"
                ;;
            windsurf)
                RULES_MODE="file"
                RULES_PATH="${base_dir}/.codeium/windsurf/memories/global_rules.md"
                SKILLS_DIR="${base_dir}/.codeium/windsurf/skills"
                ;;
            agents)
                RULES_MODE="file"
                RULES_PATH="${base_dir}/.agents/rules.md"
                SKILLS_DIR="${base_dir}/.agents/skills"
                ;;
            *)
                return 1
                ;;
        esac
    fi

    return 0
}

list_agents() {
    local agents="agents antigravity claude codex copilot cursor gemini windsurf"
    echo "Supported AI agents:"
    for name in $agents; do
        resolve_agent_config "$name" "~" 0
        local u_rules="$RULES_PATH"
        local u_skills="$SKILLS_DIR"
        resolve_agent_config "$name" "<project>" 1
        local p_rules="$RULES_PATH"
        local p_skills="$SKILLS_DIR"
        echo ""
        echo "  $name"
        echo "    User rules:    $u_rules"
        echo "    User skills:   $u_skills"
        echo "    Proj rules:    $p_rules"
        echo "    Proj skills:   $p_skills"
    done
}

ensure_dir() {
    local dir="$1"
    if [ -d "$dir" ]; then
        return 0
    fi
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "[DRY-RUN] mkdir -p $dir"
        return 0
    fi
    mkdir -p "$dir"
}

create_link() {
    local src="$1"
    local dest="$2"
    local parent_dir
    parent_dir="$(dirname "$dest")"

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "[DRY-RUN] $dest -> $src"
        return 0
    fi

    ensure_dir "$parent_dir"

    if [ -L "$dest" ]; then
        rm "$dest"
    elif [ -e "$dest" ]; then
        if [ "$FORCE" -eq 1 ]; then
            local backup_path="${dest}.bak.$(date +%Y%m%d%H%M%S)"
            mv "$dest" "$backup_path"
            echo "Backed up existing path to $backup_path"
        else
            echo "Warning: Skipping existing path (use --force to back up and replace): $dest" >&2
            return 0
        fi
    fi

    ln -s "$src" "$dest"
    echo "Linked: $dest -> $src"
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        -f|--force)
            FORCE=1
            ;;
        -n|--dry-run)
            DRY_RUN=1
            ;;
        -l|--list)
            LIST=1
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        -*)
            echo "Error: Unknown option '$1'" >&2
            usage >&2
            exit 1
            ;;
        *)
            if [ -z "$AGENT" ]; then
                AGENT="$1"
            elif [ -z "$PROJECT_DIR" ]; then
                PROJECT_DIR="$1"
            else
                echo "Error: Unexpected extra argument '$1'" >&2
                usage >&2
                exit 1
            fi
            ;;
    esac
    shift
done

if [ "$LIST" -eq 1 ]; then
    list_agents
    exit 0
fi

if [ -z "$AGENT" ]; then
    usage >&2
    exit 1
fi

AGENT_KEY="$(printf '%s' "$AGENT" | tr '[:upper:]' '[:lower:]')"
IS_PROJECT=0
TARGET_BASE="$HOME"

if [ -n "$PROJECT_DIR" ]; then
    if [ ! -d "$PROJECT_DIR" ]; then
        echo "Error: Project directory does not exist: $PROJECT_DIR" >&2
        exit 1
    fi
    TARGET_BASE="$(cd "$PROJECT_DIR" && pwd)"
    IS_PROJECT=1
fi

if ! resolve_agent_config "$AGENT_KEY" "$TARGET_BASE" "$IS_PROJECT"; then
    echo "Error: Unknown agent '$AGENT'. Supported agents: agents, antigravity, claude, codex, copilot, cursor, gemini, windsurf" >&2
    exit 1
fi

if [ "$IS_PROJECT" -eq 1 ]; then
    echo "Linking rules and skills for '$AGENT_KEY' into project ($TARGET_BASE)..."
else
    echo "Linking rules and skills for '$AGENT_KEY' into user ($TARGET_BASE)..."
fi

# Link rules
if [ -d "$RULES_SOURCE_DIR" ]; then
    rule_files=()
    while IFS= read -r file; do
        rule_files+=("$file")
    done < <(find "$RULES_SOURCE_DIR" -maxdepth 1 -type f -name '*.md' | sort)

    if [ "${#rule_files[@]}" -eq 0 ]; then
        echo "No .md files found in $RULES_SOURCE_DIR."
    elif [ "$RULES_MODE" = "dir" ]; then
        ensure_dir "$RULES_PATH"
        for file in "${rule_files[@]}"; do
            base_name="$(basename "$file")"
            if [ "$RULES_EXT" != ".md" ]; then
                base_name="${base_name%.md}${RULES_EXT}"
            fi
            create_link "$file" "${RULES_PATH}/${base_name}"
        done
    else
        primary_rule="${rule_files[0]}"
        for file in "${rule_files[@]}"; do
            lower_name="$(basename "$file" | tr '[:upper:]' '[:lower:]')"
            if [ "$lower_name" = "rules.md" ]; then
                primary_rule="$file"
                break
            fi
        done
        create_link "$primary_rule" "$RULES_PATH"
        if [ "${#rule_files[@]}" -gt 1 ]; then
            echo "Warning: '$AGENT_KEY' uses a single rules file ($RULES_PATH); only '$(basename "$primary_rule")' was linked." >&2
        fi
    fi
else
    echo "Warning: Rules directory not found: $RULES_SOURCE_DIR" >&2
fi

# Link skills
if [ -d "$SKILLS_SOURCE_DIR" ]; then
    ensure_dir "$SKILLS_DIR"
    skill_folders=()
    while IFS= read -r dir; do
        skill_folders+=("$dir")
    done < <(find "$SKILLS_SOURCE_DIR" -maxdepth 1 -mindepth 1 -type d ! -name '.*' | sort)

    if [ "${#skill_folders[@]}" -eq 0 ]; then
        echo "No skill folders found in $SKILLS_SOURCE_DIR yet (ensured $SKILLS_DIR exists)."
    else
        for dir in "${skill_folders[@]}"; do
            skill_name="$(basename "$dir")"
            create_link "$dir" "${SKILLS_DIR}/${skill_name}"
        done
    fi
else
    echo "Warning: Skills directory not found: $SKILLS_SOURCE_DIR" >&2
fi

echo "Done."
