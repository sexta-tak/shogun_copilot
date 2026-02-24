#!/usr/bin/env bash
# pid_stop_all.sh
# .pids/ 配下の全PIDファイルのプロセスを停止する。
#
# 使用例:
#   bash scripts/pid_stop_all.sh
#
# テスト終了後やクリーンアップ時に全バックグラウンドプロセスを停止する。

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PIDS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)/.pids"

if [[ ! -d "$PIDS_DIR" ]]; then
    echo "[pid_stop_all] No .pids directory found. Nothing to do."
    exit 0
fi

PID_FILES=("$PIDS_DIR"/*.pid)
if [[ ${#PID_FILES[@]} -eq 0 ]] || [[ ! -f "${PID_FILES[0]}" ]]; then
    echo "[pid_stop_all] No PID files found in ${PIDS_DIR}. Nothing to do."
    exit 0
fi

for PID_FILE in "$PIDS_DIR"/*.pid; do
    [[ -f "$PID_FILE" ]] || continue
    NAME="$(basename "$PID_FILE" .pid)"
    echo "[pid_stop_all] Stopping '${NAME}'..."
    bash "$SCRIPT_DIR/pid_stop.sh" "$NAME" || true
done

echo "[pid_stop_all] Done."
