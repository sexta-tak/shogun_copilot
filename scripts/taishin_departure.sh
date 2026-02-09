#!/usr/bin/env bash
# taishin_departure.sh - 退陣スクリプト（全システム停止）
# Usage: bash scripts/taishin_departure.sh

set -euo pipefail

echo "=== 退陣準備開始 ==="

# Stop agent watchdog
if [ -f /tmp/agent_watchdog.pid ]; then
  kill "$(cat /tmp/agent_watchdog.pid)" 2>/dev/null || true
  rm -f /tmp/agent_watchdog.pid
  echo "Agent watchdog stopped"
fi

# tmuxセッション停止
if tmux has-session -t multiagent 2>/dev/null; then
  tmux kill-session -t multiagent
  echo "tmuxセッション停止完了"
else
  echo "tmuxセッションは存在しません"
fi

echo "=== 退陣完了 ==="
