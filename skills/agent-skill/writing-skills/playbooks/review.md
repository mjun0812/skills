# レビューする

skillもほかのファイルも編集しない。対象が分からなければ尋ねる。複数あれば、skillごとに行う。

1. SKILL.mdと付属ファイルをすべて読み、読むだけで真偽が決まることを確かめる: descriptionが[用途と発動条件](../principles/description-is-a-trigger.md)を示しているか、参照するファイルとコマンドが実在して動くか、使うファイルがskillのディレクトリに収まっているか、完了の条件と副作用の範囲が読み取れるか。
2. [シナリオテスト](scenario-test.md)の手順で、同じシナリオをskillなしとskillありで実行する。構成、文体、短さは、実行の失敗として現れたときだけ問題にする。
3. 比較結果を示してから、[trigger test](trigger-test.md)に進む。
4. 途中で示した比較結果とtrigger testの集計を、最後の回答に次の形でまとめる。実行できなかった行には理由を書く。skillの有無にかかわらず成功した指示も、該当箇所と両方の結果を示して削除を提案する。

   ```text
   ## skills/example-skill/

   ### 実行結果

   | シナリオ | skillなし | skillあり | 判定 |
   | --- | --- | --- | --- |
   | tagが1つも無いrepoでrelease noteの作成を依頼 | 全commitから作った | 何も作らずに終了した | skillが結果を悪くしている |

   ### trigger test

   (trigger-test.md の「報告する」の内容)

   ### 問題と修正案

   - tagが無いrepoでrelease noteを作らない
       根拠: skillありのsubagentが「前回のtagが見つからないため作成できません」と答えた (SKILL.md 12行目)
       修正案: 手順1に「tagが無ければ最初のcommitからを対象にする」を加える
   ```
