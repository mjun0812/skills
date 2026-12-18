#!/usr/bin/env zsh
# 全検査を通った変更をcommitし、検査のファイルを採用済みにして、progress.mdの完了条件の状態を書き直す。
# usage: commit_checked.sh [--remaining <番号,...>] [--review-only <番号,...>] <worktree> <run-dir> <message-file>
#   --remaining: 満たしていない完了条件の番号 (HANDOFFのREMAINING)。それ以外を 済 にする
#   --review-only: 自動の検査で確かめられない完了条件の番号。状態に review-only を添える
# exit: 0 = commitした、1 = commit messageに内部の識別子がある (commitは済んでいる。git commit --amend で直す)、2 = 使い方の誤り
set -euo pipefail

o_remaining=()
o_review=()
zparseopts -D -E -- -remaining:=o_remaining -review-only:=o_review
(($# == 3)) || {
    print -u2 "usage: ${0:t} [--remaining <番号,...>] [--review-only <番号,...>] <worktree> <run-dir> <message-file>"
    exit 2
}
worktree=${1:A}
run=${2:A}
message=${3:A}
[[ -f $message && -f $run/progress.md ]] || {
    print -u2 "${0:t}: message-fileまたは$run/progress.mdが見つかりません"
    exit 2
}

cd "$worktree"
git add -A
git commit -q -F "$message"
git --no-pager log -1 --format='commit: %h %s'
git --no-pager diff --shortstat HEAD~1 HEAD

cp "$run/checks.txt" "$run/checks.adopted.txt"
REMAINING=",${o_remaining[2]:-}," REVIEW=",${o_review[2]:-}," awk '
    BEGIN { gsub(/ /, "", ENVIRON["REMAINING"]); gsub(/ /, "", ENVIRON["REVIEW"]) }
    /^[0-9]+\. / { n = $1; sub(/\./, "", n) }
    /^   - 状態: / {
        state = index(ENVIRON["REMAINING"], "," n ",") ? "未" : "済"
        if (index(ENVIRON["REVIEW"], "," n ",")) state = state " (review-only)"
        print "   - 状態: " state
        next
    }
    { print }
' "$run/progress.md" >"$run/progress.md.new"
mv "$run/progress.md.new" "$run/progress.md"
print -r -- "完了条件: 済 $(grep -c '^   - 状態: 済' "$run/progress.md")件、未 $(grep -c '^   - 状態: 未' "$run/progress.md")件"

zsh "${0:A:h}/check_internal_ids.sh" log HEAD~1..HEAD
