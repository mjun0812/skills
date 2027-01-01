# report.json の形式と集計規則

`$work_dir/report.json`を次の形で、会話の言語で書く。対象期間に活動がない項目は`stats`と`sections`の両方から外す。「操作なし」だけの行も作らない。

```json
{
  "lang": "ja",
  "title": "example 週次作業 10/18–10/24",
  "heading": "example 週次作業 (octocat)",
  "meta": "対象期間: 2026-10-18 (日) 〜 2026-10-24 (土) / example の repo とエージェントとの session",
  "stats": [{ "value": 3, "label": "PR を merge (うち Bot 1)" }],
  "sections": [
    {
      "heading": "Pull Request",
      "groups": [
        {
          "label": "api",
          "theme": "batch の安定化",
          "items": [
            {
              "number": 287,
              "url": "https://github.com/example/api/pull/287",
              "state": "merged",
              "title": "fix: DB への接続のタイムアウトを 60 秒に延ばす",
              "note": "約 12 時間の処理の後、最初の接続が既定の 10 秒でタイムアウトしていた",
              "date": "10/18"
            }
          ]
        },
        {
          "label": "Bot",
          "theme": "依存更新の merge",
          "items": [
            {
              "title": "web: cryptography 50.0.1、vite 8.1.0",
              "links": [
                { "text": "web#161", "url": "https://github.com/example/web/pull/161" },
                { "text": "web#162", "url": "https://github.com/example/web/pull/162" }
              ],
              "date": "10/22"
            }
          ]
        }
      ]
    },
    {
      "heading": "エージェントとの作業",
      "groups": [
        {
          "label": "example/api",
          "items": [
            {
              "tag": "Claude Code",
              "title": "staging の batch が保存に失敗した原因を調べた",
              "note": "長時間の処理の後の再接続がタイムアウトしていると特定し、PR にした",
              "links": [{ "text": "api#287", "url": "https://github.com/example/api/pull/287" }],
              "date": "10/18–10/19"
            }
          ]
        }
      ]
    }
  ],
  "footer": "集計方法: user:example で involves / reviewed-by / review-requested:octocat と期間内の close を検索し、Claude Code と Codex の session ログを読んだ。期間は 2026-10-18〜2026-10-24 (Asia/Tokyo)。"
}
```

`title`は`<依頼での呼び名かowner名> <種類> <期間>`とし、`heading`では期間を`(<user>)`に替える。種類と期間は`日次作業 10/18`、`週次作業 10/18–10/24`、`月次作業 2026-10`、`四半期作業 2026 Q4`、それ以外の長さなら`作業報告 10/18–11/6`と書き、英語なら`weekly work 10/18–10/24`のようにする。

| 節                   | 載せるもの                                                                                    | groupの分け方                                               |
| -------------------- | --------------------------------------------------------------------------------------------- | ----------------------------------------------------------- |
| Pull Request         | 作成・merge・closeしたPRと、approveしたBotのPR                                                | repoとテーマごと。続けて、複数repoに入れた同じ変更、Botの順 |
| Issue                | 操作したIssue                                                                                 | 操作の種類ごと                                              |
| レビュー             | 他人のPRへのレビュー(Bot PRのapproveは除く)。期間の終了日が今日なら、レビュー待ちのPRも載せる | 操作の種類ごと                                              |
| エージェントとの作業 | session                                                                                       | repoごと。repoの外は「repo外」                              |

## スキーマ制約

`render_report.py`は次の制約を検証し、違反があればexit code 2で終了する。

- 必須フィールド: ルートでは`title`・`heading`・`meta`・`footer` (非空文字列)、`stats` (`{value: 整数, label: 非空文字列}`の配列、空配列可)、`sections` (1件以上)を必須とする。また`section`の`heading`と`groups` (1件以上)、`group`の`items` (1件以上)、`item`の`title`と`date`も省略できない。
- 空文字と空配列の禁止: 任意の`label`・`theme`・`note`・`tag`を含め、文字列フィールドに空文字や空白のみは入れない。`sections`・`groups`・`items`・`links`に空配列は入れない(`stats`のみ空配列可)。
- `number`+`url`と`links`の排他: 各`item`は「番号あり(整数の`number`と非空文字列の`url`の両方)」か「番号なし(`links`を持つ場合は非空配列で各要素に非空文字列の`text`・`url`)」のどちらか一方とし、`number` / `url`と`links`は併用できない。
- 混在禁止: 1つの`group`の`items`に、番号あり行と番号なし行を混在させられない。

## 集計・記述規則

- groupの中は日付の昇順にする。
- 複数repoに入れた同じ変更と、同じrepoのBotのPRは、それぞれ1行にまとめる。
- PRとIssueの`title`は元のタイトルのままにし、和文と英数字の間に半角スペースを入れる。1つのgroupに複数のrepoがあれば、先頭に`<repo名>: `を付ける。
- PRとIssueの`note`はタイトルだけで分からない背景・効果・数値やmergeせずcloseした理由を本文(`gh pr view` / `gh issue view --json body`)から1文で書く。タイトルで足りる行には付けない。
- `state`はPRとIssueでは`merged`・`open`・`closed`・`draft`、レビューした行では`approved`・`changes_requested`とし、Botの行には付けない。
- GitHubの3節には、会話ログの内容を書かない。
- sessionは1件を1行にし、`links`にはそのsessionで作成・更新したPRとIssueだけを並べる。期間が1か月以上なら、同じrepo・テーマのsessionを1行にまとめ、まとめた件数を`note`に書く。
- 発話の引用、認証情報、個人情報、作業ディレクトリのパスは書かない。
- 前回の報告を渡されたら、そこに載っているmerge・close・起票は除き、続いているレビュー待ちは残す。
- `footer`の最後に、除いたもの (`excluded`、動作確認や報告の作成だけのsession、前回との重複など) と理由を書く。
