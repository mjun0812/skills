---
name: experiment-plan
description: 機械学習の実験計画を、対話で詰めて `.mjun/experiments/` に保存する。名前で指定されたときだけ使う。
disable-model-invocation: true
---

# 機械学習の実験計画書を作る

実験の目的、仮説、判定基準をユーザーと決め、計画書を`.mjun/experiments/`に保存する。

## 決める

コードと資料を調べても分からないことを、`AskUserQuestion`で1回に1問ずつ聞く。推奨する選択肢を先頭に置き、その説明に推奨する理由を書く。仮説は、どの数値が、何と比べて、どうなれば支持とするかまで決める。

決まったことをまとめて示し、承認を得てから保存する。まとめを直したら、もう一度承認を得る。

## 保存する

[templates/template_experiment_plan.md](templates/template_experiment_plan.md)をもとに、`.mjun/experiments/YYYYMMDD_<slug>.md`を作る。日付は作成日にする。

- `Status`は`planning`か`in-progress`にする。
- `## 実験結果`から後は見出しだけを残す。それより前の、該当しない欄は消す。
- `## 実装`には実装する項目だけを書き、手順、コマンド、コードは書かない。
- 関連する計画、資料、Issueにはリンクを張る。
- 仮説などの番号をほかの節で使うときは、「H1: 弱教師強化」のように名前を添える。
- 保存前に、目次を本文に残した`##`の見出しだけで順に作り直す。

`oxfmt`があれば計画書を整形し、パス、目的、仮説を報告する。
