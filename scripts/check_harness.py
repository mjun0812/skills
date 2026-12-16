#!/usr/bin/env python
"""Check that Claude Code and Codex load every skill under skills/.

`skillevaluator harness-check` is advisory and always exits 0, so this script reads its JSON
report and fails when a skill does not load in one of the harnesses this repository ships a
plugin for.

A user-invoked skill (`disable-model-invocation: true`) is only ever activated by an explicit
mention, so it is checked again under that assumption when the default check reports a problem.
"""

import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main() -> None:
    """Run harness-check on skills/ and exit with 1 if a skill does not load."""
    errors = []
    for skill_dir, harness_results in harness_check("skills").items():
        if any(result["status"] != "loads" for result in harness_results) and re.search(
            r"^disable-model-invocation:[ \t]*true[ \t]*$",
            (Path(skill_dir) / "SKILL.md").read_text(),
            re.MULTILINE,
        ):
            harness_results = harness_check(skill_dir, "--explicit-invocation")[
                skill_dir
            ]
        for result in harness_results:
            if result["status"] == "loads":
                continue
            reasons = "; ".join(
                finding["message"]
                for finding in result.get("findings", [])
                if finding["effect"] != "advisory"
            )
            errors.append(
                f"{Path(skill_dir).name}: {result['harness']} {result['status']}: {reasons}"
            )
    if errors:
        print("\n".join(errors))
        sys.exit(1)
    print("harness ok")


def harness_check(target: str, *options: str) -> dict:
    """Run harness-check on a path and return its per-skill results.

    Args:
        target: Path of a skill directory or of a directory that holds skills.
        *options: Extra options passed to harness-check.

    Returns:
        The harness_compatibility block, keyed by the absolute path of each skill.
    """
    with tempfile.TemporaryDirectory() as tmp:
        report = Path(tmp) / "harness.json"
        subprocess.run(
            [
                "skillevaluator",
                "harness-check",
                target,
                "--harness",
                "claude-code,codex",
                # Harnesses size the skill list by the context window. Without this, the total
                # description length is capped at 8,000 characters; this raises it to 16,000.
                "--context-tokens",
                "400000",
                *options,
                "--json",
                str(report),
            ],
            cwd=ROOT,
            check=True,
            capture_output=True,
        )
        return json.loads(report.read_text())["harness_compatibility"]


if __name__ == "__main__":
    main()
