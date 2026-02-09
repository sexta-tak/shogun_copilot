# Copilot CLI + devcontainer セットアップガイド
# Copilot CLI + devcontainer Setup Guide

本ドキュメントでは、別PCのdevcontainer環境でGitHub Copilot CLIを使った将軍システムを構築する手順を説明します。

This document describes how to set up the Shogun system using GitHub Copilot CLI in a devcontainer environment on a different PC.

---

## 1. 前提条件 / Prerequisites

### 必須 / Required
- **GitHub Copilot ライセンス**: Business または Enterprise サブスクリプション
  **GitHub Copilot License**: Business or Enterprise subscription
- **Docker Desktop**: Windows/Mac/Linux 対応
  **Docker Desktop**: Compatible with Windows/Mac/Linux
- **Visual Studio Code**: Remote Containers 拡張機能
  **Visual Studio Code**: Remote Containers extension

### 推奨 / Recommended
- RAM: 8GB 以上（同時実行エージェント数に応じて調整）
  RAM: 8GB or more (adjust based on concurrent agent count)
- ストレージ: 20GB 以上の空き容量
  Storage: 20GB or more free space

---

## 2. devcontainer 起動手順 / devcontainer Startup

### 2.1 リポジトリのクローン / Clone Repository
```bash
git clone git@github.com:your-org/multi-agent-shogun.git
cd multi-agent-shogun
```

### 2.2 devcontainer での起動 / Launch in devcontainer
1. VS Codeでプロジェクトフォルダを開く
   Open the project folder in VS Code
2. コマンドパレット（Ctrl+Shift+P / Cmd+Shift+P）を開く
   Open Command Palette (Ctrl+Shift+P / Cmd+Shift+P)
3. **"Dev Containers: Reopen in Container"** を選択
   Select **"Dev Containers: Reopen in Container"**
4. 初回起動時は Docker イメージのビルドと `.devcontainer/post-create.sh` の実行に数分かかります
   First startup takes a few minutes for Docker image build and `.devcontainer/post-create.sh` execution

---

## 3. GitHub 認証手順 / GitHub Authentication

devcontainer 起動後、以下を実行:
After devcontainer startup, run:

### 3.1 GitHub CLI 認証 / GitHub CLI Auth
```bash
gh auth login
```
- ブラウザベース認証を選択
  Choose browser-based authentication
- GitHub アカウントでログイン
  Log in with your GitHub account

### 3.2 Copilot CLI 認証 / Copilot CLI Auth
```bash
copilot
```
初回起動時に `/login` コマンドが表示されたら実行し、画面の指示に従う。
On first launch, if `/login` command is shown, execute it and follow on-screen instructions.

---

## 4. 将軍システム起動手順 / Shogun System Startup

### 4.1 設定ファイルのコピー / Copy Configuration File
```bash
cp config/settings.yaml.copilot-example config/settings.yaml
```

### 4.2 tmux セッション起動 / Start tmux Sessions
```bash
# 手動起動（Copilot版 shutsujin_departure.sh が未実装の場合）
# Manual startup (if Copilot version of shutsujin_departure.sh is not implemented)

# 将軍セッション / Shogun session
tmux new-session -d -s shogun "copilot --yolo"

# 家老+足軽セッション / Karo + Ashigaru session
tmux new-session -d -s multiagent
tmux send-keys -t multiagent:0.0 "copilot --yolo" Enter  # 家老 / Karo
tmux split-window -t multiagent:0 -h
tmux send-keys -t multiagent:0.1 "copilot --yolo" Enter  # 足軽1 / Ashigaru1
tmux split-window -t multiagent:0 -h
tmux send-keys -t multiagent:0.2 "copilot --yolo" Enter  # 足軽2 / Ashigaru2

# アタッチ / Attach
tmux attach -t shogun
```

### 4.3 エージェントIDの設定 / Set Agent IDs
各tmuxペインに以下を実行（将軍が担当）:
Execute the following in each tmux pane (handled by Shogun):
```bash
tmux set-option -t <session>:<pane> @agent_id <agent_name>
```
例 / Example:
```bash
tmux set-option -t shogun:0.0 @agent_id shogun
tmux set-option -t multiagent:0.0 @agent_id karo
tmux set-option -t multiagent:0.1 @agent_id ashigaru1
```

