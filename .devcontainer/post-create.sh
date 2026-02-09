#!/usr/bin/env bash
# post-create.sh — devcontainer作成後の自動セットアップ

set -euo pipefail

echo "=== Multi-Agent Shogun Copilot CLI Setup ==="

# 1. 基本ツールのインストール
echo "[1/5] Installing tmux and inotify-tools..."
sudo apt-get update -qq
sudo apt-get install -y tmux inotify-tools

# 2. Copilot CLI のインストール（2026年2月最新版）
echo "[2/5] Installing GitHub Copilot CLI..."
if command -v npm &>/dev/null; then
    npm install -g @github/copilot
    echo "✓ Copilot CLI installed via npm"
else
    echo "⚠ npm not found, skipping Copilot CLI installation"
fi

# 3. Python YAML操作用パッケージ
echo "[3/5] Installing Python dependencies..."
pip install --upgrade pip
pip install pyyaml

# 4. スクリプト実行権限の付与
echo "[4/5] Setting execute permissions for scripts..."
chmod +x scripts/*.sh 2>/dev/null || echo "⚠ No scripts found (scripts/ may not exist yet)"

# 5. GitHub認証の案内
echo "[5/5] Setup complete!"
echo ""
echo "=========================================="
echo "NEXT STEPS:"
echo "1. Authenticate with GitHub CLI:"
echo "   $ gh auth login"
echo ""
echo "2. Launch Copilot CLI:"
echo "   $ copilot"
echo ""
echo "3. Authenticate Copilot (on first launch):"
echo "   Use /login command in Copilot CLI"
echo ""
echo "4. Verify installation:"
echo "   $ bash tests/verify_copilot_tmux.sh"
echo "=========================================="
