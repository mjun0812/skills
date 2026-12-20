# 確定指摘の書き方と findings.json

`scripts/render_review.py`へ渡すJSON仕様。並び順・連番・Verdict計算・バッジ・フッターはscriptが決めるため内容だけを書く。

## トップレベル項目

| 項目            | 型        | 内容                                                                               |
| --------------- | --------- | ---------------------------------------------------------------------------------- |
| `language`      | `ja`/`en` | `render_review.py --pr-text`の出力値                                               |
| `reviewer`      | string    | レビュワー名(Claude Codeは`Claude`)                                                |
| `model`         | string    | system promptにある実行中model名                                                   |
| `commit`        | string    | 対象の`<latest-commit-sha>`                                                        |
| `summary`       | string    | PRの変更内容だけを1〜2文で書く(レビュー結果や件数は書かない)                       |
| `notes`         | string[]  | 任意。CI失敗時に1行追加                                                            |
| `change_impact` | object    | 任意。`{level: "high"\|"medium"\|"low", description: "..."}`。Finder未出力時は省略 |
| `findings`      | finding[] | 確定指摘(0件なら空配列)                                                            |

## 指摘の項目

| 項目                    | 型                          | 内容                                                                                                                             |
| ----------------------- | --------------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| `origin`                | `finder`/`claim`            | 由来                                                                                                                             |
| `proof`                 | `reproduced`/`traced`       | verifierの`証明`(`再現`→`reproduced`、`追跡`→`traced`、`claim`は`reproduced`のみ)                                                |
| `reproduction`          | `{command, output}`         | `reproduced`で必須。実行用コピーのrootで動くコマンドと、問題を示す行だけに絞った出力                                             |
| `path`, `line`, `side`  | string, int, `RIGHT`/`LEFT` | 指摘位置(`side`省略時は`RIGHT`、削除行など変更前側は`LEFT`)                                                                      |
| `impact`                | `high`/`medium`/`low`       | verifierの`影響`(`高`→`high`、`中`→`medium`、`低`→`low`)                                                                         |
| `summary`               | string                      | 実害だけを1文で書く(原因は`problem`)                                                                                             |
| `problem`               | string                      | `finder`: 発生条件・原因・具体的実害を順に3文以内の1段落 / `claim`: PR本文の主張と観察結果の食い違いを順に書く                   |
| `execution_path`        | string[]                    | `finder`で必須。起点`path:line`〜実害位置を最大3ホップ、`file:line (説明)`形式で書く                                             |
| `execution_diagram`     | string                      | `finder`のみ任意。分岐(`flowchart TD`)や非同期往復(`sequenceDiagram`)で流れを追いにくい場合だけMermaidソース(フェンス無し)を書く |
| `basis`                 | string[]                    | `claim`で必須。PR本文の該当記述の引用                                                                                            |
| `other_locations`       | string[]                    | 任意。同じ問題を持つ他の`file:line`                                                                                              |
| `notes`                 | string[]                    | 任意。変更前や踏襲元との比較など判断に役立つ補足事実                                                                             |
| `completion_conditions` | `(string\|{text, note})[]`  | 1件以上。実装方法ではなく解消を判断できる状態を1条件1文で書く(補足ありだけ`{text, note}`)                                        |

## 記述規則

- 平易で自然な表現にし、推測・修正案・実装方法・生の検証ログは書かない
- `other_locations`と`notes`へ分けた内容は`problem`へ重複させない
- `execution_diagram`は検証済みの出来事と因果だけを描き、単純な一本道では省く(`execution_path`は残す)。ラベルは出力言語で短く書く
- `change_impact`は両Finderのうち高い方の段階と、変更がどこまで及ぶか3文以内の1段落を書く(Finder未出力なら作らない)。Verdictには影響しない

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
      "execution_diagram": "sequenceDiagram\n    participant R as refresh\n    participant L as logout\n    participant S as session\n    R->>R: 更新を開始して応答を待つ\n    L->>S: 削除する\n    R->>S: 応答を受けて古い値を書き戻す",
      "completion_conditions": [
        "logout 後に完了した refresh が session を書き戻さない",
        {
          "text": "logout と refresh の同時実行を再現するテストがある",
          "note": "順序を固定するために fake timer を使ってよい"
        }
      ]
    }
  ]
}
```
