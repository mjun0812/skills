# git-fix-conflict

[English](README.md)

進行中のmerge、rebase、cherry-pick、revert、`am`、`apply`で発生したコンフリクトを解消し、操作を完了させる。進行中の操作が無ければ指定されたPR (省略時は現在のbranchのPR) を対象に、baseとのコンフリクトを解消してpushする。

## 使い方

- 「コンフリクトを直して」
- 「マージコンフリクトを解消して」

```text
/git-fix-conflict
/git-fix-conflict --dry-run
```

## 引数

| 引数        | 効果                                                               |
| ----------- | ------------------------------------------------------------------ |
| `PR番号`    | 進行中の操作がないときに対象とするPR。省略時は現在のbranchのPR。   |
| `--dry-run` | コンフリクトするファイルと解消方針の案だけを示し、何も変更しない。 |

## 動作

- 両側の設計が両立しないコンフリクトは、違いを示してユーザーに判断を求める。
- merge commitの1行目は`merge: <branch>とのコンフリクトを解消` (英語は`merge: resolve conflicts with <branch>`)にする。言語はPRに合わせ、PRが無ければ直近のcommitに合わせる。
- 履歴を書き換えるpushは事前にユーザーへ確認し、`--force-with-lease`を使う。
- 解消したファイル・解決方法・理由の表と、実行した操作を、依頼の言語で報告する。書式は[日本語](references/summary_template_ja.md)と[英語](references/summary_template.md)を用意している。

## 依存

- `git`と`gh` CLI

手順の詳細は[SKILL.md](SKILL.md)を参照。
