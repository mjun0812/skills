#!/usr/bin/env bash
# Retire the earlier reviews this skill posted on a PR once a new review
# replaces them.
#
# Usage:
#   retire_my_reviews.sh \
#     --repo <owner/repo> \
#     --pr <number> \
#     --review-id <id> [--review-id <id>]...
#
# Behavior:
#   - Folds the reviews as outdated, and dismisses the ones that approved or
#     requested changes. GitHub refuses to dismiss a review posted as a
#     comment, such as a self review.
#   - Leaves the reviews the user wrote by hand as they are, because the new
#     review does not check whether their findings were fixed.
#   - Touches exactly the review IDs passed with --review-id. Pass IDs captured
#     before posting the replacement review so that the new one stays intact.
#
# On success, prints "Dismissed <n> and folded <m> review(s)." to stderr.

set -euo pipefail

REPO=""
PR=""
REVIEW_IDS=()

while [[ $# -gt 0 ]]; do
    case "$1" in
    --repo)
        REPO="$2"
        shift 2
        ;;
    --pr)
        PR="$2"
        shift 2
        ;;
    --review-id)
        REVIEW_IDS+=("$2")
        shift 2
        ;;
    *)
        echo "Unknown argument: $1" >&2
        exit 2
        ;;
    esac
done

if [[ -z $REPO || -z $PR || ${#REVIEW_IDS[@]} -eq 0 ]]; then
    echo "Missing required argument: --repo, --pr and at least one --review-id are required" >&2
    exit 2
fi

DISMISSED_COUNT=0
FOLDED_COUNT=0
for review_id in "${REVIEW_IDS[@]}"; do
    # The footer render_review.py writes marks the reviews this skill posted.
    IFS=$'\t' read -r state node_id is_ours < <(
        gh api "repos/${REPO}/pulls/${PR}/reviews/${review_id}" \
            --jq '[.state, .node_id, (.body | test("Reviewed by .+ at [0-9a-f]{40}"))] | @tsv'
    )
    [[ $is_ours == true ]] || continue
    if [[ $state == APPROVED || $state == CHANGES_REQUESTED ]]; then
        gh api -X PUT \
            "repos/${REPO}/pulls/${PR}/reviews/${review_id}/dismissals" \
            -f message="Superseded by new review" > /dev/null
        DISMISSED_COUNT=$((DISMISSED_COUNT + 1))
    fi
    # shellcheck disable=SC2016 # GraphQL variable, not a shell expansion.
    gh api graphql \
        -f query='mutation($id: ID!) {
          minimizeComment(input: {subjectId: $id, classifier: OUTDATED}) {
            minimizedComment { isMinimized }
          }
        }' \
        -f id="$node_id" > /dev/null
    FOLDED_COUNT=$((FOLDED_COUNT + 1))
done

echo "Dismissed ${DISMISSED_COUNT} and folded ${FOLDED_COUNT} review(s)." >&2
