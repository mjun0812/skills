#!/usr/bin/env python
"""Render a review report, inline comments, and review body from a findings JSON file.

Usage:
    render_review.py --pr-text <pr.md>
    render_review.py --pr-text <pr.md> --findings <findings.json> --out-dir <dir>
    render_review.py --pr-text <pr.md> --findings <findings.json> --out-dir <dir> \
        --posted <posted.json>

<pr.md> holds the PR title and body. Without --findings, prints the output
language (ja or en) decided from it. With --findings, writes <dir>/report.md
and <dir>/comments.json. report.md shows every finding in full as plain text
for the chat. The inline comments in comments.json show impact and confidence
as SVG <picture> badges and fold the evidence. Adding --posted writes
<dir>/body.md with badges for the change impact and verdict and a plain-text
table that links to the inline comments in <posted.json>. Findings without
posted comments keep their details in the body, including their badges and
folded evidence.

Each run prints the verdict (APPROVE or REQUEST_CHANGES) to stdout. A finding
decides the verdict when its impact is high, or when its impact is medium and
the code reproduced it; every other finding is listed without changing the
verdict. The optional change_impact is shown in its own section between the
summary and the verdict and never changes the verdict. Validation errors,
including a language that does not match the PR text, are printed to stderr,
one per line, with exit code 2.

The findings JSON is documented in references/findings.md. Every layout
decision (ordering, numbering, field labels, footers) lives here so the
report, the inline comments, and the review body cannot disagree.
"""

import argparse
import json
import re
import sys
from pathlib import Path
from typing import NotRequired, TypedDict, cast

ORIGINS = ("finder", "claim")
PROOFS = ("reproduced", "traced")
IMPACTS = ("high", "medium", "low")
# The confidence shown for a finding: reproduced by a command, or only traced
# through the code.
CONFIDENCE = {"reproduced": "high", "traced": "medium"}
SIDES = ("RIGHT", "LEFT")
BADGE_BASE_URL = (
    "https://raw.githubusercontent.com/mjun0812/skills/main/assets/github-pr-review"
)

# Code and URLs are English in both languages, so they do not count as prose.
_NON_PROSE = re.compile(r"```.*?```|`[^`\n]*`|https?://\S+", re.DOTALL)
_JAPANESE = re.compile(r"[\u3040-\u30ff\u3400-\u4dbf\u4e00-\u9fff]")
_LATIN = re.compile(r"[A-Za-z]")
# The heading render_comments writes: the finding number and a colon.
_COMMENT_NUMBER = re.compile(r"(\d+): ")


class Condition(TypedDict):
    """A completion condition with an optional note shown on the next line."""

    text: str
    note: NotRequired[str]


class Reproduction(TypedDict):
    """The command that showed the problem and what it printed."""

    command: str
    output: str


class Finding(TypedDict):
    """One confirmed finding as written by the reviewer."""

    origin: str
    proof: str
    reproduction: NotRequired[Reproduction]
    path: str
    line: int
    side: NotRequired[str]
    impact: str
    summary: str
    problem: str
    execution_path: NotRequired[list[str]]
    execution_diagram: NotRequired[str]
    basis: NotRequired[list[str]]
    other_locations: NotRequired[list[str]]
    notes: NotRequired[list[str]]
    completion_conditions: list[str | Condition]


class ChangeImpact(TypedDict):
    """How far the whole change reaches, apart from the impact of any finding."""

    level: str
    description: str


class Document(TypedDict):
    """The findings document, validated before rendering."""

    language: str
    reviewer: str
    model: str
    commit: str
    summary: str
    notes: NotRequired[list[str]]
    change_impact: NotRequired[ChangeImpact]
    findings: list[Finding]


LABELS = {
    "ja": {
        "title": "PR Review",
        "summary": "概要",
        "change_impact": "変更の影響",
        "verdict": "判定",
        "findings": "指摘事項",
        "none": "なし",
        "finding_heading": "指摘{number}.",
        "high": "高",
        "medium": "中",
        "low": "低",
        "impact": "影響",
        "confidence": "確信度",
        "location": "場所",
        "finding": "指摘",
        "execution_path": "発生経路",
        "basis": "根拠",
        "reproduction": "再現",
        "and": "と",
        "other_locations": "他の該当箇所",
        "notes": "補足",
        "completion_conditions": "完了条件",
    },
    "en": {
        "title": "PR Review",
        "summary": "Summary",
        "change_impact": "Change impact",
        "verdict": "Verdict",
        "findings": "Findings",
        "none": "N/A",
        "finding_heading": "Finding {number}.",
        "high": "High",
        "medium": "Medium",
        "low": "Low",
        "impact": "Impact",
        "confidence": "Confidence",
        "location": "Location",
        "finding": "Finding",
        "execution_path": "Execution path",
        "basis": "Basis",
        "reproduction": "Reproduction",
        "and": " and ",
        "other_locations": "Other locations",
        "notes": "Notes",
        "completion_conditions": "Completion condition",
    },
}


