# Ralph Skill — Install

## Prerequisites

- Claude Code 2.1 or later, with bash shell available.
- The machine is inside a git-managed project when you run Ralph.

## Install (automated)

```bash
unzip ralph-skill-pkg-<date>.zip
cd ralph-skill-pkg
bash install.sh
```

This copies:
- `skills/ralph/` → `~/.claude/skills/ralph/`
- `commands/ralph.md` → `~/.claude/commands/ralph.md`

Any existing `~/.claude/skills/ralph/` is backed up with a timestamp.

## Install (manual)

```bash
unzip ralph-skill-pkg-<date>.zip
cp -R ralph-skill-pkg/skills/ralph ~/.claude/skills/
cp ralph-skill-pkg/commands/ralph.md ~/.claude/commands/
```

## Verify integrity

```bash
shasum -a 256 -c ralph-skill-pkg-<date>.zip.sha256
# Expected: ralph-skill-pkg-<date>.zip: OK
```

## First run

```bash
cd <your git project>
# Ask Claude:  /ralph bug-hunt "fix failing tests in src/foo.test.js"
# Or:          "use the ralph skill to refactor all X to Y"
```

## Uninstall

```bash
rm -rf ~/.claude/skills/ralph ~/.claude/commands/ralph.md
```
