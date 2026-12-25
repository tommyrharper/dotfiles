#!/usr/bin/env bash
# Run all tests in tests/*.test.sh side by side, report pass/fail summary.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT" || exit 1

out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

pids=()
for test_file in tests/*.test.sh; do
  bash "$test_file" > "$out/$(basename "$test_file")" 2>&1 &
  pids+=($!)
done

passed=0
failed=0
skipped=0
failed_tests=()

i=0
for test_file in tests/*.test.sh; do
  test_name=$(basename "$test_file")
  if ! wait "${pids[i++]}"; then
    ((failed++))
    failed_tests+=("$test_name")
    echo "$test_name - FAIL"
    sed 's/^/  /' "$out/$test_name"
  elif ! grep -q "^ok - " "$out/$test_name" && grep "^skip: " "$out/$test_name" > "$out/skip"; then
    ((skipped++))
    echo "$test_name - SKIP"
    sed 's/^/  /' "$out/skip"
  else
    ((passed++))
    echo "$test_name - PASS"
  fi
done

echo
echo "Summary: $passed passed, $failed failed, $skipped skipped"

if [ $failed -gt 0 ]; then
  echo "Failed tests: ${failed_tests[*]}"
  exit 1
fi
