#!/usr/bin/env bash
# agent_watchdog.sh - Agent auto-recovery watchdog
# Usage: bash scripts/agent_watchdog.sh &
# Stop:  kill $(cat /tmp/agent_watchdog.pid)

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"

# 設定読み込み（config/settings.yaml からyqで読む、なければデフォルト値）
CHECK_INTERVAL=${WATCHDOG_CHECK_INTERVAL:-60}
STALE_THRESHOLD=${WATCHDOG_STALE_THRESHOLD:-300}
RECOVERY_COOLDOWN=${WATCHDOG_RECOVERY_COOLDOWN:-300}
MAX_RECOVERIES_PER_HOUR=${WATCHDOG_MAX_RECOVERIES:-6}
LOG_FILE="${BASE_DIR}/queue/watchdog_log.yaml"
PID_FILE="/tmp/agent_watchdog.pid"

# PIDファイル書き込み
echo $$ > "$PID_FILE"
trap "rm -f $PID_FILE" EXIT

# 最後の復旧時刻を記録する連想配列
declare -A LAST_RECOVERY

# ログファイル初期化（存在しない場合）
if [ ! -f "$LOG_FILE" ]; then
  echo "# Agent watchdog recovery log" > "$LOG_FILE"
  echo "recoveries: []" >> "$LOG_FILE"
fi

echo "$(date -Iseconds) Agent watchdog started (PID: $$)" >&2

# メインループ
while true; do
  for N in 1 2 3 4 5 6 7 8; do
    TASK_FILE="${BASE_DIR}/queue/tasks/ashigaru${N}.yaml"
    [ -f "$TASK_FILE" ] || continue

    # status: in_progress チェック
    grep -q "status: in_progress" "$TASK_FILE" 2>/dev/null || continue

    # ファイル更新時刻チェック
    FILE_MTIME=$(stat -c %Y "$TASK_FILE" 2>/dev/null || echo 0)
    NOW=$(date +%s)
    ELAPSED=$((NOW - FILE_MTIME))
    [ "$ELAPSED" -lt "$STALE_THRESHOLD" ] && continue

    # クールダウンチェック
    LAST="${LAST_RECOVERY[$N]:-0}"
    [ $((NOW - LAST)) -lt "$RECOVERY_COOLDOWN" ] && continue

    # ペイン出力確認
    PANE_OUTPUT=$(tmux capture-pane -t "multiagent:0.${N}" -p 2>/dev/null | tail -5 || echo "")
    if echo "$PANE_OUTPUT" | grep -qiE "rate.limit|too.many.requests|429|quota|limit.reached"; then
      REASON="rate_limit_detected"
    elif echo "$PANE_OUTPUT" | tail -1 | grep -qE '^[[:space:]]*❯[[:space:]]*$'; then
      REASON="idle_prompt_only"
    else
      continue  # 判定不能→スキップ
    fi

    # 復旧実行
    echo "$(date -Iseconds) Recovering ashigaru${N} (reason: ${REASON})" >&2
    tmux send-keys -t "multiagent:0.${N}" "/clear" Enter
    sleep 5
    tmux send-keys -t "multiagent:0.${N}" "タスクYAMLを読んで作業再開せよ。" Enter
    LAST_RECOVERY[$N]=$NOW

    # ログ記録
    cat >> "$LOG_FILE" << EOF
- timestamp: "$(date -Iseconds)"
  agent: "ashigaru${N}"
  reason: "${REASON}"
  action: "clear_and_restart"
  elapsed_sec: ${ELAPSED}
EOF
  done
  sleep "$CHECK_INTERVAL"
done
