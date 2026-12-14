# github-pr-create

[English](README.md)

現在のbranchをpushしてPull Requestを作成する。タイトルと本文は、base branchとの差分とcommitから生成する。同梱の[template](references/pr_template_ja.md)では、何がなぜ変わるかを判断理由も含めて1〜3文で書く。labelはrepositoryの既存labelから選び、assigneeは常に`@me`にする。

Issueの起票には[`github-issue-create`](../github-issue-create/README_ja.md)を使う。Issueの実装からPR作成までを一気通貫で行うには、最後に本skillを呼ぶ[`github-issue-resolve`](../github-issue-resolve/README_ja.md)を使う。

## 使い方

- 「PR作って」
- 「pull request作成して」

```text
/github-pr-create
/github-pr-create --draft
/github-pr-create --dry-run
/github-pr-create language=ja
```

## 引数

| 引数        | 効果                                                                                                                  |
| ----------- | --------------------------------------------------------------------------------------------------------------------- |
| `language`  | PRのタイトルと本文の言語(`ja`、`en`)。省略時はrepositoryのPR templateの言語、templateが無ければ会話の言語に従う。     |
| `spec`      | `Closes`の最優先候補として扱うIssue番号。呼び出し元のskillから渡される。                                              |
| `--draft`   | draft PRとして作成する。                                                                                              |
| `--dry-run` | 生成したタイトル、本文、base/head、図・画像の成果物を提示する。push、添付のアップロード、`gh pr create`は実行しない。 |

## 動作

- default branchにいる場合は、変更内容を表す名前のbranchを作成する。未commitの変更がある場合は、PRの言語を渡してcommitを`git-commit`へ委譲し、commitの分け方は`git-commit`が決める。どちらもユーザーの承認を待たずに進める。
- base branchは、会話でユーザーが明示したものを使い、無ければdefault branchを使う。無関係なcommitが含まれる場合は、HEADが積み上がっているopen PRのhead branchを選ぶか、ユーザーに確認する。選んだbase、その理由、commit一覧を報告するため、誤った選定に気付ける。
- 現在のbranchのPRが既にある場合は、URLと状態を表示して中止する。
- repositoryのPR templateがあれば、小さなPRでも見出しと順序を保ち、該当する内容がない欄には`該当なし`と書く。
- 同梱templateでは、関連Issueがあれば「関連Issue」を必ず置く。ほかの節が不要なら「概要」の見出しを省く。
- ファイルの追加・削除・移動・改名は概要直後にtree形式の `diff` で示す。付随する設計記録の追加だけなら省く。コードから分かる変更点は列挙しない。
- 既存の挙動が変わる場合はdiffの外の呼び出し元も調べる。新しい操作や設定に説明が必要なら「使い方」に例を1つ載せる。破壊的変更は影響と移行方法を「破壊的変更」にまとめる。
- 「検証」にはCIでは分からない再現結果、性能の比較表、画面の比較画像など、レビューに必要な結果だけを載せる。図や画像は[図と画像の規則](references/visuals.md)に従う。
- 推測で事実を補わず、public repositoryへ投稿するときはprivate repositoryの情報を書かない。
- pushは通常のpushを使い、`--force-with-lease`はユーザーに確認した場合だけ使う。
- 本文は`--body-file`で`gh pr create`へ渡す。結果として、PRのURL、タイトル、base/head、関連Issue、label、変更規模を表示する。

## 依存

- commitのための[`git-commit`](../../git/git-commit/README_ja.md)
- `git`と`gh` CLI

手順の詳細は[SKILL.md](SKILL.md)を参照。
