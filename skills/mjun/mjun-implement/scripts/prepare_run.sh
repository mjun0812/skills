#!/usr/bin/env zsh
# 受け渡しディレクトリ <run-dir> を作り、SubAgentへ渡すファイルをそろえる。
# usage: prepare_run.sh [--conditions <file>] [--defer <保留する依頼>]... <repo-root> <worktree> <source> [<検証コマンド>...]
#   <run-dir>: <repo-root>/.mjun/runs/<worktreeのbranch>
#   --defer: 依頼文にだけある追加機能 (複数指定可)。完了条件から分けてreviewerに渡す
#   --conditions: 完了条件を1行に1件書いたファイル。<source>に「## 完了条件」のchecklistが無いときに渡す
#   置くもの:
#     <role>-prompt.md   手順のテンプレートに、そのroleの原則をつなげたもの
#     common.md、contract.md (<source>のfrontmatterより後)、kind-<kind>.md
#     checks.txt、checks.adopted.txt   検証コマンド。1行に1コマンド
#     progress.md   保留する依頼、番号を振った完了条件、検査と置き場所、実装の記録、Implementation Notes (flakyやdebuggerの知見)
#     verify.md     verifierに渡す完了条件と置き場所 (確かめる番号は、親が起動promptで指定する)
# exit: 0 = 作成した、2 = 使い方の誤り
set -euo pipefail

o_cond=() defer=()
zparseopts -D -E -- -conditions:=o_cond -defer+:=defer
(($# >= 3)) || {
    print -u2 "usage: ${0:t} [--conditions <file>] [--defer <保留する依頼>]... <repo-root> <worktree> <source> [<検証コマンド>...]"
    exit 2
}
deferred=()
for ((i = 2; i <= ${#defer}; i += 2)); do
    deferred+=("${defer[$i]}")
done
repo=${1:A}
worktree=${2:A}
source=${3:A}
shift 3
skill=${0:A:h:h}
principles=$skill/../mjun-principles/principles
[[ -d $worktree && -f $source ]] || {
    print -u2 "${0:t}: worktreeまたはsourceが見つかりません"
    exit 2
}
branch=$(git -C "$worktree" branch --show-current)
run=$repo/.mjun/runs/$branch
evidence=$repo/.mjun/evidence/$branch
mkdir -p "$run"/{reviewer,verifier,debugger,lint-author} "$evidence"

kind=$(awk 'NR == 1 && $0 != "---" { exit } NR > 1 && $0 == "---" { exit } $1 == "kind:" { print $2 }' "$source")
awk 'NR == 1 && $0 == "---" { skip = 1; next } skip && $0 == "---" { skip = 0; next } !skip' "$source" >"$run/contract.md"

# reviewerには、証拠基準・テスト品質・原因判定に使う原則だけを渡す。設計や並行性の原則を渡すと、contractに無い非機能要件で差し戻しが起きる。
typeset -A role_principles=(
    reviewer "prove-it-works test-behavior-not-implementation fix-root-causes"
    verifier "prove-it-works"
    debugger "redesign-from-first-principles fix-root-causes attack-the-premise"
)
# 計測値を扱わない作業には関係しない
[[ $kind == perf ]] && role_principles[reviewer]+=" explain-the-number"
for role in ${(k)role_principles}; do
    {
        cat "$skill/templates/$role-prompt.md"
        for name in ${=role_principles[$role]}; do
            print
            cat "$principles/$name.md"
        done
    } >"$run/$role-prompt.md"
done
cp "$skill/templates/common.md" "$run/"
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

{
    print -r -- "# Progress"
    if ((${#deferred})); then
        print -r -- $'\n## 保留する依頼\n'
        for item in "${deferred[@]}"; do
            print -r -- "- $item"
        done
    fi
    print -r -- $'\n## 完了条件\n'
    print -r -- "状態は 未 か 済。自動の検査で確かめられない完了条件には review-only を添える。"$'\n'
    for i in {1..${#conditions}}; do
        print -r -- "$i. ${conditions[$i]}"$'\n'"   - 状態: 未"
    done
    print -r -- $'\n'"## 検査と置き場所"$'\n'
    print -r -- "- 検査のファイル: $run/checks.txt (先頭は検証コマンド。完了条件ごとのコマンドは、\`# <番号>\` の行に続けて足す)"
    print -r -- "- 検査の要約: $run/checks/implement/summary.md (再実行後は該当の実行名のsummary.md)"
    print -r -- "- 機械的な確認: $run/mechanical.md"
    print -r -- "- 検証手順: $repo/.mjun/verify/README.md (このファイルが無ければ、起動方法を自分で調べる)"
    print -r -- "- レビュー記録: $evidence/review.log"
    print -r -- "- 一時データ: $run/reviewer/ (debuggerは $run/debugger/)"
    print -r -- $'\n'"## 実装の記録"$'\n\n'"(なし)"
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
print -r -- "実装する操作をcontract.mdの本文と照合してください。本文にない追加機能は実装せず、--defer で保留します。"
if ((${#deferred})); then
    print -r -- "保留する依頼: ${(j: / :)deferred}"
fi
print -r -- "branch: $branch${kind:+ / kind: $kind}"
print -r -- "完了条件: ${#conditions}件 / 検証コマンド: ${#@}件"
