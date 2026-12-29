"""categoryごとのskillの数を数え、多い順に出力する。

usage: count_skills.py [--top N]
  --top N: 多い順に先頭のN件だけを出力する。省略するとすべて出力する
"""

import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def count(skills_dir: Path) -> dict[str, int]:
    """categoryごとのskillの数を返す。"""
    counts: dict[str, int] = {}
    for skill in skills_dir.glob("*/*/SKILL.md"):
        category = skill.parent.parent.name
        counts[category] = counts.get(category, 0) + 1
    return counts


def main() -> None:
    """skillの数を多い順に出力する。"""
    parser = argparse.ArgumentParser()
    parser.add_argument("--top", type=int)
    args = parser.parse_args()
    ranked = sorted(
        count(ROOT / "skills").items(), key=lambda item: item[1], reverse=True
    )
    for category, n in ranked[: args.top]:
        print(f"{category}\t{n}")


if __name__ == "__main__":
    main()
