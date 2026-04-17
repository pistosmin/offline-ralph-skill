#!/usr/bin/env bash
# Ralph orchestrator — A-mode bash fallback.
# Also used as the canonical testable implementation of the algorithm
# described by SKILL.md for the Claude-orchestrated D-mode.
#
# Config can be overridden by ralph.config.json or CLI flags.

set -u

usage() {
  cat <<EOF
Usage: run.sh [--config FILE] [--help]
Env var overrides:
  RALPH_MAX_ITER, RALPH_MAX_WALL_MIN, RALPH_MAX_WALL_SEC, RALPH_NO_PROGRESS_N,
  RALPH_CONSEC_ERR_N, RALPH_LOG_FILE, RALPH_DONE_FILE, RALPH_CHILD_CMD,
  RALPH_VERIFY_CMD, RALPH_PROMPT_FILE
EOF
}

CONFIG_FILE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --help) usage; exit 0 ;;
    --config) CONFIG_FILE="$2"; shift 2 ;;
    *) echo "unknown arg: $1" >&2; usage; exit 2 ;;
  esac
done

if [[ -z "$CONFIG_FILE" && -f "ralph.config.json" ]]; then
  CONFIG_FILE="ralph.config.json"
fi

if [[ -n "$CONFIG_FILE" ]]; then
  # Flat JSON {"key": value} → export RALPH_KEY=value for each
  if command -v python3 >/dev/null; then
    eval "$(python3 -c "
import json, sys, os
c = json.load(open('$CONFIG_FILE'))
for k, v in c.items():
    print(f'export RALPH_{k.upper()}={json.dumps(str(v))}')
")"
  else
    echo "ralph: python3 required to parse $CONFIG_FILE" >&2
    exit 1
  fi
fi

# --- defaults ---
MAX_ITER="${RALPH_MAX_ITER:-50}"
MAX_WALL_MIN="${RALPH_MAX_WALL_MIN:-120}"
NO_PROGRESS_N="${RALPH_NO_PROGRESS_N:-3}"
LOG_FILE="${RALPH_LOG_FILE:-ralph.log}"
DONE_FILE="${RALPH_DONE_FILE:-DONE.md}"
CHILD_CMD="${RALPH_CHILD_CMD:-claude -p --dangerously-skip-permissions}"
VERIFY_CMD="${RALPH_VERIFY_CMD:-}"
PROMPT_FILE="${RALPH_PROMPT_FILE:-PROMPT.md}"
MAX_WALL_SEC="${RALPH_MAX_WALL_SEC:-$((MAX_WALL_MIN * 60))}"

# --- preflight ---
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "ralph: refuse to run — not a git repository" >&2
  exit 1
fi

if [[ ! -f "$PROMPT_FILE" ]]; then
  echo "ralph: refuse to run — $PROMPT_FILE missing" >&2
  exit 1
fi

# --- loop ---
START_EPOCH=$(date +%s)
ITER=0
LAST_HEAD=$(git rev-parse HEAD 2>/dev/null || echo "none")
NO_PROGRESS=0
CONSEC_ERR=0
CONSEC_ERR_N="${RALPH_CONSEC_ERR_N:-3}"
echo "ralph: starting (max_iter=$MAX_ITER max_wall=${MAX_WALL_MIN}min)" | tee -a "$LOG_FILE"

while :; do
  ITER=$((ITER + 1))
  ELAPSED=$(( $(date +%s) - START_EPOCH ))
  if [[ $ELAPSED -ge $MAX_WALL_SEC ]]; then
    echo "ralph: STOP max_wall reached (${ELAPSED}s >= ${MAX_WALL_SEC}s)" | tee -a "$LOG_FILE"
    exit 0
  fi
  if [[ $ITER -gt $MAX_ITER ]]; then
    echo "ralph: STOP max_iter reached ($MAX_ITER)" | tee -a "$LOG_FILE"
    exit 0
  fi

  echo "--- iteration $ITER ---" | tee -a "$LOG_FILE"
  # shellcheck disable=SC2086
  if $CHILD_CMD -- "$(cat "$PROMPT_FILE")" 2>&1 | tee -a "$LOG_FILE"; then
    CHILD_RC=${PIPESTATUS[0]}
  else
    CHILD_RC=${PIPESTATUS[0]}
  fi

  if [[ $CHILD_RC -ne 0 ]]; then
    CONSEC_ERR=$((CONSEC_ERR + 1))
    echo "ralph: child exited $CHILD_RC ($CONSEC_ERR / $CONSEC_ERR_N consecutive errors)" | tee -a "$LOG_FILE"
    if [[ $CONSEC_ERR -ge $CONSEC_ERR_N ]]; then
      echo "ralph: STOP consecutive_errors ($CONSEC_ERR_N in a row)" | tee -a "$LOG_FILE"
      exit 2
    fi
  else
    CONSEC_ERR=0
  fi

  if [[ -f "$DONE_FILE" ]]; then
    if [[ -n "$VERIFY_CMD" ]]; then
      echo "ralph: DONE.md detected, running verify: $VERIFY_CMD" | tee -a "$LOG_FILE"
      bash -c "$VERIFY_CMD" 2>&1 | tee -a "$LOG_FILE"
      VERIFY_RC=${PIPESTATUS[0]}
      if [[ $VERIFY_RC -eq 0 ]]; then
        echo "ralph: STOP DONE.md detected + verify passed" | tee -a "$LOG_FILE"
        exit 0
      else
        echo "ralph: verify FAILED (rc=$VERIFY_RC), deleting DONE.md and continuing" | tee -a "$LOG_FILE"
        rm -f "$DONE_FILE"
      fi
    else
      echo "ralph: STOP DONE.md detected" | tee -a "$LOG_FILE"
      exit 0
    fi
  fi

  CUR_HEAD=$(git rev-parse HEAD 2>/dev/null || echo "none")
  if [[ "$CUR_HEAD" == "$LAST_HEAD" ]]; then
    NO_PROGRESS=$((NO_PROGRESS + 1))
    echo "ralph: no git change this iteration ($NO_PROGRESS / $NO_PROGRESS_N)" | tee -a "$LOG_FILE"
    if [[ $NO_PROGRESS -ge $NO_PROGRESS_N ]]; then
      echo "ralph: STOP no_progress ($NO_PROGRESS_N consecutive iterations without git change)" | tee -a "$LOG_FILE"
      exit 0
    fi
  else
    NO_PROGRESS=0
    LAST_HEAD="$CUR_HEAD"
  fi
done
