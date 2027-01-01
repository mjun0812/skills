# github-pr-fix

[English](README.md)

PRをmerge可能な状態へ戻すSkill。コンフリクト、CI失敗、未対応のレビューコメントを検出し、該当するものに対応するサブSkillだけを実行する。作業はPR headから作る専用worktree内で行い、修正はPR head branchへpushする。

コンフリクトだけ、CIだけを直す場合は、[`git-fix-conflict`](../../git/git-fix-conflict/README_ja.md)か[`github-fix-ci`](../github-fix-ci/README_ja.md)を直接使う。レビューコメントへの対応は、このskillが受ける。いま作業しているworktreeでレビューコメントだけに対応する場合は、[`github-resolve-pr-comment`](../github-resolve-pr-comment/README_ja.md)を名前で指定する。

## 使い方

- 「レビューコメント来てるよ」
- 「レビューコメントに対応して」
- 「PRの問題を全部直して」
- 「PRをまとめて修正して」

```text
/github-pr-fix
/github-pr-fix 123
```

## 引数

| 引数        | 効果                                   |
| ----------- | -------------------------------------- |
| `PR number` | 修正するPR。省略時は現在のbranchのPR。 |

## 動作

- PRが見つからない場合や、pushできないforkのPRの場合は、エラーで中止する。
- PRの最新のheadを、専用のworktreeにdetachedでcheckoutする。local branchは作らない。head branchの修正が別のworktreeに未commitのまま残っていれば、触れずに中止して扱いを聞く。
- PRのタイトルと本文の言語を、すべてのサブSkillに引き継ぐ。
- コンフリクト、CIの失敗、未対応の指摘(未解決のthread、review本文、PRのコメント)のうち、見つかったものだけに対応する。実行中のcheckは待たず、最後の報告に書く。
- サブSkillは`git-fix-conflict`、`github-fix-ci`、`github-resolve-pr-comment`の順に実行し、前のステップが失敗しても後続を試みる。確認を取らずに、pushと返信まで行う。
- pushは`git push <remote> HEAD:<head branch>`でPR head branchへ明示的に行う。forkのPRでは、head repositoryへpushする。
- 修正をpushした場合は、PR本文のうち、修正で事実と合わなくなった記述と、本文に無い挙動の変更だけを書き換える。見出しと他の記述は残し、修正の経緯は書かない。本文に影響しない修正では更新しない。PRの作成者が自分でない場合は本文を更新せず、更新案をサマリーに載せる。
- 元の作業ツリーは編集しない。最後に、対応した件数のサマリーと、呼び出した各サブSkillの報告の全文を示す。
- 未commitの変更と未pushのcommitが無ければ、今回作ったworktreeを削除する。あれば残し、パスと理由を報告する。

- [未解決のthread](scripts/fetch_review_threads.sh)を取得し、review本文やPRコメントと合わせて対応の要否を判断する。報告書式は[日本語](references/summary_template_ja.md)と[英語](references/summary_template.md)を用意している。

## 依存

- skill: [`git-fix-conflict`](../../git/git-fix-conflict/README_ja.md)、[`github-fix-ci`](../github-fix-ci/README_ja.md)、[`github-resolve-pr-comment`](../github-resolve-pr-comment/README_ja.md)
- `git`、`gh`、`bash`、`jq`

手順の詳細は[SKILL.md](SKILL.md)を参照。
