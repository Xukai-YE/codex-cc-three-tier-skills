#!/usr/bin/env python3
# -*- coding: utf-8 -*-

from __future__ import annotations

import argparse
import pathlib
import shutil

import install


def uninstall_skills(destination_root: pathlib.Path) -> list[pathlib.Path]:
    removed = []
    skills_root = destination_root / "skills"
    for name in install.skill_names():
        path = skills_root / name
        if path.exists():
            shutil.rmtree(path)
            removed.append(path)
    return removed


def clean_agents(destination_root: pathlib.Path) -> pathlib.Path | None:
    agents_path = destination_root / "AGENTS.md"
    if not agents_path.exists():
        return None
    current = agents_path.read_text(encoding="utf-8")
    updated = install.remove_marked_block(current)
    if updated == current:
        return None
    agents_path.write_text(updated, encoding="utf-8")
    return agents_path


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--codex-home", default=None)
    parser.add_argument("--remove-agents", action="store_true")
    args = parser.parse_args()

    codex_home = install.codex_home_from_arg(args.codex_home)
    removed = uninstall_skills(codex_home)
    if removed:
        print("Removed skill directories:")
        for path in removed:
            print(f"- {path}")
    else:
        print("No installed skill directories were found.")

    if args.remove_agents:
        agents_path = clean_agents(codex_home)
        if agents_path:
            print(f"Removed AGENTS snippet from {agents_path}")
        else:
            print("No managed AGENTS snippet was found.")
    else:
        print("Skipped AGENTS cleanup. Use --remove-agents to remove the routing snippet.")


if __name__ == "__main__":
    main()