---

## 5. 既知の制約と回避策 / Known Limitations and Workarounds

| 制約 / Limitation | Claude Code | Copilot CLI | 回避策 / Workaround |
|-------------------|-------------|-------------|---------------------|
| **/clear コマンド** / **/clear command** | ✅ Available | ❌ None | `/compact` または Ctrl+C + 再起動 / or Ctrl+C + restart |
| **Memory MCP** | ✅ Persistent | ❌ No equivalent | ファイルベース代替: `memory/global_context.md` / File-based alternative |
| **リクエスト制限** / **Request limits** | Unlimited (API) | Premium req limits | エージェント数3-4推奨 / Recommend 3-4 agents |
| **tmux capture-pane** | ✅ Works | ⚠️ Alt-screen interferes | YAML status transitions のみ依存 / Rely on YAML only |
| **非対話モード** / **Non-interactive** | ✅ `claude -p` | ⚠️ Undocumented | 対話型TUIのみ / Interactive TUI only |
| **プロンプト検出** / **Prompt detection** | ✅ `❯` pattern | ❌ Unknown format | ビジー検出は困難 / Busy detection challenging |

### 5.1 コンテキストリセット / Context Reset
- Claude Codeの `/clear` に相当するコマンドは存在しない
  No equivalent to Claude Code's `/clear` command exists
- 代替方法:
  Alternative methods:
  1. `/compact` — 手動コンパクション（コンテキストは保持）
     Manual compaction (context preserved)
  2. Ctrl+C → `copilot --yolo` — 完全リセット
     Complete reset

### 5.2 Memory MCP の代替 / Memory MCP Alternative
- Copilot CLIには永続化知識グラフがない
  Copilot CLI has no persistent knowledge graph
- 代替: `memory/global_context.md` にプロジェクト情報を記録し、`@memory/global_context.md` で毎回読み込む
  Alternative: Record project info in `memory/global_context.md` and load with `@memory/global_context.md` each time

### 5.3 同時実行エージェント数 / Concurrent Agent Count
- Copilot CLIにはリクエスト制限がある（Premiumユーザーでも上限あり）
  Copilot CLI has request limits (even for Premium users)
