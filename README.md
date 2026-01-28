# ai-session-archiver

Automatically archive AI CLI session logs to your Obsidian vault as Markdown files.

## Overview

This tool monitors session logs from AI CLI tools and converts them to readable Markdown files in your Obsidian vault. It runs in the background, watching for new sessions and incrementally processing them.

### Supported Services

- **Claude Code** - Anthropic's CLI tool for Claude
- **Codex CLI** - OpenAI's CLI tool

## Features

- **Real-time monitoring** - Watches for new sessions every 5 seconds
- **Incremental processing** - Only processes new messages, not entire files
- **Session metadata** - Captures project name, git branch, timestamps
- **Clean Markdown output** - Formatted for easy reading in Obsidian
- **Log rotation** - Automatic log management

## Requirements

- macOS or Linux
- bash 4.0+
- [jq](https://stedolan.github.io/jq/) (JSON processor)
- Obsidian vault

## Installation

### 1. Clone the repository

```bash
git clone git@github.com:swata-asuene/ai-session-archiver.git ~/.ai-obsidian
```

### 2. Install jq

```bash
# macOS
brew install jq

# Ubuntu/Debian
sudo apt-get install jq

# Arch Linux
sudo pacman -S jq
```

### 3. Configure your Obsidian vault path

Edit `~/.ai-obsidian/config.sh` and set your Obsidian vault path:

```bash
OBSIDIAN_VAULT_PATH="/path/to/your/Obsidian Vault"
```

### 4. Start the watcher

```bash
~/.ai-obsidian/unified-watcher.sh &
```

## Configuration

All settings are in `config.sh`:

| Setting | Default | Description |
|---------|---------|-------------|
| `OBSIDIAN_VAULT_PATH` | (required) | Path to your Obsidian vault |
| `AI_SESSION_FOLDER` | `AI-session` | Folder name inside vault |
| `CLAUDE_CODE_SOURCE` | `~/.claude/projects` | Claude Code session location |
| `CODEX_CLI_SOURCE` | `~/.codex/sessions` | Codex CLI session location |
| `POLL_INTERVAL` | `5` | Seconds between checks |
| `RECENT_MINUTES` | `10` | Process files modified within this window |

## Usage

### Manual Start

```bash
# Start in background
~/.ai-obsidian/unified-watcher.sh &

# Check logs
tail -f ~/.ai-obsidian/logs/watch.log
```

### Stop the Watcher

```bash
pkill -f unified-watcher.sh
```

## Auto-start (macOS launchd)

To start the watcher automatically on login:

### 1. Create the plist file

Create `~/Library/LaunchAgents/com.ai-session-archiver.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.ai-session-archiver</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>-c</string>
        <string>$HOME/.ai-obsidian/unified-watcher.sh</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>/tmp/ai-session-archiver.stdout.log</string>
    <key>StandardErrorPath</key>
    <string>/tmp/ai-session-archiver.stderr.log</string>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>/usr/local/bin:/usr/bin:/bin:/opt/homebrew/bin</string>
    </dict>
</dict>
</plist>
```

**Note:** Replace `$HOME` with your actual home directory path (e.g., `/Users/yourname`).

### 2. Load the service

```bash
launchctl load ~/Library/LaunchAgents/com.ai-session-archiver.plist
```

### 3. Manage the service

```bash
# Start
launchctl start com.ai-session-archiver

# Stop
launchctl stop com.ai-session-archiver

# Unload (disable auto-start)
launchctl unload ~/Library/LaunchAgents/com.ai-session-archiver.plist

# Check status
launchctl list | grep ai-session-archiver
```

## Output Format

### Directory Structure

```
Obsidian Vault/
└── AI-session/
    ├── Claude-Code/
    │   ├── project-name_2024-01-15_14-30.md
    │   └── another-project_2024-01-15_16-45.md
    └── Codex-CLI/
        └── my-project_2024-01-15_10-00.md
```

### Markdown File Format

```markdown
# project-name - 2024-01-15 14:30:00

## Session Info
- **Project**: project-name
- **Branch**: feature/my-feature
- **Session ID**: abc123-def456
- **Start Time**: 2024-01-15 14:30:00

---

## Conversation

### User (14:30:15)

What does this function do?

### Assistant (14:30:25)

This function handles...
```

## Troubleshooting

### jq not found

```
Error: jq is required but not installed.
Install with: brew install jq
```

Install jq using the command shown for your platform (see Requirements).

### Permission errors

Ensure the watcher script is executable:

```bash
chmod +x ~/.ai-obsidian/unified-watcher.sh
chmod +x ~/.ai-obsidian/converters/*.sh
```

### Logs location

Check the log file for errors:

```bash
tail -100 ~/.ai-obsidian/logs/watch.log
```

### Sessions not being processed

1. Check if source directories exist:
   ```bash
   ls -la ~/.claude/projects
   ls -la ~/.codex/sessions
   ```

2. Verify Obsidian vault path is correct in `config.sh`

3. Check if output directories were created:
   ```bash
   ls -la "/path/to/Obsidian Vault/AI-session/"
   ```

### launchd not starting

1. Check for errors in launchd logs:
   ```bash
   cat /tmp/ai-session-archiver.stderr.log
   ```

2. Verify the plist file has correct permissions:
   ```bash
   chmod 644 ~/Library/LaunchAgents/com.ai-session-archiver.plist
   ```

3. Make sure PATH includes jq location in the plist

## License

MIT License
