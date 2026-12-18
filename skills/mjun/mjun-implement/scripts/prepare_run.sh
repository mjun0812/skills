#!/usr/bin/env zsh
# 受け渡しディレクトリ <run-dir> を作り、SubAgentへ渡すファイルをそろえる。
# usage: prepare_run.sh [--conditions <file>] <repo-root> <worktree> <source> [<検証コマンド>...]
#   <run-dir>: <repo-root>/.mjun/runs/<worktreeのbranch>
#   標準入力: progress.mdの実装方針に書く文
#   --conditions: 完了条件を1行に1件書いたファイル。<source>に「## 完了条件」のchecklistが無いときに渡す
#   置くもの:
#     <role>-prompt.md   手順のテンプレートに、そのroleの原則をつなげたもの
#     common.md、contract.md (<source>のfrontmatterより後)、kind-<kind>.md、principles/
#     checks.txt、checks.adopted.txt   検証コマンド。1行に1コマンド
#     progress.md   実装方針、番号を振った完了条件、検査のファイルと実行コマンド
#     verify.md     verifierに渡す完了条件と置き場所
# exit: 0 = 作成した、2 = 使い方の誤り
set -euo pipefail

o_cond=()
zparseopts -D -E -- -conditions:=o_cond
(($# >= 3)) || {
    print -u2 "usage: ${0:t} [--conditions <file>] <repo-root> <worktree> <source> [<検証コマンド>...]"
    exit 2
}
repo=${1:A}
worktree=${2:A}
source=${3:A}
shift 3
skill=${0:A:h:h}
principles=$skill/../mjun-principles
[[ -d $worktree && -f $source ]] || {
    print -u2 "${0:t}: worktreeまたはsourceが見つかりません"
    exit 2
}
branch=$(git -C "$worktree" branch --show-current)
run=$repo/.mjun/runs/$branch
evidence=$repo/.mjun/evidence/$branch
mkdir -p "$run"/{principles,implementer,reviewer,verifier,debugger} "$evidence"

kind=$(awk 'NR == 1 && $0 != "---" { exit } NR > 1 && $0 == "---" { exit } $1 == "kind:" { print $2 }' "$source")
awk 'NR == 1 && $0 == "---" { skip = 1; next } skip && $0 == "---" { skip = 0; next } !skip' "$source" >"$run/contract.md"

# implementerには索引を渡す。どの原則が当てはまるかは作業ごとに違い、全部の本文をつなげても実装の結果は変わらなかった。
# reviewerには、動作の誤りを見つけるのに使う原則だけを渡す。構造や書き方の原則を渡すと、動作に関わらない指摘が増える。
typeset -A role_principles=(
    reviewer "boundary-discipline make-operations-idempotent separate-before-serializing-shared-state test-behavior-not-implementation fix-root-causes"
    verifier "prove-it-works"
    debugger "redesign-from-first-principles fix-root-causes attack-the-premise"
)
# 計測値を扱わない作業には関係しない
[[ $kind == perf ]] && role_principles[reviewer]+=" explain-the-number"
{
    cat "$skill/templates/implementer-prompt.md"
    sed '1,/^---$/d' "$principles/SKILL.md"
} >"$run/implementer-prompt.md"
for role in ${(k)role_principles}; do
    cat "$skill/templates/$role-prompt.md" "$principles/principles/"${=^role_principles[$role]}.md >"$run/$role-prompt.md"
done
cp "$skill/templates/common.md" "$run/"
cp "$principles/principles/"*.md "$run/principles/"
[[ -n $kind && -f $skill/templates/kind-$kind.md ]] && cp "$skill/templates/kind-$kind.md" "$run/"

print -rl -- "$@" >"$run/checks.txt"
cp "$run/checks.txt" "$run/checks.adopted.txt"

if ((${#o_cond})); then
    conditions=("${(@f)$(grep -v '^[[:space:]]*$' "${o_cond[2]}")}")
else
    conditions=("${(@f)$(awk '/^## / { on = ($0 == "## 完了条件") } on && sub(/^- \[[ xX]\] /, "")' "$run/contract.md")}")
fi
((${#conditions} && ${#conditions[1]})) || {
    print -u2 "${0:t}: sourceに「## 完了条件」のchecklistがありません。受け入れ基準を、文を変えずに1行に1件書いたファイルを --conditions で渡してください"
    exit 2
}

approach="(なし)"
[[ -t 0 ]] || approach=$(cat)
{
    print -r -- "# Progress"$'\n\n'"## 実装方針"$'\n\n'"$approach"$'\n\n'"## 完了条件"$'\n'
    print -r -- "状態は 未 か 済。自動の検査で確かめられない完了条件には review-only を添える。"$'\n'
    for i in {1..${#conditions}}; do
        print -r -- "$i. ${conditions[$i]}"$'\n'"   - 状態: 未"
    done
    print -r -- $'\n'"## 採用済みのCHECK_FILES"$'\n\n'"none"$'\n\n'"## 検査"$'\n'
    print -r -- "- 検査のファイル: $run/checks.txt (先頭は検証コマンド。完了条件ごとのコマンドは、\`# <番号>\` の行に続けて足す)"
    print -r -- "- 実行コマンド: \`zsh $skill/scripts/run_checks.sh $worktree $run implement $run/checks.txt\`"
    print -r -- "- 要約: $run/checks/implement/summary.md"
    print -r -- $'\n'"## Implementation Notes"$'\n\n'"(なし)"
} >"$run/progress.md"

{
    print -r -- "# Verify"$'\n\n'"## 完了条件"$'\n'
    for i in {1..${#conditions}}; do
        print -r -- "$i. ${conditions[$i]}"
    done
    print -r -- $'\n'"## 置き場所"$'\n'
    print -r -- "- 検証手順: $repo/.mjun/verify/README.md (このファイルが無ければ、起動方法を自分で調べる)"
    print -r -- "- 一時データ: $run/verifier/"
    print -r -- "- 証拠: $evidence/"
    print -r -- "- 結果のファイル: $evidence/results.tsv"
    print -r -- "- 検査のファイル: $run/checks.txt (確かめ方の手がかり。検査が通ることは証明にしない)"
} >"$run/verify.md"

print -r -- "run-dir: $run"
print -r -- "branch: $branch${kind:+ / kind: $kind}"
print -r -- "完了条件: ${#conditions}件 / 検証コマンド: ${#@}件"
