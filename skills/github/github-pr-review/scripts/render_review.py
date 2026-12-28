#!/usr/bin/env python
"""Render a review report, inline comments, and review body from a findings JSON file.

Usage:
    render_review.py --pr-text <pr.md>
    render_review.py --pr-text <pr.md> --findings <findings.json> --out-dir <dir>
    render_review.py --pr-text <pr.md> --findings <findings.json> --out-dir <dir> \
        --posted <posted.json>

<pr.md> holds the PR title and body. Without --findings, prints the output
language (ja or en) decided from it. With --findings, writes <dir>/report.md
and <dir>/comments.json. report.md is the chat report: the conclusion, then
the findings without evidence. The inline comments in comments.json fold the
evidence. Adding --posted writes <dir>/body.md with a badge for the verdict and
a plain-text table that links to the inline comments in <posted.json>. Findings
without posted comments keep their details in the body, including their folded
evidence.

Each run prints the verdict to stdout: REQUEST_CHANGES with one or more
findings, otherwise APPROVE. Validation errors, including a language that does
not match the PR text, are printed to stderr, one per line, with exit code 2.

The findings JSON is documented in references/findings.md. Every layout
decision (ordering, numbering, field labels, footers) lives here so the
report, the inline comments, and the review body cannot disagree on them.
"""

import argparse
import json
import re
import sys
from pathlib import Path
from typing import NotRequired, TypedDict, cast

ORIGINS = ("finder", "claim")
PROOFS = ("reproduced", "traced")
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
    summary: str
    problem: str
    execution_path: NotRequired[list[str]]
    execution_diagram: NotRequired[str]
    basis: NotRequired[list[str]]
    other_locations: NotRequired[list[str]]
    notes: NotRequired[list[str]]
    previous_url: NotRequired[str]
    completion_conditions: list[str | Condition]


class Document(TypedDict):
    """The findings document, validated before rendering."""

    language: str
    reviewer: str
    model: str
    commit: str
    baseline: str
    summary: str
    notes: NotRequired[list[str]]
    findings: list[Finding]


