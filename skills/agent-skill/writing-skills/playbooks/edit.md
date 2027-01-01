# 既存のskillを直す

1. **読む。** 対象のSKILL.mdと、変更に関わる付属ファイルを読む。
2. **変更を分類し、テストを決める。** [principles/observe-before-writing.md](../principles/observe-before-writing.md) の表で、これから行う変更に当たるテストを決める。
3. **変更前を観察する。** 決めたテストを、編集する前のskillで実行する。テストが「なし」なら、この手順を飛ばす。
4. **編集する。** 観察した失敗、またはユーザーが指定した内容に対処する文だけを変える。出力の形を直すときは、重複する指示を短い型に置き換える。文を書く前に、変更に当たる原則を読む。
   - description: [principles/description-is-a-trigger.md](../principles/description-is-a-trigger.md)
   - agentの行動を変える本文: [principles/match-form-to-failure.md](../principles/match-form-to-failure.md)
   - ルールを守らせる文: [principles/close-loopholes.md](../principles/close-loopholes.md)
   - 文の追加や分割: [principles/earn-context.md](../principles/earn-context.md)
   - ファイル、script、他のskillの呼び出し: [principles/self-contained.md](../principles/self-contained.md)
5. **変更後を確かめる。** git管理下のskillでは、`bash <writing-skillsのディレクトリ>/scripts/description-changed.sh <対象のskillのパス>` を実行する。`CHANGED`なら[trigger test](trigger-test.md)を含める。編集前に決めたテストを、編集した後のskillで実行する。
6. 最後の回答に、変えたファイルとテスト結果を載せる。シナリオごとに「変更前の出力と問題点 → 同じ入力での変更後の出力」を示す。省いたテストは名前と理由を添える。

急いでいても、「読めば明快だ」「問題が出たらテストする」を理由にテストを省かない。commitは、ユーザーが依頼したときだけ行う。
