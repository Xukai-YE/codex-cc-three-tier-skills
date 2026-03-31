# Codex CC Three-Tier Skills

Installable skill bundle for the local Codex and Claude Code 3-tier orchestration workflow.

## What This Publishes

This repository packages the local deployment pattern where:

- `tiny` tasks stay in Codex
- `medium` tasks use Claude Code for the main implementation
- `high-risk` tasks go through first-pass analysis, plan review, implementation, and checkpoint review

The bundle includes:

- `cc-opus-first-pass`
- `cc-main-implement`
- `cc-opus-review-loop`
- `cc-three-tier-orchestrator`
- `_shared/cc-shared.ps1`

## Install

```powershell
python scripts/install.py
```

To also install the AGENTS routing snippet into `~/.codex/AGENTS.md`:

```powershell
python scripts/install.py --update-agents
```

## Uninstall

```powershell
python scripts/uninstall.py
```

To also remove the managed AGENTS snippet:

```powershell
python scripts/uninstall.py --remove-agents
```

## Repository Layout

- `skills/`: skill directories to copy into `~/.codex/skills`
- `templates/codex-agents-snippet.md`: optional global routing snippet
- `scripts/install.py`: installer
- `scripts/uninstall.py`: uninstaller
- `tests/test_install.py`: minimal install helper tests

## Notes

- The PowerShell bridge scripts require `claude` CLI on PATH and authenticated.
- The bundle preserves the same 3-tier orchestration split currently used locally.
