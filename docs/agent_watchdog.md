# Agent Watchdog - エージェント自動復旧機構

## 概要 (Overview)

`agent_watchdog.sh` is an automated recovery system that monitors ashigaru (foot soldier) agents and automatically restarts them when they become unresponsive due to API rate limits or other stall conditions.

エージェント（足軽）がAPIレート制限等で停止した際に自動検知・復旧を行うwatchdogスクリプト。

---

## 目的 (Purpose)

Claude Code APIのレート制限により足軽が停止した場合、タスクYAMLが `status: in_progress` のまま更新が止まる。これを検知し、`/clear` コマンドで自動復旧する。

When a foot soldier agent is halted by Claude Code API rate limits, its task YAML remains in `status: in_progress` with no updates. This watchdog detects such stalls and automatically recovers the agent using the `/clear` command.

---

## 検知ロジック (Detection Logic)

### 1. タスクファイル監視 (Task File Monitoring)

- `queue/tasks/ashigaru{1..8}.yaml` を60秒間隔で巡回
- `status: in_progress` のファイルを抽出

Patrols `queue/tasks/ashigaru{1..8}.yaml` every 60 seconds and extracts files with `status: in_progress`.

### 2. 更新時刻チェック (Staleness Check)

- ファイルの最終更新時刻（`stat -c %Y`）と現在時刻を比較
- 差が `STALE_THRESHOLD_SEC`（デフォルト300秒=5分）以上 → 停止疑い

Compares file's last modified time (`stat -c %Y`) with current time. If the difference exceeds `STALE_THRESHOLD_SEC` (default: 300 seconds = 5 minutes), the agent is considered stalled.

### 3. ペイン出力確認 (Pane Output Verification)

`tmux capture-pane` で該当ペインの出力を確認:

Verifies the pane output using `tmux capture-pane`:

- **Rate limit detection**: `"rate limit"`, `"too many requests"`, `"429"`, `"quota"`, `"limit reached"`
- **Idle prompt detection**: 最終行が `❯` のみ（無応答状態）

Detects rate limit errors or idle prompts (last line is only `❯`).

### 4. 判定結果 (Determination)

- いずれか該当 → 停止確定 → 復旧アクション
- 該当なし → スキップ

If either condition matches, the agent is confirmed stalled and recovery action is triggered. Otherwise, skipped.

---

## 復旧フロー (Recovery Flow)

```bash
1. tmux send-keys -t multiagent:0.{N} "/clear" Enter
2. sleep 5  # /clear処理待ち (wait for /clear processing)
3. tmux send-keys -t multiagent:0.{N} "タスクYAMLを読んで作業再開せよ。" Enter
4. queue/watchdog_log.yaml にログ記録 (log to watchdog_log.yaml)
```

### クールダウン (Cooldown)

同一エージェントへの連続復旧は `RECOVERY_COOLDOWN_SEC`（デフォルト300秒）間隔で実施。

Recovery attempts for the same agent are spaced at least `RECOVERY_COOLDOWN_SEC` (default: 300 seconds) apart.

---

## 設定パラメータ (Configuration Parameters)

| Parameter | Default | Description | 説明 |
|-----------|---------|-------------|------|
| `CHECK_INTERVAL` | 60 | Patrol interval (seconds) | 巡回間隔（秒） |
| `STALE_THRESHOLD` | 300 | Staleness threshold (seconds) | 停止判定閾値（秒） |
| `RECOVERY_COOLDOWN` | 300 | Cooldown between recoveries (seconds) | 復旧間隔（秒） |
| `MAX_RECOVERIES_PER_HOUR` | 6 | Max recoveries per hour (not yet enforced) | 1時間あたりの最大復旧回数（未実装） |
| `LOG_FILE` | `queue/watchdog_log.yaml` | Log file path | ログファイルパス |
| `PID_FILE` | `/tmp/agent_watchdog.pid` | Process ID file | プロセスIDファイル |

### 設定方法 (Configuration Method)

環境変数で上書き可能 (Can be overridden by environment variables):

```bash
export WATCHDOG_CHECK_INTERVAL=30
export WATCHDOG_STALE_THRESHOLD=180
bash scripts/agent_watchdog.sh &
```

または `config/settings.yaml` から読み込み（今後対応予定）。

Or read from `config/settings.yaml` (future enhancement).

---

## 起動・停止方法 (Starting and Stopping)

### 自動起動 (Automatic Start)

出陣スクリプトで自動起動:

Automatically started by the deployment script:

```bash
bash scripts/shutsujin_departure.sh
```

### 手動起動 (Manual Start)

```bash
bash scripts/agent_watchdog.sh &
echo $! > /tmp/agent_watchdog.pid
```

### 停止 (Stop)

```bash
kill $(cat /tmp/agent_watchdog.pid)
```

または退陣スクリプトで自動停止:

Or automatically stopped by the withdrawal script:

```bash
bash scripts/taishin_departure.sh
```

---

## ログ形式 (Log Format)

`queue/watchdog_log.yaml`:

```yaml
- timestamp: "2026-02-10T04:15:30+09:00"
  agent: "ashigaru3"
  reason: "rate_limit_detected"
  action: "clear_and_restart"
  elapsed_sec: 320
- timestamp: "2026-02-10T04:22:15+09:00"
  agent: "ashigaru5"
  reason: "idle_prompt_only"
  action: "clear_and_restart"
  elapsed_sec: 412
```

---

## トラブルシューティング (Troubleshooting)

### Watchdogが起動しない (Watchdog won't start)

**原因 (Cause)**: bash 4+ が必要（連想配列使用のため）

**確認 (Check)**:
```bash
bash --version
```

**対処 (Solution)**: WSL2/Linuxでは通常4.x以上。古い環境ならbash更新。

---

### 復旧が実行されない (Recovery not triggered)

**原因1 (Cause 1)**: `STALE_THRESHOLD` に未到達

**確認 (Check)**:
```bash
stat -c %Y queue/tasks/ashigaru2.yaml
date +%s
# 差が300秒未満なら未到達
```

**原因2 (Cause 2)**: ペイン出力パターンが不一致

**確認 (Check)**:
```bash
tmux capture-pane -t multiagent:0.2 -p | tail -5
```

**対処 (Solution)**: パターン追加が必要ならスクリプト編集。

---

### 復旧ループ (Recovery Loop)

**原因 (Cause)**: タスク自体に問題があり、復旧しても即座に停止

**対処 (Solution)**:
1. Watchdog停止: `kill $(cat /tmp/agent_watchdog.pid)`
2. タスクYAMLを手動で `status: failed` に変更
3. 家老に報告

---

## 今後の拡張 (Future Enhancements)

- [ ] `config/settings.yaml` からパラメータ読み込み（現在は環境変数のみ）
- [ ] 1時間あたりの復旧回数制限実装（`MAX_RECOVERIES_PER_HOUR`）
- [ ] 家老（karo）への自動通知機能
- [ ] Prometheus metrics出力（監視ダッシュボード連携）
- [ ] 複数セッション対応（現在は `multiagent` セッション固定）

---

## 関連ファイル (Related Files)

- `scripts/agent_watchdog.sh` - メインスクリプト (main script)
- `scripts/shutsujin_departure.sh` - 出陣（起動）スクリプト (deployment script)
- `scripts/taishin_departure.sh` - 退陣（停止）スクリプト (withdrawal script)
- `config/settings.yaml` - 設定ファイル (configuration file)
- `queue/watchdog_log.yaml` - ログファイル (log file)

---

## License

MIT License (same as parent project)
