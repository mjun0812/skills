---
name: mjun-rule-lint
description: >-
  CLAUDE.md・レビュー指摘・会話などに文章で書かれたコード規約を、repositoryに含めないlocalのlint (`.mjun/lint/` のast-grep ruleとscript) に変換し、作成済みのlintを直したり消したりするSkill。
  ユーザーが「規約をlintにして」「何度も指摘していることを自動チェックにして」「このlintを直して」のように依頼したら使うこと。
  repositoryのlinter設定・git hook・CIにlintを足す依頼には使わない (通常の作業としてmjun-startが扱う)。
allowed-tools: Read, Write, Edit, Glob, Grep, AskUserQuestion, Bash(ast-grep:*), Bash(sg:*), Bash(git:*), Bash(zsh:*), Bash(ls:*), Bash(cat:*), Bash(mkdir:*), Bash(mktemp:*), Bash(rm:*)
---

# mjun-rule-lint

文章のコード規約を、Git管理外のlocal lint (`.mjun/lint/`)に変換して管理するSkill。`mjun-implement`と`mjun-start`が`scripts/run_local_lint.sh`経由で、作業中に追加・変更したファイルだけを対象に実行する。

## Arguments

- `--auto` (任意): `mjun-implement`がレビューで2回以上出た書き方の指摘を自動でlint化するときに付ける。`zsh <skill-dir>/scripts/backlog.sh list <repo-root> 2`の出力だけを対象とし、ユーザーへ確認しない
  - 手順4: 規約に例外の記載が無ければ、除外範囲を推測せず`severity: warning`で作る
  - 手順5: repository全体の既存違反が0件なら`severity: error`、1件以上なら`warning`にする
  - 手順5の一時ファイルは、呼び出し元が指定した`TMPDIR`に作り、消さない(親が消す)

## 置き場所

```text
.mjun/lint/
├── sgconfig.yml      # ast-grep設定 (ruleDirs: [rules])
├── rules/<id>.yml    # ast-grep rule (1 rule 1ファイル)
├── scripts/<id>.sh   # ast-grepで書けないlint (`zsh <script> <file>...`)
└── backlog.tsv       # mjun-implementが貯めた指摘 (`scripts/backlog.sh` で読み書き)
```

- `.mjun/`はglobal gitignore対象なので、repositoryの`.gitignore`は変えない
- scriptはrepository rootからの相対パスを受け取り、違反を`<file>:<line>: <何が違反で、どう直すか>`で出力する。`error`は違反ありでexit 1、`warning`はexit 0で終える
- 既存linterを呼ぶscriptはrepositoryの呼び方(`uv run ruff`、`npx eslint`など)に合わせる
- テストやfixtureは残さない

## 手順

1. **規約を集める**: 依頼に出典があればそれ、無ければ`CLAUDE.md`、`AGENTS.md`、READMEの規約節を読む。レビュー指摘は2回以上出たものだけを対象にする(`zsh <skill-dir>/scripts/backlog.sh list <repo-root> 2`)
2. **規約ごとに判定する**
   - 完全: 規約の対象をlintで網羅できる
   - 部分: 名前による近似など一部しか判定できない
   - 不可: 手順・判断・プロセスの規約(lintにしない)
3. **手段を選ぶ**: repositoryの既存linterに同じruleがあれば、設定ファイルを変えずにCLI引数で有効にするscriptを作る(例: `ruff check --select T201`)。無ければ構文で判定できるものはast-grep rule、それ以外はscriptにする
4. **作る**: ruleには`id`、`language`、`severity: error`、`message` (違反内容と直し方)、`note` (出典と規約の要約1文)を書く。scriptは先頭コメントに同じ内容を書く
   - 規約が認める例外はruleの`ignores` (glob)かscriptの条件で除き、理由を`note` / 先頭コメントに書く。repositoryのコードに抑制コメントは入れない。規約に例外が無ければ、除外範囲をユーザーに確認する
5. **確かめる**: 違反例と正しい例を一時ファイルに書いて前者だけを検出することを実行確認し、一時ファイルを消す。続けてrepository全体で既存違反を数え、1件以上あれば`error`か`warning`かをユーザーに確認する
6. **repositoryの文書は変えない**: `CLAUDE.md`、`AGENTS.md`、READMEにlocal lintや`.mjun/`の参照を書かない
7. **報告する**: 規約ごとに「判定 / lintファイル / 動作確認結果 / 既存違反件数 / severity」の表を出す。部分の未検出範囲と、不可の理由も添える
8. **候補を閉じる**: backlogの指摘からlintを作った、または作らないと決めたら、`zsh <skill-dir>/scripts/backlog.sh close <repo-root> <key> <理由>`で閉じる

## 作成済みのlintを直す・消す

`.mjun/lint/`の`note`や先頭コメントの出典から対象を探し、修正後は手順5で再確認する。出典の規約が消えた・変わったlintは、ユーザーに確認してから直すか消す。
