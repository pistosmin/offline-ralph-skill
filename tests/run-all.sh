#!/usr/bin/env bash
set -u
cd "$(dirname "$0")"

TOTAL_FAIL=0

for t in test_*.sh; do
  # glob may expand to literal if no matches
  [[ -f "$t" ]] || continue
  echo ""
  echo "### Running $t"
  if bash "$t"; then
    :
  else
    TOTAL_FAIL=$((TOTAL_FAIL + 1))
  fi
done

echo ""
if [[ $TOTAL_FAIL -eq 0 ]]; then
  echo "ALL TESTS PASSED"
else
  echo "$TOTAL_FAIL test file(s) failed"
  exit 1
fi
