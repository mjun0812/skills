---
name: self-review
description: 自分の変更をレビューし、確かめた指摘だけをチャットに返す。GitHubには投稿しない。名前で指定されたときだけ使う。
disable-model-invocation: true
---

# Self Review

自分の変更をsnapshotに固定してレビューし、検証を通った指摘だけをチャットに書く。GitHubには投稿せず、元のworking treeも変えない。

## 引数

- `<commit>`: そのcommitだけをレビューする
- `--base <ref>`: branchの変更の起点。省略すると、open PRのbase branch、PRが無ければdefault branch (`<commit>`との同時指定は不可)
- `--spec <path>`: 完了条件を書いた仕様
- `--prior <path>`: 前回の指摘と対応を書いたファイル。直した差分だけを見直すときは、`--base`に前回レビューしたcommitを指定する

`<skill-dir>`は、このSKILL.mdのディレクトリを指す。

## 1. 対象を決める

`<commit>`があれば、それを対象にする。無ければ次を実行する。

```bash
bash "<skill-dir>/scripts/self_review_target.sh" --repo "<repo-root>" [--base "<ref>"]
```

`--base`があれば、branchの変更を対象にする。無ければ、出力の`commits`と`hasUncommitted`で決める。

| `commits` | `hasUncommitted` | 対象                                                       |
| --------- | ---------------- | ---------------------------------------------------------- |
| 0         | false            | 無い。そのことを伝えて終える                               |
| 0         | true             | 未commitの変更だけ                                         |
| 1         | false            | branchの変更                                               |
| 2以上     | false            | 「branchの変更 (Recommended)」「最新のcommitだけ」から聞く |
| 1以上     | true             | 上の2つに「未commitの変更だけ」を加えて聞く                |

- `AskUserQuestion`で聞き、答えを待つ。選択肢には`stats`の変更量を添え、branchの変更にはcommit数とPR番号も、未commitの変更を含むものには`untrackedFiles`の件数も添える。`headIsMerge`が`true`なら「最新のcommitだけ」を外し、残り1択なら質問せず確定する。
- 終了コード10で`--base`を指定していたら、対象を変えずに中止し、指定したrefを使えない理由を伝える。省略時だけ、未commitの変更があればそれだけを対象にし、無ければ`--base`を指定してもらう。

## 2. snapshotを作る

```bash
# branchの変更。未commitの変更だけなら --base HEAD
metadata_path=$(bash "<skill-dir>/scripts/self_review_snapshot.sh" create-branch --repo "<repo-root>" --base "<base>")
# 1つのcommit
metadata_path=$(bash "<skill-dir>/scripts/self_review_snapshot.sh" create-commit --repo "<repo-root>" --commit "<commit>")
```

失敗したら、レビューせずに理由を報告して終える。成功したら`metadata.json`を読む。

## 3. レビューする

Skill toolで`snapshot-review`を呼び、次を渡す。

- `<target-kind>`: branchの変更なら`Local branch changes`、未commitの変更だけなら`Local uncommitted changes`、1つのcommitなら`Local commit`
- 変更の説明: ユーザーが伝えた目的。無ければ、branchの変更ではPRのタイトルと本文(`--base`がPRのbaseと違うときは使わない)、それも無ければ「`<baseRef>`からの変更」、1つのcommitではcommit message
- snapshot: `worktree`、`baselineSha`、`<head-id>` (1つのcommitでは`headSha`、branchの変更と未commitの変更だけなら「HEAD `<headSha>`に未commit変更を重ねたsnapshotのindex。baselineとの比較にはsnapshot内で`git diff --cached <baselineSha>`を使う」)、`diffFile`、`changedFilesFile`、`commitsFile` (`hasUncommitted`が`true`なら「未commit変更を含む」を添える)
- `--spec`のファイルを`<spec-file>`として、`--prior`のファイルを`<prior-findings-file>`として、絶対パスで渡す

PRのタイトルと本文を使うときか、`--spec`があるときは、Claimも起動させる。レビューできなければ、「5. 片付ける」の後に原因だけを報告する。

## 4. 結果を示す

先に、レビューの間に変更が無かったことを確かめる。

```bash
bash "<skill-dir>/scripts/self_review_snapshot.sh" verify --metadata "$metadata_path"
```

変わっていれば、指摘は出さず、レビューし直す必要があることだけを報告する。

変わっていなければ、確定指摘を`metadata.json`と同じディレクトリの`hunk-notes.json`に書き、Hunkに表示する。指摘が0件でも、前回のnoteを消すために空の配列で実行する。終了コード3はHunkが使えないことを表すので、何も言わずに続ける。

```bash
bash "<skill-dir>/scripts/self_review_hunk.sh" show --metadata "$metadata_path" --notes "<hunk-notes.json>"
```

```json
{
  "comments": [
    {
      "filePath": "src/a.ts",
      "newLine": 12,
      "summary": "1. <要約>",
      "rationale": "<問題>\n<完了条件>"
    }
  ]
}
```

削除された行には、`newLine`の代わりに`oldLine`を使う(renameファイルの削除行は変更前path、追加行は変更後path)。Claim由来の指摘では`rationale`に根拠も含める。

続けて、すべての指摘をユーザーの言語でチャットに書く。再現した指摘、追跡した指摘の順(同じ証明の中ではFinder、Claimの順)に番号を振る。0件なら1行目を`**指摘はありません。**`にする。件数にかかわらず、末尾に次の書式で`対象:`から始まる独立した行を置く。

```markdown
**指摘が<n>件あります。**

**1. <要約>**
`path:line`
<発生条件、原因、実害を3文以内で>
→ **完了条件**: <直ったと判断できる状態を1行で>

対象: `<baselineの7文字>..<headの7文字>` (base: `<baseRef>`, PR #<N>, 未commit変更を含む)
```

依頼が証拠も求めているときだけ、各指摘の完了条件の後に`**発生経路**` (Claimは`**根拠**`)と`**再現**` (実行記録から写したコマンドとその出力。例として書き換えたコードを載せる場合は再実行して出力を確かめる。追跡なら再現できなかった理由)を書く。Hunkのエラーや、baseが分からなかった理由は、対象の次の行に書く。

## 5. 片付ける

snapshotを作ったら、途中で終えるときも必ず実行する。

```bash
bash "<skill-dir>/scripts/self_review_snapshot.sh" cleanup --metadata "$metadata_path"
```

- 削除対象は今回作成したworktreeのみ。失敗したら、強制的に消さずに残ったパスと理由を報告する。
- 承認拒否をforce・reset・clean・再帰削除・wrapper置換などで迂回しない。metadata作成前の失敗で残った部分worktreeもパスを報告するだけにする。
- 親directory・レビュー資料・他worktree・Hunkのsessionやnote・開いたHerdr paneは削除しない。
- 元repositoryへ`reset`・`restore`・`stash`・`checkout`・`clean`を実行しない。
