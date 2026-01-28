#!/bin/bash
# Codex CLI JSONL → Markdown Converter

# Process Codex CLI session file
process_codex_cli_session() {
    local session_file="$1"
    local state_file="$2"
    local output_dir="$3"

    local session_id
    session_id=$(basename "$session_file" .jsonl | sed 's/rollout-//')

    # Check processed line count
    local last_line_count
    last_line_count=$(grep "^$session_id:" "$state_file" 2>/dev/null | cut -d: -f2 || echo "0")

    local current_line_count
    current_line_count=$(wc -l < "$session_file" | tr -d ' ')

    if [[ "$current_line_count" -le "$last_line_count" ]]; then
        return  # No new messages
    fi

    # Get session metadata from first line
    local meta
    meta=$(head -1 "$session_file" | jq -r 'select(.type == "session_meta") | .payload' 2>/dev/null)

    if [[ -z "$meta" || "$meta" == "null" ]]; then
        return  # Not a valid session file
    fi

    local cwd model start_timestamp git_branch
    cwd=$(echo "$meta" | jq -r '.cwd // "unknown"')
    model=$(echo "$meta" | jq -r '.model // "gpt-4"')
    start_timestamp=$(echo "$meta" | jq -r '.timestamp // ""')
    git_branch=$(echo "$meta" | jq -r '.git.branch // "unknown"')

    # Extract project name from cwd
    local project_name
    project_name=$(basename "$cwd")

    # Generate output filename
    local date_part time_part
    date_part=$(echo "$start_timestamp" | cut -c1-10)
    time_part=$(echo "$start_timestamp" | cut -c12-16 | tr ':' '-')
    local output_file="$output_dir/${project_name}_${date_part}_${time_part:-$(date +%H-%M)}.md"

    # Create header for new file
    if [[ ! -f "$output_file" ]]; then
        {
            echo "# $project_name - $(convert_timestamp "$start_timestamp")"
            echo ""
            echo "## セッション情報"
            echo "- **プロジェクト**: $project_name"
            echo "- **モデル**: $model"
            echo "- **ブランチ**: $git_branch"
            echo "- **作業ディレクトリ**: $cwd"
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
            "event_msg")
                # Check if it's a user message
                local event_type
                event_type=$(echo "$line" | jq -r '.payload.type' 2>/dev/null)

                if [[ "$event_type" == "user_message" ]]; then
                    local message
                    message=$(echo "$line" | jq -r '.payload.message // ""' 2>/dev/null)

                    if [[ -n "$message" && "$message" != "null" ]]; then
                        {
                            echo "### User ($time_str)"
                            echo ""
                            echo "$message"
                            echo ""
                        } >> "$output_file"
                    fi
                fi
                ;;
            "response_item")
                # Check if it's an assistant response
                local role
                role=$(echo "$line" | jq -r '.payload.role' 2>/dev/null)

                if [[ "$role" == "assistant" ]]; then
                    # Extract text from content array (output_text type)
                    local text_content
                    text_content=$(echo "$line" | jq -r '[.payload.content[] | select(.type == "output_text") | .text] | join("\n\n")' 2>/dev/null)

                    if [[ -n "$text_content" && "$text_content" != "null" ]]; then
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

    log "Processed Codex CLI session $session_id (lines: $last_line_count -> $current_line_count)"
}
