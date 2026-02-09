#!/usr/bin/env bash
# shutsujin_departure.sh - 出陣スクリプト（全システム起動）
# Usage: bash scripts/shutsujin_departure.sh

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"

echo "=== 出陣準備開始 ==="

# tmuxセッション起動
if ! tmux has-session -t multiagent 2>/dev/null; then
  echo "tmuxセッション作成中..."
  tmux new-session -d -s multiagent -n main

  # ペイン分割（8足軽 + 1家老 + 1将軍）
  for i in {1..9}; do
    tmux split-window -t multiagent:0
    tmux select-layout -t multiagent:0 tiled
  done

  echo "tmuxセッション作成完了"
else
  echo "tmuxセッションは既に存在"
fi

# Start agent watchdog (background)
bash scripts/agent_watchdog.sh &
echo "Agent watchdog started (PID: $!)"

echo "=== 出陣完了 ==="
echo "tmuxセッション接続: tmux attach -t multiagent"
