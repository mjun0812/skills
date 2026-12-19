#!/usr/bin/env zsh
# verifierの結果のファイルを、verifierに渡した完了条件と照らす。
# usage: check_verification.sh <worktree> <run-dir> <番号,...>
#   <番号,...>: verifierに渡した完了条件の番号。コンマ区切り
#   結果のファイル: <run-dir>/verify.md の「結果のファイル」にあるパス。1行に1件で、タブ区切りの
#     <完了条件の番号> <PASS | FAIL | INCONCLUSIVE> <証拠のファイル> <確かめ方と結果の要点>
#   出力: 判定ごとの件数、PASSでない行、結果の無い完了条件、証拠のファイルが無いPASS、worktreeに残った未commitのファイル
# exit: 0 = 渡した完了条件がすべてPASSで証拠がある、1 = それ以外、2 = 使い方の誤り
set -uo pipefail

(($# == 3)) || {
    print -u2 "usage: ${0:t} <worktree> <run-dir> <番号,...>"
    exit 2
}
worktree=${1:A}
run=${2:A}
results=$(sed -n 's/^- 結果のファイル: //p' "$run/verify.md")
[[ -f $results ]] || {
    print -r -- "結果のファイルが無い: $results"
    exit 1
}

failed=0
for verdict in PASS FAIL INCONCLUSIVE; do
    print -rn -- "$verdict $(awk -F '\t' -v v=$verdict '$2 == v' "$results" | grep -c .)  "
done
print
notpass=$(awk -F '\t' '$2 != "PASS"' "$results")
missing=$(print -rl -- ${(s:,:)3// /} | sort -u | comm -23 - <(cut -f 1 "$results" | sort -u) | sort -n)
noevidence=$(awk -F '\t' '$2 == "PASS" { print $1 "\t" $3 }' "$results" | while IFS=$'\t' read -r n file; do
    [[ -n $file && -f $file ]] || print -r -- "$n ($file)"
done)
leftover=$(git -C "$worktree" status --porcelain)
[[ -n $notpass ]] && print -r -- "PASSでない完了条件:"$'\n'"$notpass" && failed=1
[[ -n $missing ]] && print -r -- "結果の無い完了条件 (INCONCLUSIVEとして扱う): ${missing//$'\n'/, }" && failed=1
[[ -n $noevidence ]] && print -r -- "証拠のファイルが無いPASS (INCONCLUSIVEとして扱う): ${noevidence//$'\n'/, }" && failed=1
[[ -n $leftover ]] && print -r -- "worktreeに残った未commitのファイル:"$'\n'"$leftover"
print -r -- "結果のファイル: $results"
exit $failed