def detect_language(pr_text: str) -> str:
    """Decide the report language from the PR title and body.

    Japanese prose mixes in English identifiers, so the text counts as
    Japanese once Japanese characters make up a third of its letters.

    Args:
        pr_text: The PR title and body.

    Returns:
        ``ja`` when the prose is mainly Japanese, otherwise ``en``.
    """
    prose = _NON_PROSE.sub(" ", pr_text)
    japanese = len(_JAPANESE.findall(prose))
    latin = len(_LATIN.findall(prose))
    return "ja" if japanese and japanese * 2 >= latin else "en"


def _is_str_list(value: object) -> bool:
    """Return whether value is a list of non-empty strings.

    Args:
        value: A parsed JSON value.
    """
    return isinstance(value, list) and all(
        isinstance(v, str) and v.strip() for v in value
    )


def _condition(value: object) -> tuple[str, str | None] | None:
    """Normalize one completion condition into (text, note).

    Args:
        value: A non-empty string, or an object with ``text`` and optional ``note``.

    Returns:
        The (text, note) pair, or None when the value is malformed.
    """
    if isinstance(value, str) and value.strip():
        return value, None
    if (
        isinstance(value, dict)
        and isinstance(value.get("text"), str)
        and value["text"].strip()
    ):
        note = value.get("note")
        if note is None or (isinstance(note, str) and note.strip()):
            return value["text"], note
    return None


def validate(data: object, language: str) -> list[str]:
    """Check the findings document and return every violation found.

    Args:
        data: The parsed findings JSON.
        language: The language decided from the PR text.

    Returns:
        Human-readable violations, empty when the document is valid.
    """
    errors: list[str] = []
    if not isinstance(data, dict):
        return ["document: must be a JSON object"]
    if data.get("language") != language:
        errors.append(
            f"language: must be {language!r}, decided from the PR title and body; "
            "rewrite every text field in that language"
        )
    for key in ("reviewer", "model", "commit", "summary"):
        if not (isinstance(data.get(key), str) and data[key].strip()):
            errors.append(f"{key}: must be a non-empty string")
    if "notes" in data and not _is_str_list(data["notes"]):
        errors.append("notes: must be a list of non-empty strings")
    if "change_impact" in data:
        change_impact = data["change_impact"]
        if not isinstance(change_impact, dict):
            errors.append("change_impact: must be an object with level and description")
        else:
            if change_impact.get("level") not in IMPACTS:
                errors.append(f"change_impact.level: must be one of {list(IMPACTS)}")
            description = change_impact.get("description")
            if not (isinstance(description, str) and description.strip()):
                errors.append("change_impact.description: must be a non-empty string")
    findings = data.get("findings")
    if not isinstance(findings, list):
        return [*errors, "findings: must be a list"]

    for i, f in enumerate(findings):
        where = f"findings[{i}]"
        if not isinstance(f, dict):
            errors.append(f"{where}: must be an object")
            continue
        origin = f.get("origin")
        if origin not in ORIGINS:
            errors.append(f"{where}.origin: must be one of {list(ORIGINS)}")
        proof = f.get("proof")
        if proof not in PROOFS:
            errors.append(f"{where}.proof: must be one of {list(PROOFS)}")
        if origin == "claim" and proof == "traced":
            errors.append(
                f"{where}.proof: must be reproduced for origin claim, "
                "a claim is confirmed only by command output"
            )
        reproduction = f.get("reproduction")
        if proof == "reproduced" and not (
            isinstance(reproduction, dict)
            and all(
                isinstance(reproduction.get(key), str) and reproduction[key].strip()
                for key in ("command", "output")
            )
        ):
            errors.append(
                f"{where}.reproduction: required for proof reproduced, "
                "an object with non-empty command and output"
            )
        for key in ("path", "summary", "problem"):
            if not (isinstance(f.get(key), str) and f[key].strip()):
                errors.append(f"{where}.{key}: must be a non-empty string")
        if f.get("impact") not in IMPACTS:
            errors.append(f"{where}.impact: must be one of {list(IMPACTS)}")
        if not (isinstance(f.get("line"), int) and f["line"] >= 1):
            errors.append(f"{where}.line: must be an integer >= 1")
        if f.get("side", "RIGHT") not in SIDES:
            errors.append(f"{where}.side: must be RIGHT or LEFT")
        if origin == "finder" and not (
            _is_str_list(f.get("execution_path")) and f["execution_path"]
        ):
            errors.append(
                f"{where}.execution_path: required for origin finder, one hop per entry"
            )
        if "execution_diagram" in f:
            diagram = f["execution_diagram"]
            if (
                origin != "finder"
                or not isinstance(diagram, str)
                or not diagram.strip()
            ):
                errors.append(
                    f"{where}.execution_diagram: expected a non-empty Mermaid string for origin finder"
                )
        if origin == "claim" and not (_is_str_list(f.get("basis")) and f["basis"]):
            errors.append(
                f"{where}.basis: required for origin claim, one item per entry"
            )
        for key in ("other_locations", "notes"):
            if key in f and not _is_str_list(f[key]):
                errors.append(f"{where}.{key}: must be a list of non-empty strings")
        conditions = f.get("completion_conditions")
        if not (
            isinstance(conditions, list)
            and conditions
            and all(_condition(c) for c in conditions)
        ):
            errors.append(
                f"{where}.completion_conditions: must be a non-empty list of strings or {{text, note}} objects"
            )
    return errors


