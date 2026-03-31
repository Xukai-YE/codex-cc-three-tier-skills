#!/usr/bin/env python3
# -*- coding: utf-8 -*-

from __future__ import annotations

import argparse
import os
import pathlib
import shutil


MARKER_BEGIN = "<!-- BEGIN codex-cc-three-tier-skills -->"
MARKER_END = "<!-- END codex-cc-three-tier-skills -->"


def repo_root() -> pathlib.Path:
    return pathlib.Path(__file__).resolve().parents[1]


def codex_home_from_arg(value: str | None) -> pathlib.Path:
    if value:
        return pathlib.Path(value).expanduser().resolve()
    env_value = os.environ.get("CODEX_HOME")
    if env_value:
        return pathlib.Path(env_value).expanduser().resolve()
    return (pathlib.Path.home() / ".codex").resolve()


def skill_names() -> list[str]:
    return [
        "_shared",
        "cc-opus-first-pass",
        "cc-main-implement",
        "cc-opus-review-loop",
        "cc-three-tier-orchestrator",
    ]


def install_skills(destination_root: pathlib.Path) -> list[pathlib.Path]:
    source_root = repo_root() / "skills"
    target_root = destination_root / "skills"
    target_root.mkdir(parents=True, exist_ok=True)
    installed = []
    for name in skill_names():
        src = source_root / name
        dst = target_root / name
        shutil.copytree(src, dst, dirs_exist_ok=True)
        installed.append(dst)
    return installed


def upsert_marked_block(existing: str, block: str) -> str:
    wrapped = f"{MARKER_BEGIN}\n{block.rstrip()}\n{MARKER_END}\n"
    if MARKER_BEGIN in existing and MARKER_END in existing:
        start = existing.index(MARKER_BEGIN)
        end = existing.index(MARKER_END) + len(MARKER_END)
        prefix = existing[:start].rstrip()
        suffix = existing[end:].lstrip("\n")
        parts = [part for part in (prefix, wrapped.rstrip(), suffix.rstrip()) if part]
        return "\n\n".join(parts).rstrip() + "\n"
    base = existing.rstrip()
    if base:
        return base + "\n\n" + wrapped
    return wrapped


def remove_marked_block(existing: str) -> str:
    if MARKER_BEGIN not in existing or MARKER_END not in existing:
        return existing
    start = existing.index(MARKER_BEGIN)
    end = existing.index(MARKER_END) + len(MARKER_END)
    prefix = existing[:start].rstrip()
    suffix = existing[end:].lstrip("\n")
    parts = [part for part in (prefix, suffix.rstrip()) if part]
    if not parts:
        return ""
    return "\n\n".join(parts).rstrip() + "\n"


def update_agents(destination_root: pathlib.Path) -> pathlib.Path:
    agents_path = destination_root / "AGENTS.md"
    template_path = repo_root() / "templates" / "codex-agents-snippet.md"
    current = agents_path.read_text(encoding="utf-8") if agents_path.exists() else ""
    block = template_path.read_text(encoding="utf-8").strip()
    updated = upsert_marked_block(current, block)
    agents_path.write_text(updated, encoding="utf-8")
    return agents_path


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--codex-home", default=None)
    parser.add_argument("--update-agents", action="store_true")
    args = parser.parse_args()

    codex_home = codex_home_from_arg(args.codex_home)
    installed = install_skills(codex_home)
    print("Installed skill directories:")
    for path in installed:
        print(f"- {path}")

    if args.update_agents:
        agents_path = update_agents(codex_home)
        print(f"Updated AGENTS snippet in {agents_path}")
    else:
        print("Skipped AGENTS update. Use --update-agents to install the routing snippet.")


if __name__ == "__main__":
    main()
