# 確定指摘の書き方と findings.json

校正した確定指摘は1つのJSONに書き出し、`scripts/render_review.py`がチャット用の全文レポート(`report.md`)、inline comments(`comments.json`)、GitHubへ投稿するreview本文(`body.md`)を生成する。並び順、連番、項目名の表記、フッターはscriptが付けるので、ここには内容だけを書く。

## 文書の項目

| 項目            | 型        | 内容                                                                                  |
| --------------- | --------- | ------------------------------------------------------------------------------------- |
| `language`      | `ja`/`en` | 出力言語。`render_review.py --pr-text` がPRのタイトルと本文から決めた値をそのまま書く |
| `reviewer`      | string    | 実行中のレビュワー名。Claude Codeでは `Claude`                                        |
| `model`         | string    | 実行中のmodelの名前。system promptにある表記をそのまま書く。フッターに入る            |
| `commit`        | string    | レビュー対象の `<latest-commit-sha>`。GitHubでは短縮SHAがリンクになる                 |
| `summary`       | string    | PRの変更内容だけを1〜2文で書く。レビュー結果や指摘件数は書かない                      |
| `notes`         | string[]  | 任意。CIが失敗している場合に1行追加する                                               |
| `change_impact` | object    | 任意。変更全体の影響。どちらのFinderも段階を出さなかった場合は書かない                |
| `findings`      | finding[] | 確定指摘。0件なら空配列                                                               |

## 指摘の項目

| 項目                    | 型                          | 内容                                                                                                                                                                                                                                                                          |
| ----------------------- | --------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `origin`                | `finder`/`claim`            | 由来                                                                                                                                                                                                                                                                          |
| `proof`                 | `reproduced`/`traced`       | verifierの `証明`。`再現` は `reproduced`、`追跡` は `traced`。表では確信度になり、`reproduced` は `高`、`traced` は `中` と示す。`claim` は `reproduced` だけ                                                                                                                |
| `reproduction`          | {command, output}           | `reproduced` で必須。verifierの `実行結果` から、実行用コピーのrootでそのまま動くコマンド列と、問題を示す出力を書く                                                                                                                                                           |
| `path`, `line`, `side`  | string, int, `RIGHT`/`LEFT` | 指摘の場所。`side` は省略時 `RIGHT`。削除行など変更前ファイル側だけ `LEFT`                                                                                                                                                                                                    |
| `impact`                | `high`/`medium`/`low`       | verifierが確定した `影響`。`高` は `high`、`中` は `medium`、`低` は `low`。scriptは、`high` か、`reproduced` の `medium` が1件でもあれば `REQUEST_CHANGES` にする。指摘は影響の高い順、同じ影響なら `reproduced` が先、さらに同じなら `finder` が先に並べ、1から連番を付ける |
| `summary`               | string                      | 実害だけを1文で書く。原因は `problem` に書く                                                                                                                                                                                                                                  |
| `problem`               | string                      | 由来ごとの書き方は次節                                                                                                                                                                                                                                                        |
| `execution_path`        | string[]                    | `finder` で必須。Finderの `証拠` から作る。起点を `path:line`、終点を実害が現れる場所とする最大3ホップで、1要素1ホップを `file:line (説明)` の形で書く                                                                                                                        |
| `execution_diagram`     | string                      | `finder` のみ任意。発生経路を示すMermaidのソース。Markdownのコードフェンスは含めない                                                                                                                                                                                          |
| `basis`                 | string[]                    | `claim` で必須。PR本文の該当記述の引用                                                                                                                                                                                                                                        |
| `other_locations`       | string[]                    | 任意。同じ問題を持つ他の `file:line`                                                                                                                                                                                                                                          |
| `notes`                 | string[]                    | 任意。変更前や踏襲元との比較など、核心ではないが判断に役立つ事実                                                                                                                                                                                                              |
| `completion_conditions` | (string \| {text, note})[]  | 1件以上。実装方法ではなく、解消を判断できる状態を1条件1文で書く。補足が必要な条件だけ `{"text": ..., "note": ...}` にする。`note`は条件の次の行に出る                                                                                                                         |

## 内容の規則

