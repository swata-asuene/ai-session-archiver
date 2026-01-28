#!/bin/bash
# Claude Code JSONL → Markdown Converter
# Extracted from original watch-and-save.sh

# Extract project name from hashed path
extract_project_name() {
    local path="$1"
    echo "$path" | sed 's/.*-Users-[^-]*-[^-]*-//' | sed 's/-$//'
}

# Process Claude Code session file
process_claude_code_session() {
    local session_file="$1"
    local state_file="$2"
    local output_dir="$3"

    local session_id
    session_id=$(basename "$session_file" .jsonl)

    # Check processed line count
    local last_line_count
    last_line_count=$(grep "^$session_id:" "$state_file" 2>/dev/null | cut -d: -f2 || echo "0")

    local current_line_count
    current_line_count=$(wc -l < "$session_file" | tr -d ' ')

    if [[ "$current_line_count" -le "$last_line_count" ]]; then
        return  # No new messages
    fi

    # Get project info
    local project_dir
    project_dir=$(dirname "$session_file")
    local project_hash
    project_hash=$(basename "$project_dir")
    local project_name
    project_name=$(extract_project_name "$project_hash")

    # Get metadata from first user message
    local first_user_msg
    first_user_msg=$(head -10 "$session_file" | jq -s 'map(select(.type == "user" and (.message.content | type == "string"))) | .[0]' 2>/dev/null)

    local git_branch
    git_branch=$(echo "$first_user_msg" | jq -r '.gitBranch // "unknown"' 2>/dev/null)

    local start_timestamp
    start_timestamp=$(echo "$first_user_msg" | jq -r '.timestamp // ""' 2>/dev/null)

    # Generate output filename
    local date_part
    date_part=$(echo "$start_timestamp" | cut -c1-10)
    local time_part
    time_part=$(echo "$start_timestamp" | cut -c12-16 | tr ':' '-')
    local output_file="$output_dir/${project_name}_${date_part}_${time_part:-$(date +%H-%M)}.md"

    # Create header for new file
    if [[ ! -f "$output_file" ]]; then
        {
            echo "# $project_name - $(convert_timestamp "$start_timestamp")"
            echo ""
            echo "## セッション情報"
            echo "- **プロジェクト**: $project_name"
            echo "- **ブランチ**: $git_branch"
            echo "- **セッションID**: $session_id"
            echo "- **開始時刻**: $(convert_timestamp "$start_timestamp")"
            echo ""
            echo "---"
            echo ""
            echo "## 会話"
            echo ""
        } > "$output_file"
        last_line_count=0
    fi

    # Process new messages
    tail -n +"$((last_line_count + 1))" "$session_file" | while IFS= read -r line; do
        local msg_type
        msg_type=$(echo "$line" | jq -r '.type' 2>/dev/null)

        local timestamp
        timestamp=$(echo "$line" | jq -r '.timestamp // ""' 2>/dev/null)
        local time_str
        time_str=$(extract_time "$timestamp")

        case "$msg_type" in
            "user")
                local content
                content=$(echo "$line" | jq -r '.message.content' 2>/dev/null)

                # Only process string content (exclude tool_result)
                if [[ "$content" != "null" && "$content" != "" && ! "$content" =~ ^\[ ]]; then
                    content=$(remove_system_reminders "$content")
                    if [[ -n "$content" && "$content" != "null" ]]; then
                        {
                            echo "### User ($time_str)"
                            echo ""
                            echo "$content"
                            echo ""
                        } >> "$output_file"
                    fi
                fi
                ;;
            "assistant")
                local text_content
                text_content=$(echo "$line" | jq -r '[.message.content[] | select(.type == "text") | .text] | join("\n\n")' 2>/dev/null)

                if [[ -n "$text_content" && "$text_content" != "null" ]]; then
                    text_content=$(remove_system_reminders "$text_content")
                    if [[ -n "$text_content" ]]; then
                        {
                            echo "### Assistant ($time_str)"
                            echo ""
                            echo "$text_content"
                            echo ""
                        } >> "$output_file"
                    fi
                fi
                ;;
        esac
    done

    # Update processed line count
    grep -v "^$session_id:" "$state_file" > "$state_file.tmp" 2>/dev/null || true
    echo "$session_id:$current_line_count" >> "$state_file.tmp"
    mv "$state_file.tmp" "$state_file"

    log "Processed Claude Code session $session_id (lines: $last_line_count -> $current_line_count)"
}
