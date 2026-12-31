# github-fix-ci

[English](README.md)

PR(またはcurrent branch)で失敗しているCIの原因を調べ、修正してcommit・pushするSkill。

コンフリクト、CI、レビューコメントをまとめて直すには、本skillを呼ぶ[`github-pr-fix`](../github-pr-fix/README_ja.md)を使う。

## 使い方

- 「CIを直して」
- 「CIが落ちているので修正して」

```text
/github-fix-ci
/github-fix-ci 123 --dry-run
/github-fix-ci --no-commit
```

## 引数

| 引数          | 効果                                   |
| ------------- | -------------------------------------- |
| `PR number`   | 確認するPR。省略時は現在のbranchのPR。 |
| `--no-commit` | ファイルの修正までで終える。           |
| `--dry-run`   | 何も変えずに、原因と直し方だけを示す。 |

## 動作

- PRがあれば、確認を取らずに修正をcommitしてpushする。PRが無ければ、commitとpushはユーザーに委ねる。
- commit messageはPRの言語(曖昧なら英語)に合わせ、`fix: resolve CI failures - <description>`か`fix: CI失敗を修正 - <説明>`にする。
- CIの完了は待たない。
- flakyと思われるテストは、コードを変えずに報告する。直し方を決められないときは、変更する前にユーザーに確認する。

## 依存

- `git`と`gh` CLI

手順の詳細は[SKILL.md](SKILL.md)を参照。
