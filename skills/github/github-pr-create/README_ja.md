# github-pr-create

[English](README.md)

現在のbranchをpushしてPull Requestを作成する。タイトルと本文は、base branchとの差分とcommitから生成する。本文には概要と検証を必ず書き、変更内容、範囲、設計判断、影響範囲は書くことがあるときだけ置く。labelはrepositoryの既存labelから選び、assigneeは常に`@me`にする。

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
- repositoryのPR templateがあれば見出しと順序をそのまま使い、書くことが無い項目には`該当なし`と明記する。無ければ`references/pr_template.md`または`pr_template_ja.md`を使い、任意の見出しは書くことが無ければ省く。
- 1つの事実は1つの見出しにだけ書く。変更内容には変わる挙動を、設計判断には、より単純な方法や既存の慣例を採らなかった箇所と、制約を受け入れた箇所の理由を書く。
- 既存の関数、型、データ形式、設定、コマンドの挙動を変えた場合は、それをdiffの外から使う箇所を検索し、影響範囲の表に書く。このPRで扱わないと決めた関連作業は、範囲に書く。
- 本文はcommit一覧とdiffを根拠に書く。推測で事実を補わず、public repositoryへ投稿するときはprivate repositoryの情報を書かない。
- 検証と複数の設計判断は表に、ログは`<details>`に書く。検証の表には、このPRで変えた挙動を確かめた結果を、変更内容と影響範囲の各行につき1行までで書き、CIが実行するコマンドは書かない。破壊的変更は変更内容の「破壊的変更:」で始まる行に書く。
- 文章だけで伝わりにくい箇所には、`references/visuals.md`に従い、`diff`やtreeのコードブロック、Mermaid、画像を加える。
- pushは通常のpushを使い、`--force-with-lease`はユーザーに確認した場合だけ使う。
- 本文は`--body-file`で`gh pr create`へ渡す。結果として、PRのURL、タイトル、base/head、関連Issue、label、変更規模を表示する。

## 依存

- commitのための[`git-commit`](../../git/git-commit/README_ja.md)
- `git`と`gh` CLI

手順の詳細は[SKILL.md](SKILL.md)を参照。
