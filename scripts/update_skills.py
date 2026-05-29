#!/usr/bin/env python3
"""Update Claude plugin from nix-shared upstream."""

import os
import subprocess
from pathlib import Path


def diff_files(local: Path, upstream: Path) -> str | None:
    """Return colored diff if files differ, None if same."""
    result = subprocess.run(
        ["diff", "-u", str(local), str(upstream)],
        capture_output=True,
        text=True,
    )
    if result.returncode == 0:
        return None
    result = subprocess.run(
        ["diff", "--color=always", "-u", str(local), str(upstream)],
        capture_output=True,
        text=True,
    )
    lines = result.stdout.split("\n")[2:]  # skip --- and +++ lines
    return "\n".join(lines)


def confirm(prompt: str) -> bool:
    """Prompt user for yes/no confirmation."""
    while True:
        response = input(f"{prompt} [y/n] ").strip().lower()
        if response in ("y", "yes"):
            return True
        if response in ("n", "no"):
            return False


def update_file(src: Path, dest: Path, name: str) -> tuple[int, int]:
    """Update a single file, returning (updated, skipped) counts."""
    if not dest.exists():
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(src.read_text())
        print(f"✓ Added: {name}")
        return 1, 0

    diff = diff_files(dest, src)
    if diff:
        print(f"\n═══ {name} has changes ═══")
        print(diff)
        print()
        if confirm(f"Update {name}?"):
            dest.write_text(src.read_text())
            print(f"✓ Updated: {name}")
            return 1, 0
        print(f"⊘ Skipped: {name}")
        return 0, 1
    return 0, 0


def main():
    plugin_src = Path(os.environ.get("PLUGIN_SRC", ""))
    plugin_dest = Path(os.environ.get("PLUGIN_DEST", ""))

    if not plugin_src.is_dir():
        print("No upstream plugin found")
        return

    claude_dir = plugin_dest.parent.parent  # .claude/skills/nix-shared -> .claude
    if not claude_dir.is_dir():
        print("No .claude directory in project")
        return

    updated = 0
    skipped = 0

    # Update plugin.json
    plugin_json_src = plugin_src / ".claude-plugin" / "plugin.json"
    plugin_json_dest = plugin_dest / ".claude-plugin" / "plugin.json"
    if plugin_json_src.exists():
        u, s = update_file(plugin_json_src, plugin_json_dest, "plugin.json")
        updated += u
        skipped += s

    # Update skills
    skills_src = plugin_src / "skills"
    skills_dest = plugin_dest / "skills"
    for skill_file in sorted(skills_src.glob("*/SKILL.md")):
        skill = skill_file.parent.name
        dest_file = skills_dest / skill / "SKILL.md"
        u, s = update_file(skill_file, dest_file, skill)
        updated += u
        skipped += s

    print()
    if updated == 0 and skipped == 0:
        print("All plugin files up to date")
    else:
        print(f"Updated: {updated}, Skipped: {skipped}")


if __name__ == "__main__":
    main()
