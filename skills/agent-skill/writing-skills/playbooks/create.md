# 新しいskillを作る

1. **作るべきかを決める。** 次のどれかに当たるなら、skillを作らずに、代わりの手段をユーザーに伝えて終了する。
   - 一度きりの解決策
   - 他で十分に文書化されている標準的な慣行
   - プロジェクト固有の規約 (CLAUDE.mdやAGENTS.mdに書く)
   - lint、hook、validationで機械的に強制できる制約 (自動化する)
2. **失敗を観察する。** [scenario-test.md](scenario-test.md) の手順で、skillなしのagentにシナリオを実行させる。agentが失敗しなければ、skillを書かずに終了し、その結果を報告する。
3. **形式を選ぶ。** 観察した失敗を [principles/match-form-to-failure.md](../principles/match-form-to-failure.md) で分類する。
4. **書く。** 除外する内容も含め、依頼の各条件を本文の1か所に書く。出力形式が決まっていれば、見出しの順や各行の書式はひな形で示す。手順には各欄を埋める判断基準と、ひな形で表せない条件を書く。観察した失敗を防ぐために必要な説明だけを補う。
   - `name` と `description`: [principles/description-is-a-trigger.md](../principles/description-is-a-trigger.md)
   - 本文の量と分割: [principles/earn-context.md](../principles/earn-context.md)
   - ファイルの置き方、script、他のskillの呼び方、完了条件: [principles/self-contained.md](../principles/self-contained.md)
5. **確かめる。** 同じシナリオをskillありで実行する。本文と実行結果を依頼の各条件と照合し、抜けや失敗が残れば文を直して繰り返す。agentが言い訳をして従わなければ、[抜け道を塞ぐ](../principles/close-loopholes.md)に沿って直す。
6. [trigger test](trigger-test.md)でdescriptionを確かめる。
7. 最後の回答には、書いたファイル、次の比較表、trigger testの場面別集計を順に載せる。途中で報告した結果も表に含める。

   | シナリオ | skillなしの実行結果                | skillありの実行結果                    |
   | -------- | ---------------------------------- | -------------------------------------- |
   | <入力>   | <実際の出力と、満たせなかった条件> | <同じ入力での出力と、条件を満たしたか> |

置き場所は指定かrepositoryの規約に従い、どちらも無ければ実行環境のskillsディレクトリにする。commitは、ユーザーが依頼したときだけ行う。
