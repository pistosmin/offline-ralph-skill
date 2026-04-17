#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"

TPL_DIR="$REPO_DIR/skills/ralph/templates"
EXPECTED=(bug-hunt refactor-sweep spec-to-impl test-backfill doc-sweep)

for name in "${EXPECTED[@]}"; do
  f="$TPL_DIR/$name.md"
  assert_file_exists "$f"

  if [[ -f "$f" ]]; then
    head1=$(head -n1 "$f")
    assert_eq "---" "$head1" "$name: starts with frontmatter"

    content=$(cat "$f")
    assert_contains "$content" "template_name: $name" "$name: has template_name"
    assert_contains "$content" "{{goal}}" "$name: has {{goal}} placeholder"
    assert_contains "$content" "allow_prompt_annotation:" "$name: declares allow_prompt_annotation"
  fi
done

finish "test_templates"
