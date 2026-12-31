# github-issue-resolve

[English](README.md)

GitHub issue番号を起点に、調査、専用worktreeでの実装、PR作成までを一気通貫で実行する。レビューとリポジトリ自身の検証コマンドを通過した変更だけを確定し、元の作業ツリーは変更しない。

成果物は、issueを参照する(`Closes #N`)PRである。現在のbranchからPRを作るだけなら[`github-pr-create`](../github-pr-create/README_ja.md)を使う。

## 使い方

- 「#Nを解決して」
- 「issueから実装してPRまで」

```text
/github-issue-resolve 123
/github-issue-resolve #123 --draft
/github-issue-resolve 123 --dry-run
```

## 引数

| 引数        | 効果                                                   |
| ----------- | ------------------------------------------------------ |
| `issue`     | 解決対象のissue番号(必須)。先頭の`#`は省略可。         |
| `--draft`   | draft PRとして作成する。                               |
| `--dry-run` | 調査と実装方針の提示で停止する。worktreeは作成しない。 |

## 動作

- issueの本文、コメント、labelから受け入れ基準を決める。closedのissueと、リポジトリの規約やコードの現状と矛盾するissueは、中止して伝える。
- 実装方針の判断に必要な情報が欠けている場合は、推測せずに中止し、選択肢または推奨案を添えて具体的に質問する。
- 実装方針を簡潔に示すが、確認は取らない。
- 最新のdefault branchから`<type>/<issue-number>-<slug>`のbranchと専用worktreeを作る。
- メイン会話が実装する。テストスイートがあれば、振る舞いを変える前に失敗するテストを書く。
- CIやmanifestにある検証コマンドをすべて実行する。この変更による失敗を2回直しても通らなければ中止する。変更前から落ちていたものは直さず、PRと最後の報告に書いて先へ進む。
- 新規のreviewer SubAgent([templates/reviewer-prompt.md](templates/reviewer-prompt.md))が、変更全体を1回でレビューする。指摘はメイン会話が直し、検証コマンドを再実行してから、同じreviewerが再確認する。差し戻しは最大2周で、超えたら中止して未解決の指摘を報告する。
- `git-commit`と`github-pr-create`でcommitとPR作成を行い、PR本文に`Closes #N`があることを確認する。
- issue、branch、PRのURL、変更の規模を報告する。PRができ、未commitの変更も未pushのcommitも無ければ、今回作ったworktreeとlocal branchを削除する。それ以外では両方を残し、パスと理由を報告する。

## 依存

- Skill: [`git-commit`](../../git/git-commit/README_ja.md)、[`github-pr-create`](../github-pr-create/README_ja.md)
- `gh`と`git`のCLI

手順の詳細は[SKILL.md](SKILL.md)を参照。
