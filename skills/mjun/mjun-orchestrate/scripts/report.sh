#!/usr/bin/env zsh
# workerの報告ファイルから、workerが止まった理由を出力する。
# workerは、回答や次の依頼を受けた後に、報告を書き直さずに止まることがある。
# そのまま読むと、前に止まったときの `Status:` をもう一度処理してしまう。
# そこで、読んだ報告の内容の値を <run-dir>/reports/<slug>.read に書き、board.sh が次の受領のときにboardの `Report` へ写す。
# 今の報告が `Report` と同じなら、処理済みの報告のままである。
# usage: report.sh <run-dir> <slug>
# 出力: 報告の `Status:` の値。
#       `stale` = 最後に依頼か回答を受領したときから、報告が書き換わっていない。
#       `missing` = 報告ファイルか `Status:` の行が無い。
# exit: 0 = 出力した、2 = 使い方の誤り
set -euo pipefail

(($# == 2)) && [[ -f $1/board.md ]] || {
    print -u2 "usage: ${0:t} <run-dir> <slug>"
    exit 2
}
run_dir=$1 task=$2
source ${0:A:h}/tasks.sh

report=$run_dir/reports/$task.md
if [[ ! -f $report ]]; then
    print missing
    exit 0
fi
sum=$(cksum <$report)
if [[ $sum == ${field[$task,Report]:-} ]]; then
    print stale
    exit 0
fi
print -r -- $sum >$run_dir/reports/$task.read
value=$(sed -n '/^Status: */{s///;p;q;}' $report)
print -r -- ${value:-missing}