- 推奨: 3-4エージェント（Claude Codeの8並列より少なめ）
  Recommended: 3-4 agents (fewer than Claude Code's 8 parallel)

### 5.4 tmux連携の制約 / tmux Integration Limitations
検証結果（`tests/verify_copilot_tmux.sh`）に基づく注意事項:
Notes based on verification results (`tests/verify_copilot_tmux.sh`):

- **send-keys**: TUIモード（alt-screen buffer）のため、テキスト送信が画面に反映されない可能性
  Text input may not appear on screen due to TUI mode (alt-screen buffer)
- **capture-pane**: alt-screen bufferが干渉し、出力取得が困難
  Output retrieval difficult due to alt-screen buffer interference
- **プロンプト形式**: 未文書化（`❯` ではない）
  Prompt format undocumented (not `❯`)

**推奨アプローチ / Recommended Approach**:
1. `inbox_write.sh` によるファイルベース通信（tmux非依存）
   File-based communication via `inbox_write.sh` (tmux-independent)
2. YAML status transitions（`assigned` → `in_progress` → `done`）のみ信頼
   Trust only YAML status transitions
3. 自動 `/clear` 送信は避け、手動 `/compact` を推奨
   Avoid automated `/clear` delivery, recommend manual `/compact`

---

## 6. トラブルシューティング / Troubleshooting

### 6.1 Copilot CLI が起動しない / Copilot CLI doesn't start
```bash
# インストール確認 / Verify installation
command -v copilot

# 再インストール / Reinstall
npm install -g @github/copilot

# 認証確認 / Verify authentication
gh auth status
```

### 6.2 tmux send-keys が反応しない / tmux send-keys not responding
- Copilot CLIはTUIモードで動作するため、send-keysの効果が見えない可能性
  Copilot CLI runs in TUI mode, so send-keys effects may not be visible
- 回避策: YAML status transitionsで進捗確認
  Workaround: Check progress via YAML status transitions

### 6.3 エージェントが応答しない / Agent not responding
```bash
# プロセス確認 / Check process
ps aux | grep copilot

# セッション確認 / Check session
tmux list-sessions
tmux list-panes -a -F "#{session_name}:#{window_index}.#{pane_index} #{@agent_id}"

# 強制終了 / Force quit
tmux kill-session -t <session_name>
```

### 6.4 inotify-tools が動作しない / inotify-tools not working
```bash
# インストール確認 / Verify installation
command -v inotifywait

# 手動起動 / Manual start
bash scripts/inbox_watcher.sh
```

---

## 7. Claude Code 環境との違い一覧表 / Differences from Claude Code Environment

| 機能 / Feature | Claude Code | Copilot CLI | 影響 / Impact |
|----------------|-------------|-------------|---------------|
| **tmux 統合** / **tmux integration** | ✅ Battle-tested | ⚠️ Untested (TUI mode) | 自動化が困難 / Automation difficult |
| **非対話モード** / **Non-interactive** | ✅ `claude -p` | ❌ Unconfirmed | パイプ処理不可 / Piping not possible |
| **/clear リセット** / **/clear reset** | ✅ Available | ❌ None (use `/compact` or restart) | 復旧手順が異なる / Recovery differs |
| **Memory MCP** | ✅ Persistent graph | ❌ No equivalent | ファイルベース代替 / File-based alternative |
| **コストモデル** / **Cost model** | API token-based | Subscription (with req limits) | 並列度制約 / Parallelism constrained |
| **8エージェント並列** / **8-agent parallel** | ✅ Proven | ❌ Req limits prohibitive | 3-4エージェント推奨 / 3-4 agents recommended |
| **専用ファイルツール** / **Dedicated file tools** | ✅ Read/Write/Edit/Glob/Grep | General file tools | 承認プロンプト増 / More approval prompts |
| **Web検索** / **Web search** | ✅ WebSearch + WebFetch | `web_fetch` only | 機能制限あり / Limited functionality |
| **Task委譲** / **Task delegation** | Task tool (local subagents) | `/delegate` (remote) | ローカル並列化不可 / No local parallelism |
| **カスタム指示書** / **Custom instructions** | `CLAUDE.md` | `AGENTS.md` + `.github/copilot-instructions.md` | 複数ファイル結合 / Multiple files combined |

---

## 8. 検証スクリプト実行 / Run Verification Script

セットアップ完了後、以下を実行して tmux 連携を検証:
After setup, run the following to verify tmux integration:

```bash
bash tests/verify_copilot_tmux.sh
```

出力例 / Sample output:
```
==========================================
Copilot CLI + tmux Integration Test
==========================================

✓ PASS: Copilot CLI found (version: 1.2.3)
✓ PASS: Copilot CLI started in tmux session
✗ FAIL: send-keys failed to deliver text
  → Workaround: Copilot CLI may use alt-screen buffer (TUI mode)
...
==========================================
Test Summary
==========================================
PASS: 5
FAIL: 3
```

FAILが出た場合は「既知の制約と回避策」セクションを参照。
If FAILs appear, refer to "Known Limitations and Workarounds" section.

---

## 参考資料 / References

- [GitHub Copilot CLI Documentation](https://docs.github.com/en/copilot/how-tos/use-copilot-agents/use-copilot-cli)
- [GitHub Copilot CLI Repository](https://github.com/github/copilot-cli)
- [Enhanced Agents Changelog (2026-01-14)](https://github.blog/changelog/2026-01-14-github-copilot-cli-enhanced-agents-context-management-and-new-ways-to-install/)
- [Plan Mode Changelog (2026-01-21)](https://github.blog/changelog/2026-01-21-github-copilot-cli-plan-before-you-build-steer-as-you-go/)
- [Multi-CLI Integration Design](../reports/design_multi_cli_support.md)
- [Copilot Tools Reference](../instructions/cli_specific/copilot_tools.md)

---

*最終更新: 2026-02-09*
*Last updated: 2026-02-09*
