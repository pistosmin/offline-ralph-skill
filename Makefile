.PHONY: test build install-local clean

SHELL := /bin/bash

test:
	@bash tests/run-all.sh

build:
	@bash build/build.sh

install-local:
	@mkdir -p ~/.claude/skills ~/.claude/commands
	@rm -rf ~/.claude/skills/ralph
	@cp -R skills/ralph ~/.claude/skills/ralph
	@cp commands/ralph.md ~/.claude/commands/ralph.md
	@echo "Installed to ~/.claude/"

clean:
	@rm -rf dist tmp
	@echo "Cleaned."
