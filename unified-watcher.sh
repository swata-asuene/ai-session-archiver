#!/bin/bash
# AI Session Archiver - Unified Watcher
# Monitors AI CLI tools and converts sessions to Markdown for Obsidian

SCRIPT_DIR="$HOME/.ai-obsidian"

# Load configuration
if [[ ! -f "$SCRIPT_DIR/config.sh" ]]; then
    echo "Error: Config file not found at $SCRIPT_DIR/config.sh"
    exit 1
fi
source "$SCRIPT_DIR/config.sh"

# Check for required dependencies
if ! command -v jq &> /dev/null; then
    echo "Error: jq is required but not installed."
    echo "Install with: brew install jq"
    exit 1
fi

# Load converters
for converter in "$SCRIPT_DIR/converters/"*.sh; do
    [[ -f "$converter" ]] && source "$converter"
done

# Initialize directories
mkdir -p "$SCRIPT_DIR/logs"
mkdir -p "$SCRIPT_DIR/state"

# Log file
LOG_FILE="$SCRIPT_DIR/logs/watch.log"

# Logging function
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

# Convert ISO timestamp to readable format
convert_timestamp() {
    local ts="$1"
    if [[ "$OSTYPE" == "darwin"* ]]; then
        date -j -f "%Y-%m-%dT%H:%M:%S" "${ts%%.*}" "+%Y-%m-%d %H:%M:%S" 2>/dev/null || echo "$ts"
    else
        date -d "$ts" "+%Y-%m-%d %H:%M:%S" 2>/dev/null || echo "$ts"
    fi
}

# Extract time only from timestamp
extract_time() {
    local ts="$1"
    if [[ "$OSTYPE" == "darwin"* ]]; then
        date -j -f "%Y-%m-%dT%H:%M:%S" "${ts%%.*}" "+%H:%M:%S" 2>/dev/null || echo "${ts:11:8}"
    else
        date -d "$ts" "+%H:%M:%S" 2>/dev/null || echo "${ts:11:8}"
    fi
}

# Remove system-reminder tags from text
remove_system_reminders() {
    local text="$1"
    echo "$text" | sed 's/<system-reminder>.*<\/system-reminder>//g'
}

# Watch Claude Code sessions
watch_claude_code() {
    local source_dir="$CLAUDE_CODE_SOURCE"
    local output_dir="$OBSIDIAN_VAULT_PATH/$AI_SESSION_FOLDER/$CLAUDE_CODE_FOLDER"
    local state_file="$SCRIPT_DIR/state/processed_claude_code"

    [[ -d "$source_dir" ]] || return

    mkdir -p "$output_dir"
    touch "$state_file"

    for project_dir in "$source_dir"/*/; do
        [[ -d "$project_dir" ]] || continue
        find "$project_dir" -name "*.jsonl" -type f -mmin -"$RECENT_MINUTES" 2>/dev/null | while read -r session_file; do
            process_claude_code_session "$session_file" "$state_file" "$output_dir"
        done
    done
}

# Watch Codex CLI sessions
watch_codex_cli() {
    local source_dir="$CODEX_CLI_SOURCE"
    local output_dir="$OBSIDIAN_VAULT_PATH/$AI_SESSION_FOLDER/$CODEX_CLI_FOLDER"
    local state_file="$SCRIPT_DIR/state/processed_codex_cli"

    [[ -d "$source_dir" ]] || return

    mkdir -p "$output_dir"
    touch "$state_file"

    # Codex CLI uses YYYY/MM/DD directory structure
    find "$source_dir" -name "*.jsonl" -type f -mmin -"$RECENT_MINUTES" 2>/dev/null | while read -r session_file; do
        process_codex_cli_session "$session_file" "$state_file" "$output_dir"
    done
}

# Cleanup old logs
cleanup_logs() {
    if [[ -f "$LOG_FILE" ]]; then
        local log_size
        log_size=$(wc -c < "$LOG_FILE" | tr -d ' ')
        # Rotate if log exceeds 10MB
        if [[ "$log_size" -gt 10485760 ]]; then
            mv "$LOG_FILE" "$LOG_FILE.old"
            log "Log rotated"
        fi
    fi
}

# Main loop
log "Starting AI Session Archiver"
log "Obsidian Vault: $OBSIDIAN_VAULT_PATH"
log "Poll interval: ${POLL_INTERVAL}s"

while true; do
    watch_claude_code
    watch_codex_cli

    # Periodic cleanup
    cleanup_logs

    sleep "$POLL_INTERVAL"
done
