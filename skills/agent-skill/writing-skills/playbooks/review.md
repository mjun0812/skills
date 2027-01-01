# レビューする

skillもほかのファイルも編集しない。対象が分からなければ尋ねる。複数あれば、skillごとに行う。指定されたパスにSKILL.mdが無ければ、その旨を報告して終了する。

1. SKILL.mdと付属ファイルをすべて読み、読むだけで真偽が決まることを確かめる: descriptionが[用途と発動条件](../principles/description-is-a-trigger.md)に合っているか(文字数は数えて判定する)、参照するファイル・script・コマンドが実在して同梱scriptを`--help`や読み取り専用の引数で実行できるか、使うファイルがskillのディレクトリに収まっているか、完了の条件と副作用の範囲が読み取れるか、SKILL.mdの本文が500行以下か。
2. [シナリオテスト](scenario-test.md)の手順で、同じシナリオをskillなしとskillありで実行する。構成、文体、短さは、実行の失敗として現れたときだけ問題にする。
3. 比較結果を示してから、[trigger test](trigger-test.md)に進む。
4. 途中で示した比較結果とtrigger testの集計を、最後の回答に次の形でまとめる。実行できなかった行には理由を書く。問題が無ければ、「問題と修正案」に「なし」と書く。skillの有無にかかわらず成功した指示も、該当箇所と両方の結果を示して削除を提案する。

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
