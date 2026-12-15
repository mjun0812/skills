#!/usr/bin/env zsh
# 呼び出し元のrun_dirからtaskを読み、boardの順にslugsを並べる。
# 依頼文は字下げしてあるので、行頭の `## ` と `- ` はboardの見出しとフィールドだけに一致する。
# フィールド名の空白は `_` に置き換えて連想配列のキーにする
typeset -a slugs=()
typeset -A field=()
slug=
while IFS= read -r line; do
    if [[ $line == '## '* ]]; then
        slug=${line#\#\# }
        slugs+=$slug
    elif [[ -n $slug && $line =~ '^- ([A-Za-z ]+): (.*)$' ]]; then
        field[$slug,${match[1]// /_}]=$match[2]
    fi
done <$run_dir/board.md

typeset -A waiting_for=()
for slug in $slugs; do
    [[ ${field[$slug,Status]:-} == pending ]] || continue
    waiting=()
    for dep in ${(s:, :)field[$slug,Blocked_by]:-none}; do
        [[ $dep != none && ${field[$dep,Status]:-} != done ]] && waiting+=$dep
    done
    waiting_for[$slug]=${(j:, :)waiting}
done
