# github-pr-create

[English](README.md)

現在のbranchをpushしてPull Requestを作成する。タイトルと本文は、base branchとの差分とcommitから生成する。小さなPRでは目的と背景を1〜3文にまとめる。labelはrepositoryの既存labelから選び、assigneeは常に`@me`にする。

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
- 同梱templateでは、関連Issueがあれば小さなPRでも冒頭の段落に続けて「関連Issue」を置く。目的と背景が1〜3文に収まり、ほかの節が不要なら「概要」の見出しを省く。
- 背景には変更の必要性を書く。より単純な方法や既存の慣例を採らなかった理由、受け入れた制約やトレードオフがあるときだけ「設計判断」を置く。
- 既存の挙動を変える場合はdiffの外の呼び出し元も調べ、利用者に対応が必要なときや制約があるときは「移行手順」「制約」などの見出しを追加する。
- 検証にはCIでは分からない再現結果、実測値、画面の変化のうちレビューの判断材料になるものを載せる。小さなコード変更やファイル構成の差分は `diff` コードブロックで示す。図や検証画像は`references/visuals.md`に従う。
- 推測で事実を補わず、public repositoryへ投稿するときはprivate repositoryの情報を書かない。
- pushは通常のpushを使い、`--force-with-lease`はユーザーに確認した場合だけ使う。
- 本文は`--body-file`で`gh pr create`へ渡す。結果として、PRのURL、タイトル、base/head、関連Issue、label、変更規模を表示する。

## PRの目的に応じた補足

小さなPRはplaybookを読み込まずに書く。補足が必要な場合は、主目的に合うplaybookを1つ選ぶ。文書やCIの更新など該当するものがない場合は共通ルールだけを使う。破壊的変更と必要な対応はどのPRでも明示する。

| 主目的                                    | 補足する内容                             |
| ----------------------------------------- | ---------------------------------------- |
| [機能追加](playbooks/feature.md)          | 使い方と得られる結果                     |
| [不具合修正](playbooks/bugfix.md)         | 発生条件、原因、再現結果                 |
| [リファクタリング](playbooks/refactor.md) | 維持する挙動、構成や処理フローの変化     |
| [性能改善](playbooks/performance.md)      | ボトルネック、測定条件、変更前後の実測値 |

## 依存

- commitのための[`git-commit`](../../git/git-commit/README_ja.md)
- `git`と`gh` CLI

手順の詳細は[SKILL.md](SKILL.md)を参照。