LABELS = {
    "ja": {
        "verdict": "判定",
        "findings": "指摘事項",
        "none": "なし",
        "finding_heading": "指摘{number}.",
        "location": "場所",
        "finding": "指摘",
        "execution_path": "発生経路",
        "basis": "根拠",
        "reproduction": "再現",
        "and": "と",
        "other_locations": "他の該当箇所",
        "notes": "補足",
        "completion_conditions": "完了条件",
        "count": "指摘が{count}件あります。",
        "no_findings": "指摘はありません。",
        "same_problem": "同じ問題",
        "unfixed": "前回から未修正",
        "previous": "[前回の指摘]({url})が、まだ直っていません。",
        "target": "対象",
    },
    "en": {
        "verdict": "Verdict",
        "findings": "Findings",
        "none": "N/A",
        "finding_heading": "Finding {number}.",
        "location": "Location",
        "finding": "Finding",
        "execution_path": "Execution path",
        "basis": "Basis",
        "reproduction": "Reproduction",
        "and": " and ",
        "other_locations": "Other locations",
        "notes": "Notes",
        "completion_conditions": "Completion condition",
        "count": "Findings: {count}.",
        "no_findings": "No findings.",
        "same_problem": "Same problem",
        "unfixed": "not fixed since the last review",
        "previous": "The [previous finding]({url}) has not been fixed yet.",
        "target": "Reviewed commit",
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
    for key in ("reviewer", "model", "commit", "baseline", "summary"):
        if not (isinstance(data.get(key), str) and data[key].strip()):
            errors.append(f"{key}: must be a non-empty string")
    if "notes" in data and not _is_str_list(data["notes"]):
        errors.append("notes: must be a list of non-empty strings")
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
        if "previous_url" in f and not (
            isinstance(f["previous_url"], str) and f["previous_url"].strip()
        ):
            errors.append(f"{where}.previous_url: must be a non-empty string")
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


def _badge(slug: str, alt: str) -> str:
    """Keep the tag on one line so CommonMark parses it as inline HTML."""
    return (
        f'<picture><source media="(prefers-color-scheme: dark)"'
        f' srcset="{BADGE_BASE_URL}/{slug}-dark.svg?sanitize=true">'
        f'<img alt="{alt}"'
        f' src="{BADGE_BASE_URL}/{slug}-light.svg?sanitize=true"></picture>'
    )


def _details(finding: Finding, lb: dict[str, str]) -> list[str]:
    """Render the detail fields of a finding for GitHub.

    The problem, the completion conditions, and the other locations are what
    a fix needs, so they always show. The evidence behind the finding comes
    after them in a collapsed block.

    Args:
        finding: A validated finding.
        lb: The labels of the output language.
    """
    parts = []
    if "previous_url" in finding:
        parts.append(lb["previous"].format(url=finding["previous_url"]))
    parts += [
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

    folded = []
    if diagram := finding.get("execution_diagram"):
        folded.append(_fenced_block("mermaid", diagram.strip()))
    folded.append(evidence)
    if finding["proof"] == "reproduced":
        label += lb["and"] + lb["reproduction"].lower()
        folded.append(_reproduction(finding["reproduction"]))
    folded.extend(f"{lb['notes']}: {note}" for note in finding.get("notes", []))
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
    lb = LABELS[data["language"]]
    comments: list[dict[str, str | int]] = []
    for n, f in enumerate(findings, start=1):
        body = "\n\n".join(
            [
                f"{n}: **{f['summary']}**",
                *_details(f, lb),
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
        f"| # | {lb['location']} | {lb['finding']} |",
        "| --- | --- | --- |",
    ]
    for n, f in rows:
        number = f"[{n}]({urls[n]})" if n in urls else str(n)
        # A pipe or a line break in a cell would end it early.
        summary = " ".join(f["summary"].split()).replace("|", "\\|")
        if "previous_url" in f:
            summary += f" (**{lb['unfixed']}**)"
        lines.append(f"| {number} | {_location(f)} | {summary} |")
    return "\n".join(lines)


def render_report(data: Document, findings: list[Finding]) -> str:
    """Render the chat report, conclusion first and each finding in one place.

    Args:
        data: The validated findings document.
        findings: Findings already ordered and numbered by position, which are
            the numbers of the inline comments.

    Returns:
        The Markdown report.
    """
    language = data["language"]
    lb = LABELS[language]
    conclusion = (
        lb["count"].format(count=len(findings)) if findings else lb["no_findings"]
    )
    parts = [f"**{conclusion}**", *data.get("notes", [])]

    for n, f in enumerate(findings, start=1):
        conditions = _sentences(f["completion_conditions"], language)
        lines = [
            f"**{n}. {f['summary']}**"
            + (f" ({lb['unfixed']})" if "previous_url" in f else ""),
            _location(f),
            f["problem"].strip(),
            f"→ **{lb['completion_conditions']}**: {conditions}",
        ]
        if f.get("other_locations"):
            locations = ", ".join(f"`{loc}`" for loc in f["other_locations"])
            lines.append(f"{lb['same_problem']}: {locations}")
        lines.extend(f"{lb['notes']}: {note}" for note in f.get("notes", []))
        parts.append("\n".join(lines))

    parts.append(f"{lb['target']}: `{data['commit'][:7]}`")
    return "\n\n".join(parts) + "\n"


def _sentences(conditions: list[str | Condition], language: str) -> str:
    """Join completion conditions, with their notes, into one line."""
    stop, space = ("。", "") if language == "ja" else (".", " ")
    sentences = []
    for raw in conditions:
        texts = [raw] if isinstance(raw, str) else [raw["text"], raw.get("note", "")]
        sentences.extend(t.strip().rstrip("。.") + stop for t in texts if t.strip())
    return space.join(sentences)


def render_body(
    data: Document,
    findings: list[Finding],
    verdict: str,
    urls: dict[int, str],
) -> str:
    """Render the findings table followed by the findings that need their details here.

    This is the review body posted to GitHub, with an SVG ``<picture>`` badge for
    the verdict and folded evidence.

    Args:
        data: The validated findings document.
        findings: Findings already ordered and numbered by position.
        verdict: APPROVE or REQUEST_CHANGES.
        urls: Inline comment URLs by finding number. A finding missing here
            has no inline comment, so its details follow the table.

    Returns:
        The Markdown body.
    """
    lb = LABELS[data["language"]]
    numbered = list(enumerate(findings, start=1))
    parts = [
        "# PR Review",
        "\n".join([data["summary"].strip(), *data.get("notes", [])]),
        f"## {lb['verdict']}",
        _badge(f"verdict-{verdict.lower().replace('_', '-')}", verdict),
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
                *_details(f, lb),
            ]
        )
    # GitHub links a bare full SHA and displays its short form. The next review
    # reads both from here to decide its range (fetch_last_review.sh).
    parts.append(
        f"---\n\nReviewed by {data['reviewer']} ({data['model']})"
        f" at {data['commit']} from {data['baseline']}"
    )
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
        key=lambda f: (PROOFS.index(f["proof"]), ORIGINS.index(f["origin"])),
    )
    verdict = "REQUEST_CHANGES" if findings else "APPROVE"
    args.out_dir.mkdir(parents=True, exist_ok=True)
    if args.posted is None:
        (args.out_dir / "report.md").write_text(
            render_report(data, findings), encoding="utf-8"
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
            render_body(data, findings, verdict, inline_urls(posted)),
            encoding="utf-8",
        )
    print(verdict)
    return 0


if __name__ == "__main__":
    sys.exit(main())
