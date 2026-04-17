# Ralph Skill

A Claude Code skill implementing the Ralph Wiggum unattended-iteration pattern,
packaged for offline installation.

- Design: `docs/superpowers/specs/2026-04-17-ralph-skill-design.md`
- Plan: `docs/superpowers/plans/2026-04-17-ralph-skill.md`

## Development

    make test             # run bash unit+integration tests
    make install-local    # copy skills/ and commands/ to ~/.claude/
    make build            # build dist/ralph-skill-pkg-<date>.zip + .sha256
    make clean            # remove dist/ and tmp/

See `INSTALL.md` (generated into the zip) for end-user install steps.