def _bullets(items: list[str]) -> str:
    """Render items as a Markdown bullet list.

    Args:
        items: Lines to render, one bullet each.
    """
    return "\n".join(f"- {item}" for item in items)


def _conditions(finding: Finding) -> str:
    """Render the completion conditions of a finding as a bullet list.

    Args:
        finding: A validated finding.
    """
    lines: list[str] = []
    for raw in finding["completion_conditions"]:
        normalized = _condition(raw)
        if normalized is None:
            continue
        text, note = normalized
        lines.append(f"- {text}")
        if note:
            lines.append(f"  {note}")
    return "\n".join(lines)


def _reproduction(reproduction: Reproduction) -> str:
    text = f"$ {reproduction['command'].strip()}\n{reproduction['output'].strip()}"
    return _fenced_block("text", text)


def _fenced_block(language: str, text: str) -> str:
    """Use a longer fence than any backtick run inside the block."""
    longest = max((len(run) for run in re.findall(r"`+", text)), default=0)
    fence = "`" * max(3, longest + 1)
    return f"{fence}{language}\n{text}\n{fence}"


def _location(finding: Finding) -> str:
    """Render the finding's location, marking LEFT-side lines.

    Args:
        finding: A validated finding.
    """
    loc = f"`{finding['path']}:{finding['line']}`"
    return f"{loc} (LEFT)" if finding.get("side") == "LEFT" else loc


def _assessment(finding: Finding, language: str, *, badges: bool) -> str:
    """Render the impact and confidence line that follows a finding's heading.

    Args:
        finding: A validated finding.
        language: The output language (``ja`` or ``en``).
        badges: Whether to render SVG ``<picture>`` badges for GitHub.
    """
    impact = finding["impact"]
    confidence = CONFIDENCE[finding["proof"]]
    if badges:
        return (
            f"{_localized_badge('impact', impact, language)} "
            f"{_localized_badge('confidence', confidence, language)}"
        )
    lb = LABELS[language]
    return f"{lb['impact']}: {lb[impact]} / {lb['confidence']}: {lb[confidence]}"


def _localized_badge(kind: str, level: str, language: str) -> str:
    lb = LABELS[language]
    return _badge(f"{kind}-{level}-{language}", f"{lb[kind]}: {lb[level]}")


def _badge(slug: str, alt: str) -> str:
    """Keep the tag on one line so CommonMark parses it as inline HTML."""
    return (
        f'<picture><source media="(prefers-color-scheme: dark)"'
        f' srcset="{BADGE_BASE_URL}/{slug}-dark.svg?sanitize=true">'
        f'<img alt="{alt}"'
        f' src="{BADGE_BASE_URL}/{slug}-light.svg?sanitize=true"></picture>'
    )


