# Codex CC Three-Tier Skills

Installable Codex skill bundle for local Codex and Claude Code orchestration.

## Contents

- `cc-opus-first-pass`
- `cc-main-implement`
- `cc-opus-review-loop`
- `cc-three-tier-orchestrator`
- `_shared/cc-shared.ps1`
- `templates/codex-agents-snippet.md`

## Install

```powershell
python scripts/install.py
```

To also install the global routing block into `~/.codex/AGENTS.md`:

```powershell
python scripts/install.py --update-agents
```

## Uninstall

```powershell
python scripts/uninstall.py
```

To also remove the managed routing block from `~/.codex/AGENTS.md`:

```powershell
python scripts/uninstall.py --remove-agents
```

## Verify

```powershell
python -m unittest discover -s tests
```

## Notes

- The PowerShell bridge scripts require `claude` on PATH and an authenticated Claude Code session.
- The package intentionally excludes caches, session logs, credentials, and runtime state.
