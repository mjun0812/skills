# findings.json の書き方

並び順、番号、判定、バッジは`render_review.py`が決めるので、内容だけを書く。

```json
{
  "language": "ja",
  "reviewer": "Claude",
  "model": "<実行中のmodel名>",
  "commit": "<headのSHA>",
  "baseline": "<prBaselineのSHA>",
  "summary": "session refresh を logout と独立した非同期処理に分離する。",
  "notes": ["CI: `test (unit)` が失敗している"],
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
      "summary": "logout 後も古い session が有効なまま残る",
      "problem": "logout と refresh が同時に走ると、refresh が logout 後に完了して古い session を書き戻す。書き戻された session はそのまま有効なので、利用者は logout したつもりで認証済みのままになる。",
      "execution_path": [
        "src/auth/session.ts:142 (refresh が await 後に session を上書き)",
        "src/auth/session.ts:88 (logout は session を削除するが refresh を待たない)",
        "src/api/me.ts:20 (残った session で認証が通る)"
      ],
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

トップレベルの項目:

- `summary`: PRが何を変えるかを1〜2文で書く。レビューの結果は書かない
- `notes`: 任意。CIの失敗などを1行ずつ書く

指摘の項目:

- `origin`: `finder`か`claim`
- `proof`: 検証の証明が`再現`なら`reproduced`、`追跡`なら`traced`。`claim`は`reproduced`だけ
- `reproduction`: `reproduced`で必須。コピーのrootで動くコマンドと、問題を示す行だけに絞った出力
- `side`: 削除された行など、変更前の側を指すときだけ`LEFT`
- `summary`: 実害だけを1文で書く
- `problem`: 発生条件、原因、実害を3文以内で書く。PR本文の主張と実際の結果が食い違う場合は、種別にかかわらずその違いを明記する
- `execution_path`: `finder`で必須。起点から実害まで最大3つ
- `basis`: `claim`で必須。PR本文の該当する記述の引用 (配列)
- `completion_conditions`: 直ったと判断できる状態を1件以上書く。直し方は書かない
- `other_locations`、`notes`: 任意 (配列)。同じ問題がある他の`file:line`と、判断に役立つ補足。`problem`には繰り返さない
- `previous_url`: 前回の指摘が直っていないときに必須。`snapshot-review`が返した元の指摘のURL
- `execution_diagram`: `finder`だけ、任意。分岐や非同期の往復があり`execution_path`だけでは追いにくいときに、Mermaidのソースをフェンス無しで書く
