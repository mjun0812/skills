#!/usr/bin/env python
"""Print the number of skills in this repository."""

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main() -> None:
    """Count the SKILL.md files under skills/ and print the total."""
    print(len(list(ROOT.glob("skills/*/SKILL.md"))))


if __name__ == "__main__":
    main()
