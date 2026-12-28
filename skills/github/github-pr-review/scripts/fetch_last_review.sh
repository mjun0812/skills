#!/usr/bin/env bash
# Print the last review this skill posted on a PR as the authenticated user,
# with every finding that the next review has to recheck.
#
# Usage:
#   fetch_last_review.sh --repo <owner/repo> --pr <number> \
#     --prior-findings <output of fetch_prior_findings.sh>
#
# Output: null without such a review, otherwise a JSON object:
#   {"commit": sha the review covered, "baseline": sha the PR started at then, or null, "url", "body", "threads": [prior findings]}
# threads holds the findings of that review and any older finding of this skill
# whose thread is unresolved, for example because someone reopened it.
# The body carries the details of findings that got no inline comment, so the
# threads alone do not hold every finding.

set -euo pipefail

REPO=""
PR=""
PRIOR_FINDINGS=""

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
    --prior-findings)
        PRIOR_FINDINGS="$2"
        shift 2
        ;;
    *)
        echo "Unknown argument: $1" >&2
        exit 2
        ;;
    esac
done

if [[ -z $REPO || -z $PR || -z $PRIOR_FINDINGS ]]; then
    echo "Missing required argument: --repo, --pr and --prior-findings are required" >&2
    exit 2
fi

VIEWER="$(gh api user --jq .login)"

# The footer render_review.py writes tells this skill's reviews from the ones
# the user wrote by hand.
gh api "repos/${REPO}/pulls/${PR}/reviews?per_page=100" --paginate --jq '.[]' |
    jq -s --arg viewer "$VIEWER" --slurpfile prior "$PRIOR_FINDINGS" '
        map(select(.user.login == $viewer and .state != "PENDING")
            | . as $review
            | .body
            | capture("Reviewed by .+ at (?<commit>[0-9a-f]{40})( from (?<baseline>[0-9a-f]{40}))?\\s*$")
            | . + {id: $review.id, url: $review.html_url, body: $review.body})
        | last
        | if . == null then null
          else . as $last
            | {commit, baseline, url, body, threads: [$prior[0][] | select(.review_id == $last.id or (.by_skill and (.is_resolved | not)))]}
          end
    '