def _details(finding: Finding, lb: dict[str, str], fold: bool) -> list[str]:
    """Render the detail fields of a finding, in the order all outputs share.

    The problem, the completion conditions, and the other locations are what
    a fix needs, so they always show. The evidence behind the finding comes
    after them.

    Args:
        finding: A validated finding.
        lb: The labels of the output language.
        fold: Whether to fold the evidence into a collapsed block, for GitHub.
    """
    parts = [
        finding["problem"].strip(),
        f"**{lb['completion_conditions']}**\n\n{_conditions(finding)}",
    ]
    if finding.get("other_locations"):
        locations = ", ".join(f"`{loc}`" for loc in finding["other_locations"])
        parts.append(f"**{lb['other_locations']}**: {locations}")

    if finding["origin"] == "finder":
        label = lb["execution_path"]
        evidence = "\n".join(
            f"{i}. {hop}" for i, hop in enumerate(finding["execution_path"], start=1)
        )
    else:
        label = lb["basis"]
        evidence = _bullets(finding["basis"])
    reproduced = finding["proof"] == "reproduced"
    notes = [f"{lb['notes']}: {note}" for note in finding.get("notes", [])]
    if not fold:
        parts.append(f"**{label}**\n\n{evidence}")
        if reproduced:
            parts.append(
                f"**{lb['reproduction']}**\n\n{_reproduction(finding['reproduction'])}"
            )
        return [*parts, *notes]

    folded = []
    if diagram := finding.get("execution_diagram"):
        folded.append(_fenced_block("mermaid", diagram.strip()))
    folded.append(evidence)
    if reproduced:
        label += lb["and"] + lb["reproduction"].lower()
        folded.append(_reproduction(finding["reproduction"]))
    folded.extend(notes)
    return [
        *parts,
        f"<details>\n<summary>{label}</summary>\n\n"
        + "\n\n".join(folded)
        + "\n\n</details>",
    ]


def render_comments(
    data: Document, findings: list[Finding]
) -> list[dict[str, str | int]]:
    """Build the inline comments payload for post_review.sh.

    Args:
        data: The validated findings document.
        findings: Findings already ordered and numbered by position.

    Returns:
        One entry per finding with path, line, side, and body.
    """
    language = data["language"]
    lb = LABELS[language]
    comments: list[dict[str, str | int]] = []
    for n, f in enumerate(findings, start=1):
        body = "\n\n".join(
            [
                f"{n}: **{f['summary']}**",
                _assessment(f, language, badges=True),
                *_details(f, lb, fold=True),
                "---",
                f"Commented by {data['reviewer']} ({data['model']})",
            ]
        )
        comments.append(
            {
                "path": f["path"],
                "line": f["line"],
                "side": f.get("side", "RIGHT"),
                "body": body,
            }
        )
    return comments


def inline_urls(posted: list[dict[str, str]]) -> dict[int, str]:
    """Map finding numbers to the URLs of their posted inline comments.

    The number is read from the heading render_comments wrote, because the
    comments of a pending review carry no line to match on.

    Args:
        posted: The review comments the GitHub API returned.
    """
    urls: dict[int, str] = {}
    for comment in posted:
        match = _COMMENT_NUMBER.match(comment["body"])
        if match:
            urls[int(match[1])] = comment["html_url"]
    return urls


def _table(
    rows: list[tuple[int, Finding]], urls: dict[int, str], lb: dict[str, str]
) -> str:
    """Render findings as a table whose numbers link to their inline comments.

    Args:
        rows: Findings with their numbers.
        urls: Inline comment URLs by finding number.
        lb: The labels of the output language.
    """
    lines = [
        f"| # | {lb['location']} | {lb['finding']} | {lb['impact']} | {lb['confidence']} |",
        "| --- | --- | --- | --- | --- |",
    ]
    for n, f in rows:
        number = f"[{n}]({urls[n]})" if n in urls else str(n)
        # A pipe or a line break in a cell would end it early.
        summary = " ".join(f["summary"].split()).replace("|", "\\|")
        lines.append(
            f"| {number} | {_location(f)} | {summary}"
            f" | {lb[f['impact']]} | {lb[CONFIDENCE[f['proof']]]} |"
        )
    return "\n".join(lines)


