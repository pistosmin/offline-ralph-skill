# Shared test helpers. Source with: source "$(dirname "$0")/lib.sh"

set -u

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$TESTS_DIR/.." && pwd)"

PASS=0
FAIL=0
FAIL_MSGS=()

pass() {
  PASS=$((PASS + 1))
  echo "  PASS: $1"
}

fail() {
  FAIL=$((FAIL + 1))
  FAIL_MSGS+=("$1")
  echo "  FAIL: $1"
}

assert_eq() {
  # assert_eq <expected> <actual> <message>
  if [[ "$1" == "$2" ]]; then
    pass "$3"
  else
    fail "$3 — expected [$1] got [$2]"
  fi
}

assert_contains() {
  # assert_contains <haystack> <needle> <message>
  if [[ "$1" == *"$2"* ]]; then
    pass "$3"
  else
    fail "$3 — [$1] does not contain [$2]"
  fi
}

assert_file_exists() {
  if [[ -f "$1" ]]; then
    pass "file exists: $1"
  else
    fail "file missing: $1"
  fi
}

mktmpdir() {
  mktemp -d "${TMPDIR:-/tmp}/ralph-test.XXXXXX"
}

finish() {
  echo ""
  echo "=== $1: $PASS pass, $FAIL fail ==="
  if [[ $FAIL -gt 0 ]]; then
    for m in "${FAIL_MSGS[@]}"; do echo "  - $m"; done
    exit 1
  fi
}