- 人間が一読で問題を理解できる平易で自然な表現にし、必要な技術概念だけを一般的な言葉で説明する。推測、修正案、実装方法を追加せず、検証過程は出力しない
- `finder` の `problem` は、発生条件、原因、具体的な実害をこの順で3文以内の1段落に書く。必要な前提とコード上の名称を残し、検証過程、証拠の列挙、重複を除く
- 非同期処理の実行順や条件分岐が実害を左右し、番号付きの経路だけでは関係を読み取りにくいときは、`execution_diagram` を付ける。単純な一本道では省く
- 図には検証済みの出来事と因果関係だけを描く。`execution_path` の記載順を実行順とみなさない。分岐には `flowchart TD`、処理間のやり取りには `sequenceDiagram` を使い、ラベルは出力言語で短く書く。図を付けても `execution_path` は残す
- `claim` の `problem` は、PR本文が述べていることと、実行して観察した結果との食い違いをこの順で書く
- `change_impact` の `level` は、2つのFinderが出した段階のうち高いほうを、`高` は `high`、`中` は `medium`、`低` は `low` として書く。片方のFinderだけが段階を出した場合は、その段階を書く
- `change_impact` の `description` は、両方のFinderの段落をもとに、変更がrepositoryのどこまで及ぶかを3文以内の1段落に書く。片方だけが段落を出した場合は、その段落を使う。Finderの出力に無い段階や段落は作らない
- `change_impact` は指摘の `impact` とは別のもので、Verdictを変えない
- `reproduction` の `output` は、問題を示す行だけに絞る。長いログをそのまま貼らない
- `other_locations` と `notes` に分けた内容は `problem` に残さない
- Finderとverifierの生の `証拠` と検証ログは書かない。到達経路は `execution_path` として校正した形で書く

## 例

```json
{
  "language": "ja",
  "reviewer": "Claude",
  "model": "Opus 5.5",
  "commit": "0123456789abcdef0123456789abcdef01234567",
  "summary": "session refresh を logout と独立した非同期処理に分離する。",
  "notes": ["CI: `test (unit)` が失敗している"],
  "change_impact": {
    "level": "high",
    "description": "session の更新が logout と独立した非同期処理になり、認証の扱いが変わる。diff の外の `src/api/me.ts` は、残った session があれば認証を通す。"
  },
  "findings": [
    {
      "origin": "finder",
      "proof": "reproduced",
      "reproduction": {
        "command": "npx vitest run test/auth/logout-refresh-race.test.ts",
        "output": "AssertionError: expected session to be undefined, received { userId: 'u1' }"
      },
      "path": "src/auth/session.ts",
      "line": 142,
      "impact": "high",
      "summary": "logout 後も古い session が有効なまま残る",
      "problem": "logout と refresh が同時に走ると、refresh が logout 後に完了して古い session を書き戻す。書き戻された session はそのまま有効なので、利用者は logout したつもりで認証済みのままになる。",
      "execution_path": [
        "src/auth/session.ts:142 (refresh が await 後に session を上書き)",
        "src/auth/session.ts:88 (logout は session を削除するが refresh を待たない)",
        "src/api/me.ts:20 (残った session で認証が通る)"
      ],
      "execution_diagram": "sequenceDiagram\n    participant R as refresh\n    participant L as logout\n    participant S as session\n    R->>R: 更新を開始して応答を待つ\n    L->>S: 削除する\n    R->>S: 応答を受けて古い値を書き戻す\n    Note over S: logout 後も認証が通る",
      "completion_conditions": [
        "logout 後に完了した refresh が session を書き戻さない",
        {
          "text": "logout と refresh の同時実行を再現するテストがある",
          "note": "順序を固定するために fake timer を使ってよい"
        }
      ]
    },
    {
      "origin": "claim",
      "proof": "reproduced",
      "reproduction": {
        "command": "npx vitest run test/auth/logout.test.ts -t 'other devices'",
        "output": "AssertionError: expected 0 sessions for user u1, received 1"
      },
      "path": "src/auth/session.ts",
      "line": 60,
      "impact": "medium",
      "summary": "logout 後も他端末の session が残り、PR本文の検証結果と合わない",
      "problem": "PR本文は、logout で同じ利用者の全端末の session が失効することを確かめたと述べている。同じテストを実行すると、他端末の session が1件残る。",
      "basis": [
        "検証「logout で全端末の session が失効する | `npx vitest run test/auth/logout.test.ts` | 通過」"
      ],
      "completion_conditions": ["PR本文の検証結果と、同じ方法を実行した結果が一致する"]
    }
  ]
}
```
