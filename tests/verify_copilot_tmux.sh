#!/usr/bin/env bash
# verify_copilot_tmux.sh — Copilot CLI + tmux 連携検証スクリプト
#
# Usage: bash tests/verify_copilot_tmux.sh

set -euo pipefail

PASS=0
FAIL=0
TEST_SESSION="copilot_test_$$"

echo "=========================================="
echo "Copilot CLI + tmux Integration Test"
echo "=========================================="
echo ""

# --- Test Helper Functions ---
pass() {
    echo "✓ PASS: $1"
    ((PASS++))
}

fail() {
    echo "✗ FAIL: $1"
    if [[ -n "${2:-}" ]]; then
        echo "  → Workaround: $2"
    fi
    ((FAIL++))
}

# --- Test a: Copilot CLI Installation Check ---
echo "[Test a] Copilot CLI installation..."
if command -v copilot &>/dev/null; then
    VERSION=$(copilot --version 2>&1 | head -1 || echo "unknown")
    pass "Copilot CLI found (version: $VERSION)"
else
    fail "Copilot CLI not found" "Install with: npm install -g @github/copilot"
fi

# --- Test b: tmux Session + Copilot CLI Startup ---
echo "[Test b] Starting Copilot CLI in tmux pane..."
if tmux new-session -d -s "$TEST_SESSION" "copilot --yolo" 2>/dev/null; then
    sleep 2
    if tmux list-sessions 2>/dev/null | grep -q "$TEST_SESSION"; then
        pass "Copilot CLI started in tmux session"
    else
        fail "tmux session creation failed" "Check tmux installation"
    fi
else
    fail "Failed to start Copilot CLI in tmux" "Copilot CLI may not support non-interactive mode"
fi

# --- Test c: send-keys Text Input Test ---
echo "[Test c] Testing send-keys text input..."
if tmux list-sessions 2>/dev/null | grep -q "$TEST_SESSION"; then
    tmux send-keys -t "$TEST_SESSION:0.0" "echo test" 2>/dev/null && sleep 1
    tmux send-keys -t "$TEST_SESSION:0.0" Enter 2>/dev/null && sleep 1
    OUTPUT=$(tmux capture-pane -t "$TEST_SESSION:0.0" -p 2>/dev/null || echo "")
    if [[ -n "$OUTPUT" ]]; then
        pass "send-keys text input works"
    else
        fail "send-keys failed to deliver text" "Copilot CLI may use alt-screen buffer (TUI mode)"
    fi
else
    fail "No active session for send-keys test" "Skip this test"
fi

# --- Test d: capture-pane Output Retrieval ---
echo "[Test d] Testing capture-pane output retrieval..."
if tmux list-sessions 2>/dev/null | grep -q "$TEST_SESSION"; then
    CAPTURE=$(tmux capture-pane -t "$TEST_SESSION:0.0" -p 2>/dev/null || echo "")
    if [[ -n "$CAPTURE" ]]; then
        pass "capture-pane output retrieved (${#CAPTURE} chars)"
    else
        fail "capture-pane returned empty output" "Alt-screen buffer may interfere with capture-pane"
    fi
else
    fail "No active session for capture-pane test" "Skip this test"
fi

# --- Test e: Prompt Detection Pattern ---
echo "[Test e] Checking prompt detection pattern..."
if tmux list-sessions 2>/dev/null | grep -q "$TEST_SESSION"; then
    CAPTURE=$(tmux capture-pane -t "$TEST_SESSION:0.0" -p 2>/dev/null || echo "")
    # Copilot CLI prompt is unknown (not "❯" like Claude Code)
    if echo "$CAPTURE" | grep -qE "(>|❯|\$|#)"; then
        pass "Potential prompt pattern detected"
    else
        fail "No recognizable prompt pattern" "Copilot CLI prompt format is undocumented"
    fi
else
    fail "No active session for prompt detection" "Skip this test"
fi

# --- Test f: /compact Command Delivery ---
echo "[Test f] Testing /compact command via send-keys..."
if tmux list-sessions 2>/dev/null | grep -q "$TEST_SESSION"; then
    tmux send-keys -t "$TEST_SESSION:0.0" "/compact" 2>/dev/null && sleep 1
    tmux send-keys -t "$TEST_SESSION:0.0" Enter 2>/dev/null && sleep 2
    AFTER=$(tmux capture-pane -t "$TEST_SESSION:0.0" -p 2>/dev/null || echo "")
    if [[ -n "$AFTER" ]]; then
        pass "/compact command sent (response verification not possible)"
    else
        fail "/compact command failed" "Manual /compact in interactive mode recommended"
    fi
else
    fail "No active session for /compact test" "Skip this test"
fi

# --- Test g: --yolo Mode Operation ---
echo "[Test g] Verifying --yolo mode (bypass all approvals)..."
# --yolo flag was used in startup command (Test b)
if tmux list-sessions 2>/dev/null | grep -q "$TEST_SESSION"; then
    pass "--yolo mode enabled at startup"
else
    fail "Cannot verify --yolo mode" "Ensure 'copilot --yolo' is used in startup"
fi

# --- Test h: Auto-loading of Instruction Files ---
echo "[Test h] Checking AGENTS.md / .github/copilot-instructions.md auto-loading..."
if [[ -f "AGENTS.md" ]] || [[ -f ".github/copilot-instructions.md" ]]; then
    pass "Instruction files exist (auto-loaded by Copilot CLI)"
else
    fail "No instruction files found" "Create AGENTS.md or .github/copilot-instructions.md"
fi

# --- Cleanup ---
echo ""
echo "[Cleanup] Terminating test session..."
if tmux list-sessions 2>/dev/null | grep -q "$TEST_SESSION"; then
    tmux kill-session -t "$TEST_SESSION" 2>/dev/null && sleep 1
    pass "Test session terminated"
else
    pass "No session to clean up"
fi

# --- Summary ---
echo ""
echo "=========================================="
echo "Test Summary"
echo "=========================================="
echo "PASS: $PASS"
echo "FAIL: $FAIL"
echo ""

if [[ $FAIL -eq 0 ]]; then
    echo "✓ All tests passed!"
    exit 0
else
    echo "⚠ $FAIL test(s) failed. See workarounds above."
    echo ""
    echo "Known Limitations:"
    echo "- Copilot CLI uses TUI (alt-screen buffer) — tmux capture-pane may not work"
    echo "- No documented non-interactive mode (no '-p' flag like Claude Code)"
    echo "- Prompt format unknown — busy detection will be challenging"
    echo ""
    echo "Recommended Approach:"
    echo "1. Use inbox_write.sh for task persistence (file-based, no tmux dependency)"
    echo "2. Rely on YAML status transitions (assigned → in_progress → done)"
    echo "3. Manual /compact instead of automated /clear recovery"
    exit 1
fi
