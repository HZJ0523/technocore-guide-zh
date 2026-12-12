#!/bin/bash
# One Claude Code session on FLOP Testnet, paid by the wallet through the official launcher
# (flop.finance/coding-agents). Started from Windows by coding_session.ps1, which passes
# the keystore password in FLOP_PW through WSLENV and nothing else that is secret.
# Usage (inside WSL): bash /mnt/e/flop/coding_session_wsl.sh <task file> <output path without
#          extension> <miner account> <session endpoint> <model>
#   <output>.out is the agent's answer, <output>.err the launcher's log
# The agent runs in the clean clone of the public guide repository and nowhere else: what
# it reads is sent to an independent GPU operator, and E:\flop holds the keystores. The
# keystore itself is read where it is and is not copied.
# Limits: 3 FLOP for every channel this state directory opens, 1.3 FLOP for the one channel
# (one top-up of 1.3), one hour locked at most. Network fees come on top.
# FLOP_MAX_TOKENS (default 8192) is the output tokens per request; FLOP_AGENT_ARGS (default
# none) are added to the agent's command line; FLOP_AGENT_NAME (default t3) is the state
# directory, and the 3 FLOP limit is for its whole life: a second session after a first one
# that opened 1.28 was refused on 2026-12-12 with "opening escrow 980000000000000000 would
# pass the lifetime budget", so a new session takes a new name. The model served 40,960 tokens of context on
# 2026-12-12 and Claude Code's own request came to about 25,000: the fourth turn was refused
# with "rendered chat leaves no completion context".
# The launcher only runs on Linux and macOS; this file is kept in the repository with LF
# line endings and is run from WSL through /mnt/e.
set -uo pipefail
export PATH=/usr/local/bin:$PATH
task=$1; out=$2; miner=$3; endpoint=$4; model=$5
cd /root/work/technocore-guide-zh || exit 2
flop --network testnet --keystore /mnt/e/flop/agent-keystore.json --password-env FLOP_PW \
  launch claude --pay wallet --agent-name "${FLOP_AGENT_NAME:-t3}" \
  --miner "$miner" --endpoint "$endpoint" --model "$model" \
  --indexer https://mailbox.testnet.flop.network \
  --budget-flop 3 --max-channel-flop 1.3 --top-up-flop 1.3 --max-lock-hours 1 \
  --max-tokens "${FLOP_MAX_TOKENS:-8192}" \
  -- -p "$(cat "$task")" ${FLOP_AGENT_ARGS:-} > "$out.out" 2> "$out.err" < /dev/null
# stdin from /dev/null: with a pipe on stdin the agent waits for it to close
rc=$?
echo "launcher exit $rc at $(date -u +%H:%M:%SZ)"
exit $rc
