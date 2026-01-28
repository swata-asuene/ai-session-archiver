#!/bin/bash
# AI Session Archiver Configuration
# Edit this file to match your environment

# =============================================================================
# REQUIRED: Set your Obsidian vault path
# =============================================================================
OBSIDIAN_VAULT_PATH="/Users/watanabe.shogo/Documents/Obsidian Vault"

# =============================================================================
# Output folder name inside Obsidian vault
# =============================================================================
AI_SESSION_FOLDER="AI-session"

# =============================================================================
# Source directories (where AI tools store session data)
# =============================================================================
CLAUDE_CODE_SOURCE="$HOME/.claude/projects"
CODEX_CLI_SOURCE="$HOME/.codex/sessions"

# =============================================================================
# Output folder names (inside AI_SESSION_FOLDER)
# =============================================================================
CLAUDE_CODE_FOLDER="Claude-Code"
CODEX_CLI_FOLDER="Codex-CLI"

# =============================================================================
# Helper function to get full output path
# =============================================================================
get_output_path() {
    echo "$OBSIDIAN_VAULT_PATH/$AI_SESSION_FOLDER/$1"
}

# =============================================================================
# Watcher settings
# =============================================================================
POLL_INTERVAL=5          # Seconds between checks for new sessions
RECENT_MINUTES=10        # Process files modified within this time window
LOG_RETENTION_DAYS=30    # Days to keep log files

# =============================================================================
# Script directory (usually no need to change)
# =============================================================================
SCRIPT_DIR="$HOME/.ai-obsidian"
