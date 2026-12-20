#!/usr/bin/env zsh
# 全検査: 検査のファイルと機械的な確認を実行し、親が判断するものだけを出力する。
# usage: full_checks.sh <worktree> <run-dir> <name> <base-branch>
#   実行するもの: run_checks.sh <worktree> <run-dir> <name> <run-dir>/checks.txt と
#                check_mechanical.sh <worktree> <base-branch> --out <run-dir>/mechanical.md
#   出力: 成功しなかった検査の行、機械的な確認の検出、検査を弱める候補の有無、
#         検査の行 (# <番号> と、すぐ次の行のコマンド) が無い完了条件、採用済みの検査 (checks.adopted.txt) から消えた行
# exit: 0 = すべて成功、1 = 失敗あり、2 = 使い方の誤り、
#       3 = 検査は成功したが、検査の行が無い完了条件か、採用済みの検査から消えた行がある
set -uo pipefail

(($# == 4)) || {
    print -u2 "usage: ${0:t} <worktree> <run-dir> <name> <base-branch>"
    exit 2
}
worktree=${1:A}
run=${2:A}
name=$3
base=$4
here=${0:A:h}
[[ -f $run/checks.txt && -f $run/progress.md ]] || {
    print -u2 "${0:t}: $run にchecks.txtまたはprogress.mdがありません"
    exit 2
}

failed=0
summary=$(zsh "$here/run_checks.sh" "$worktree" "$run" "$name" "$run/checks.txt")
code=$?
((code == 2)) && exit 2
((code)) && failed=1
total=$(print -r -- "$summary" | grep -c '^- ')
bad=$(print -r -- "$summary" | grep '^- ' | grep -v -e '^- PASS ' -e '^- CACHED (PASS) ')
print -r -- "検査: ${total}件、成功しなかったもの $(print -rn -- "$bad" | grep -c .)件 → $run/checks/$name/summary.md"
[[ -n $bad ]] && print -r -- "$bad"

mechanical=$(zsh "$here/check_mechanical.sh" "$worktree" "$base" --out "$run/mechanical.md")
code=$?
((code == 2)) && exit 2
if ((code)); then
    failed=1
    print -r -- "$mechanical"
else
    print -r -- "機械的な確認: 検出なし → $run/mechanical.md"
    grep -q '^## Weakened Check Candidates' "$run/mechanical.md" && print -r -- "検査を弱める候補あり (レビューで判断する) → $run/mechanical.md"
fi

# 検査のある完了条件の番号を集める。番号だけの行 (`# 3` や `# 3, 4`) のうち、すぐ次の行が実行されるコマンドであるものだけを数える。
# 説明のコメントに含まれる数字と、コマンドが続かない番号の行は、検査が無くても番号だけで通ってしまうので数えない
covered=$(awk '
    /^#[[:space:]]*[0-9]+([[:space:]]*,[[:space:]]*[0-9]+)*[[:space:]]*$/ { numbers = $0; next }
    numbers != "" && !/^#/ && !/^[[:space:]]*$/ { print numbers }
    { numbers = "" }' "$run/checks.txt" | grep -oE '[0-9]+' | sort -u)
missing=$(grep -oE '^[0-9]+\. ' "$run/progress.md" | tr -d '. ' | sort -u | comm -23 - <(print -r -- "$covered") | sort -n)
removed=$(diff "$run/checks.adopted.txt" "$run/checks.txt" | grep '^<')
[[ -n $missing ]] && print -r -- "検査の行が無い完了条件: ${missing//$'\n'/, }"
[[ -n $removed ]] && print -r -- "採用済みの検査から消えた行:"$'\n'"$removed"

((failed)) && exit 1
[[ -n $missing || -n $removed ]] && exit 3
exit 0
