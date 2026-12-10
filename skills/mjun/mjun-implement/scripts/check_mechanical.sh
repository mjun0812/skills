#!/usr/bin/env zsh
# worktreeの変更を、判断の要らない項目で確かめる。reviewerと親が同じ結果を読むので、毎回同じ答えが出るものだけをここに置く。
# 見るもの: 保護された検査ファイルのハッシュ、足した行のTODO類、内部の識別子、secrets。
# usage:
#   check_mechanical.sh <worktree> <base> [--protected <sha256-file>] [--out <file>]
#   <base>: 比べる相手。taskの未commitの変更ならHEAD、branch全体ならbase branch
#   --protected: `shasum -a 256`の出力形式のファイル (worktreeのrootからのパス)
#   --out: 結果を書き出すファイル (標準出力にも出す)
# exit: 0 = 問題なし、1 = 問題あり、2 = 使い方の誤り
set -uo pipefail

o_protected=() o_out=()
zparseopts -D -E -- -protected:=o_protected -out:=o_out
(($# == 2)) || {
    print -u2 "usage: ${0:t} <worktree> <base> [--protected <sha256-file>] [--out <file>]"
    exit 2
}
wt=${1:A}
base=$2
protected=${o_protected[2]:-}
out=${o_out[2]:-}
[[ -n $protected ]] && protected=${protected:A}
ids=${0:A:h}/check_internal_ids.sh
cd "$wt" || exit 2
git rev-parse --verify --quiet "$base^{commit}" >/dev/null || {
    print -u2 "${0:t}: $base が無い"
    exit 2
}

changed=$({
    git --no-pager diff --name-only --no-renames "$base"
    git ls-files --others --exclude-standard
} | sort -u)
failed=0
details=""

# 保護された検査ファイル
if [[ -n $protected ]]; then
    bad=$(shasum -a 256 -c "$protected" 2>/dev/null | awk '!/: OK$/ { sub(/: [^:]*$/, ""); print }')
    if [[ -z $bad ]]; then
        r_check="UNCHANGED"
    else
        r_check="MODIFIED (${bad//$'\n'/, })"
        failed=1
    fi
else
    r_check="N/A"
fi

# 足した行 ("<file>:<line>\t<本文>")。差分の新しい側の行番号と、未追跡のファイルの全行
added=$({
    git --no-pager diff --no-ext-diff --no-color -U0 "$base" | awk '
        /^\+\+\+ / { file = substr($0, 7); next }
        /^@@ / { split($3, a, ","); line = substr(a[1], 2) + 0; next }
        /^\+/ { print file ":" line "\t" substr($0, 2); line++ }'
    git ls-files --others --exclude-standard | while IFS= read -r f; do
        grep -Iq . "$f" 2>/dev/null || continue
        awk -v f="$f" '{ print f ":" FNR "\t" $0 }' "$f"
    done
})

todo=$(print -r -- "$added" | awk -F '\t' '$2 ~ /(^|[^A-Za-z])(TBD|TODO|FIXME|HACK)([^A-Za-z]|$)/ { print $1 }')
if [[ -z $todo ]]; then
    r_todo="CLEAN"
else
    r_todo=$(print -r -- "$todo" | grep -c .)
    details+="TODO grep: ${todo//$'\n'/, }"$'\n'
    failed=1
fi

if idout=$(zsh "$ids" diff "$base"); then
    r_ids="CLEAN"
else
    found=$(print -r -- "$idout" | tail -n +2)
    r_ids=$(print -r -- "$found" | grep -c .)
    details+="Internal refs grep:"$'\n'"$found"$'\n'
    failed=1
fi

# secrets: 変更して残っているファイルを、gitleaksで1つずつ見る
if command -v gitleaks >/dev/null; then
    leaks=$(print -r -- "$changed" | while IFS= read -r f; do
        [[ -f $f ]] || continue
        gitleaks dir --no-banner --redact --log-level error --report-format csv --report-path - "$f" 2>/dev/null |
            awk -F ',' 'NR > 1 { print $3 ":" $7 " (" $1 ")" }'
    done)
    if [[ -z $leaks ]]; then
        r_secrets="CLEAN"
    else
        r_secrets=$(print -r -- "$leaks" | grep -c .)
        details+="Secrets grep: ${leaks//$'\n'/, }"$'\n'
        failed=1
    fi
else
    r_secrets="NOT_RUN (gitleaksが無い)"
fi

result="## Mechanical Checks
- Check files: $r_check
- TODO grep: $r_todo
- Internal refs grep: $r_ids
- Secrets grep: $r_secrets"
[[ -n $details ]] && result+=$'\n\n'"${details%$'\n'}"
print -r -- "$result"
[[ -n $out ]] && print -r -- "$result" >"$out"
exit $failed
