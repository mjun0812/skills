#!/usr/bin/env python
"""Check that Claude Code and Codex load every skill under skills/.

`skillevaluator harness-check` is advisory and always exits 0, so this script reads its JSON
report and fails when a skill does not load in one of the harnesses this repository ships a
plugin for.
"""

import json
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main() -> None:
    """Run harness-check on skills/ and exit with 1 if a skill does not load."""
    with tempfile.TemporaryDirectory() as tmp:
        report = Path(tmp) / "harness.json"
        subprocess.run(
            [
                "skillevaluator",
                "harness-check",
                "skills",
                "--harness",
                "claude-code,codex",
                "--json",
                str(report),
            ],
            cwd=ROOT,
            check=True,
            capture_output=True,
        )
        results = json.loads(report.read_text())["harness_compatibility"]

    errors = []
    for skill_dir, harness_results in results.items():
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


if __name__ == "__main__":
    main()
