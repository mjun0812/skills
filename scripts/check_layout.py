#!/usr/bin/env python
"""Check the layout of skills/.

- SKILL.md may only live at the skills/<category>/<name>/SKILL.md depth
- every skills/<category>/<name>/ directory must contain a SKILL.md, README.md, and README_ja.md
- the frontmatter name is required, must match the directory name, and must follow the naming rules
- the frontmatter description is required and must not be empty
- allowed-tools must be a string, not an array (gh skill validation requirement)
- a skill must not call a user-invoked skill (disable-model-invocation: true) through the Skill tool
"""

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
SKILL_CALL_RE = re.compile(
    r"Skill\(([a-z0-9-]+)\)|Skill tool(?:で| with) [`\"]([a-z0-9-]+)[`\"]"
)

violations: list[dict[str, str]] = []


def report(path: Path, message: str) -> None:
    """Record a violation.

    Args:
        path: File or directory under ROOT that violates a rule.
        message: What is wrong with it.
    """
    violations.append({"path": str(path.relative_to(ROOT)), "message": message})


def check_frontmatter(skill_md: Path) -> None:
    """Validate the frontmatter of a SKILL.md and report violations.

    Args:
        skill_md: Path to the SKILL.md to check.
    """
    m = re.match(r"\A---\n(.*?)\n---\n", skill_md.read_text(), re.DOTALL)
    if not m:
        report(skill_md, "missing frontmatter (--- ... ---)")
        return
    fm = m.group(1)

    name = re.search(r"^name:[ \t]*(.*)$", fm, re.MULTILINE)
    if not name or not name.group(1).strip():
        report(skill_md, "missing name")
    else:
        value = name.group(1).strip()
        if value != skill_md.parent.name:
            report(
                skill_md,
                f"name '{value}' does not match directory name '{skill_md.parent.name}'",
            )
        if not NAME_RE.match(value) or len(value) > 64:
            report(
                skill_md,
                f"name '{value}' violates naming rules (lowercase alphanumerics and hyphens, max 64 chars)",
            )

    desc = re.search(r"^description:[ \t]*(.*)$", fm, re.MULTILINE)
    if not desc:
        report(skill_md, "missing description")
    elif desc.group(1).strip() in {"", ">", ">-", "|", "|-"} and not re.match(
        r"\n[ \t]+\S", fm[desc.end() :]
    ):
        report(skill_md, "description is empty")

    if re.search(r"^allowed-tools:[ \t]*(?:\[|\n[ \t]*-[ \t])", fm, re.MULTILINE):
        report(skill_md, "allowed-tools must be a string, not an array")


def check_skill_calls(skill_mds: list[Path]) -> None:
    """Report Skill tool calls to user-invoked skills, which the tool cannot load.

    Args:
        skill_mds: Paths to every SKILL.md in the repository.
    """
    user_invoked = {
        md.parent.name
        for md in skill_mds
        if re.search(
            r"^disable-model-invocation:[ \t]*true[ \t]*$", md.read_text(), re.MULTILINE
        )
    }
    for md in skill_mds:
        for m in SKILL_CALL_RE.finditer(md.read_text()):
            name = m.group(1) or m.group(2)
            if name in user_invoked:
                report(
                    md,
                    f"calls user-invoked skill '{name}' through the Skill tool; ask the user to run it instead",
                )


def main() -> None:
    """Run all layout checks and exit with 1 if any violation is found."""
    parser = argparse.ArgumentParser(description="Check the layout of skills/.")
    parser.add_argument(
        "--json",
        action="store_true",
        help="print violations and skill counts as a JSON object",
    )
    args = parser.parse_args()

    if (ROOT / "SKILL.md").exists():
        report(
            ROOT / "SKILL.md",
            "not allowed at the repository root; it would hide every other skill from discovery",
        )

    for md in ROOT.glob("skills/**/SKILL.md"):
        if len(md.relative_to(ROOT).parts) != 4:
            report(md, "not at the skills/<category>/<name>/SKILL.md depth")

    counts: dict[str, int] = {}
    for category in sorted(p for p in (ROOT / "skills").iterdir() if p.is_dir()):
        skill_dirs = sorted(p for p in category.iterdir() if p.is_dir())
        counts[category.name] = len(skill_dirs)
        for skill_dir in skill_dirs:
            if (skill_dir / "SKILL.md").exists():
                check_frontmatter(skill_dir / "SKILL.md")
            else:
                report(skill_dir, "missing SKILL.md")
            for readme in ("README.md", "README_ja.md"):
                if not (skill_dir / readme).exists():
                    report(skill_dir, f"missing {readme}")

    check_skill_calls(sorted(ROOT.glob("skills/*/*/SKILL.md")))

    if args.json:
        result = {"ok": not violations, "skills": counts, "violations": violations}
        print(json.dumps(result, indent=2))
    elif violations:
        print("\n".join(f"{v['path']}: {v['message']}" for v in violations))
    else:
        print(f"layout ok: {sum(counts.values())} skills")
        width = max(map(len, counts))
        for name, count in counts.items():
            print(f"  {name:<{width}}  {count}")
    if violations:
        sys.exit(1)


if __name__ == "__main__":
    main()
