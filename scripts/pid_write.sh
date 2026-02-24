#!/usr/bin/env bash
# pid_write.sh <name> <pid>
# .pids/<name>.pid にPIDを記録する汎用PID管理スクリプト。
#
# 使用例:
#   bash scripts/pid_write.sh gui 12345
#   bash scripts/pid_write.sh test_server $!
#
# .pids/ ディレクトリは自動作成される。

set -euo pipefail

NAME="${1:?Usage: pid_write.sh <name> <pid>}"
PID="${2:?Usage: pid_write.sh <name> <pid>}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PIDS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)/.pids"

mkdir -p "$PIDS_DIR"
echo "$PID" > "$PIDS_DIR/${NAME}.pid"
echo "[pid_write] Registered PID ${PID} as '${NAME}' → ${PIDS_DIR}/${NAME}.pid"
