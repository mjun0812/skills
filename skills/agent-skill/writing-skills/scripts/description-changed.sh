#!/usr/bin/env bash
# Report whether the frontmatter `description` of each SKILL.md differs from a git ref.
#
# Usage:
#   description-changed.sh [--base <ref>] <SKILL.md|skill-dir>...
#
# Output: one line per skill: "<CHANGED|UNCHANGED|NEW>\t<path>".
# NEW means the file does not exist at the ref. The default ref is HEAD,
# so uncommitted edits count. Pass the branch point to include committed ones.

set -euo pipefail

BASE=HEAD
TARGETS=()

while [[ $# -gt 0 ]]; do
    case "$1" in
    --base)
        BASE="$2"
        shift 2
        ;;
    -h | --help)
        sed -n '2,9p' "$0"
        exit 0
        ;;
    *)
        TARGETS+=("$1")
        shift
        ;;
    esac
done

if [[ ${#TARGETS[@]} -eq 0 ]]; then
    echo "usage: $0 [--base <ref>] <SKILL.md|skill-dir>..." >&2
    exit 2
fi

# Print the description field as written, including the continuation lines of a block scalar.
description() {
    awk '
        NR == 1 && $0 == "---" { infm = 1; next }
        infm && $0 == "---" { exit }
        infm && /^description:/ { indesc = 1; print; next }
        indesc && /^[ \t]/ { print; next }
        { indesc = 0 }
    '
}

for target in "${TARGETS[@]}"; do
    file="$target"
    [[ -d $file ]] && file="$file/SKILL.md"
    dir="$(dirname "$file")"
    # Fail here on a missing repository or ref, so that NEW below only means a missing file.
    git -C "$dir" rev-parse --verify --quiet "$BASE^{commit}" > /dev/null
    if ! old="$(git -C "$dir" show "$BASE:./$(basename "$file")" 2> /dev/null)"; then
        printf '%s\t%s\n' "NEW" "$file"
    elif [[ "$(description <<< "$old")" == "$(description < "$file")" ]]; then
        printf '%s\t%s\n' "UNCHANGED" "$file"
    else
        printf '%s\t%s\n' "CHANGED" "$file"
    fi
done
