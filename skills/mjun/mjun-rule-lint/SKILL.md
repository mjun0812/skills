---
name: mjun-rule-lint
description: 文章で書かれた規約や、繰り返し受ける指摘を、repositoryに含めない手元のlint (`.mjun/lint/`) にする。作ったlintの修正にも使う。
allowed-tools: Read, Write, Edit, Glob, Grep, AskUserQuestion, Bash(ast-grep:*), Bash(sg:*), Bash(git:*), Bash(zsh:*), Bash(ls:*), Bash(cat:*), Bash(mkdir:*), Bash(mktemp:*), Bash(rm:*)
---

# mjun-rule-lint

文章の規約を、Git管理外の`.mjun/lint/`に置くlintにする。それ以外のファイルは変えない。`mjun-start`と`mjun-implement`が、変更したファイルだけを対象に`zsh <skill-dir>/scripts/run_local_lint.sh <repo-root> <base>`で実行する。

```text
.mjun/lint/
├── sgconfig.yml      # ruleDirs: [rules]
├── rules/<id>.yml    # 構文で判定できる規約のast-grep rule。noteに出典、規約の要約、除外の理由を書く
└── scripts/<id>.sh   # それ以外の規約のscript。先頭のコメントに同じことを書く
```

- repositoryのlinterに同じruleがあれば、repositoryでの呼び方に合わせ、設定ファイルを変えずにCLI引数で有効にするscriptにする
- scriptは`zsh <script> <file>...`で呼ばれ、repository rootからの相対パスを受け取る。違反があれば、`error`はexit 1、`warning`はexit 0で終える
- 規約に例外が書かれていなければ除外する範囲を、既存の違反があれば`error`か`warning`かを、ユーザーに確認する
- 規約が消えたlintは、ユーザーに確認してから消す
- 動作確認に使ったファイルは残さない
- `mjun-implement`が貯めたレビュー指摘は、`zsh <skill-dir>/scripts/backlog.sh list <repo-root> 2`が出すもの(2回以上)だけを対象にする。文章の規約になくても、繰り返し受けた指摘自体を出典にして判定する。lintにするか見送ったら、`zsh <skill-dir>/scripts/backlog.sh close <repo-root> <key> <理由>`で閉じる
- 規約ごとに「判定(完全・部分・不可) / lintファイル / 動作確認 / 既存違反の件数 / severity」の表で報告する。部分的にしか検出できない規約は、見逃す例を添える

## `--auto`

貯めたレビュー指摘だけを対象にし、ユーザーに確認しない。規約に例外が書かれていて、既存の違反が無ければ`error`、それ以外は`warning`にする。動作確認のファイルは指定された`TMPDIR`に作り、消さない。