def render_body(
    data: Document,
    findings: list[Finding],
    verdict: str,
    urls: dict[int, str],
    fold: bool,
) -> str:
    """Render the findings table followed by the findings that need their details here.

    This is the review body posted to GitHub (with SVG ``<picture>`` badges and
    folded evidence), and with no URLs and ``fold=False``, the plain-text full
    report shown in the chat.

    Args:
        data: The validated findings document.
        findings: Findings already ordered and numbered by position, the
            highest impact first.
        verdict: APPROVE or REQUEST_CHANGES.
        urls: Inline comment URLs by finding number. A finding missing here
            has no inline comment, so its details follow the table.
        fold: Whether to format for GitHub (SVG ``<picture>`` badges and folded
            evidence) rather than plain text for the chat.

    Returns:
        The Markdown body.
    """
    language = data["language"]
    lb = LABELS[language]
    numbered = list(enumerate(findings, start=1))
    change_impact = data.get("change_impact")
    change_impact_section: list[str] = []
    if change_impact:
        level = change_impact["level"]
        description = change_impact["description"].strip()
        change_impact_section.append(f"## {lb['change_impact']}")
        if fold:
            change_impact_section.extend(
                [_localized_badge("impact", level, language), description]
            )
        else:
            change_impact_section.append(f"{lb[level]}: {description}")
    verdict_body = (
        _badge(f"verdict-{verdict.lower().replace('_', '-')}", verdict)
        if fold
        else verdict
    )
    parts = [
        f"# {data['reviewer']} {lb['title']}",
        f"## {lb['summary']}",
        "\n".join([data["summary"].strip(), *data.get("notes", [])]),
        *change_impact_section,
        f"## {lb['verdict']}",
        verdict_body,
        f"## {lb['findings']}",
        _table(numbered, urls, lb) if numbered else lb["none"],
    ]
    for n, f in numbered:
        if n in urls:
            continue
        heading = lb["finding_heading"].format(number=n)
        parts.extend(
            [
                f"### {heading} {f['summary']}",
                _location(f),
                _assessment(f, language, badges=fold),
                *_details(f, lb, fold),
            ]
        )
    # GitHub links a bare full SHA and displays its short form.
    commit = data["commit"] if fold else f"`{data['commit'][:7]}`"
    parts.append(f"---\n\nReviewed by {data['reviewer']} ({data['model']}) at {commit}")
    return "\n\n".join(parts) + "\n"


def main() -> int:
    """Parse arguments, validate the findings, and write the requested outputs."""
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument(
        "--pr-text", required=True, type=Path, help="file with the PR title and body"
    )
    parser.add_argument("--findings", type=Path, help="findings JSON file")
    parser.add_argument("--out-dir", type=Path, help="directory for the outputs")
    parser.add_argument(
        "--posted",
        type=Path,
        help="review comments the GitHub API returned for the posted inline comments",
    )
    args = parser.parse_args()
    if (args.findings is None) != (args.out_dir is None):
        parser.error("--findings and --out-dir must be given together")
    if args.posted is not None and args.findings is None:
        parser.error("--posted requires --findings")

    try:
        language = detect_language(args.pr_text.read_text(encoding="utf-8"))
    except OSError as exc:
        print(f"{args.pr_text}: {exc}", file=sys.stderr)
        return 2
    if args.findings is None:
        print(language)
        return 0

    try:
        raw: object = json.loads(args.findings.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        print(f"{args.findings}: {exc}", file=sys.stderr)
        return 2
    errors = validate(raw, language)
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 2
    data = cast(Document, raw)

    findings = sorted(
        data["findings"],
        key=lambda f: (
            IMPACTS.index(f["impact"]),
            PROOFS.index(f["proof"]),
            ORIGINS.index(f["origin"]),
        ),
    )
    needs_changes = any(
        f["impact"] == "high"
        or (f["impact"] == "medium" and f["proof"] == "reproduced")
        for f in findings
    )
    verdict = "REQUEST_CHANGES" if needs_changes else "APPROVE"
    args.out_dir.mkdir(parents=True, exist_ok=True)
    if args.posted is None:
        (args.out_dir / "report.md").write_text(
            render_body(data, findings, verdict, {}, fold=False), encoding="utf-8"
        )
        (args.out_dir / "comments.json").write_text(
            json.dumps(render_comments(data, findings), ensure_ascii=False, indent=2)
            + "\n",
            encoding="utf-8",
        )
    else:
        try:
            posted = cast(
                list[dict[str, str]],
                json.loads(args.posted.read_text(encoding="utf-8")),
            )
        except (OSError, ValueError) as exc:
            print(f"{args.posted}: {exc}", file=sys.stderr)
            return 2
        (args.out_dir / "body.md").write_text(
            render_body(data, findings, verdict, inline_urls(posted), fold=True),
            encoding="utf-8",
        )
    print(verdict)
    return 0


if __name__ == "__main__":
    sys.exit(main())
