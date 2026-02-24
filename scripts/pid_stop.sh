#!/usr/bin/env bash
# pid_stop.sh <name>
# .pids/<name>.pid に記録されたPIDのプロセスを停止する。
#
# 使用例:
#   bash scripts/pid_stop.sh gui
#   bash scripts/pid_stop.sh test_server
#
# PIDファイルが存在しない場合、またはプロセスが既に停止済みの場合は何もしない。

set -euo pipefail

NAME="${1:?Usage: pid_stop.sh <name>}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PIDS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)/.pids"
PID_FILE="$PIDS_DIR/${NAME}.pid"

if [[ ! -f "$PID_FILE" ]]; then
    echo "[pid_stop] No PID file for '${NAME}' (${PID_FILE}). Nothing to do."
    exit 0
fi

PID="$(cat "$PID_FILE")"
if [[ -z "$PID" ]]; then
    echo "[pid_stop] PID file empty for '${NAME}'. Removing."
    rm -f "$PID_FILE"
    exit 0
fi

if kill -0 "$PID" 2>/dev/null; then
    echo "[pid_stop] Stopping '${NAME}' (PID ${PID})..."
    kill "$PID"
    # 最大5秒待機して確実に停止
    for i in {1..10}; do
        sleep 0.5
        if ! kill -0 "$PID" 2>/dev/null; then
            echo "[pid_stop] Process ${PID} stopped."
            break
        fi
    done
    # それでも停止しない場合は SIGKILL
    if kill -0 "$PID" 2>/dev/null; then
        echo "[pid_stop] Process ${PID} did not stop, sending SIGKILL..."
        kill -9 "$PID" 2>/dev/null || true
    fi
else
    echo "[pid_stop] Process ${PID} for '${NAME}' is already stopped."
fi

rm -f "$PID_FILE"
echo "[pid_stop] PID file removed: ${PID_FILE}"
