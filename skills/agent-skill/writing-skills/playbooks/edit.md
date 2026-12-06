# 既存のskillを直す

1. **読む。** 対象のSKILL.mdと、変更に関わる付属ファイルを読む。
2. **変更を分類し、テストを決める。** [principles/observe-before-writing.md](../principles/observe-before-writing.md) の表で、これから行う変更に当たるテストを決める。
3. **変更前を観察する。** 決めたテストを、編集する前のskillで実行する。テストが「なし」なら、この手順を飛ばす。
4. **編集する。** 観察した失敗、またはユーザーが指定した内容に対処する文だけを変える。文を書く前に、変更に当たる原則を読む。
   - description: [principles/description-is-a-trigger.md](../principles/description-is-a-trigger.md)
   - agentの行動を変える本文: [principles/match-form-to-failure.md](../principles/match-form-to-failure.md)
   - ルールを守らせる文: [principles/close-loopholes.md](../principles/close-loopholes.md)
   - 文の追加や分割: [principles/earn-context.md](../principles/earn-context.md)
   - ファイル、script、他のskillの呼び出し: [principles/self-contained.md](../principles/self-contained.md)
5. **変更後を確かめる。** 同じテストを、編集したあとのskillで実行する。git管理下のskillでは、先に `bash scripts/description-changed.sh <skillのパス>` を実行する。出力が `CHANGED` なのにtrigger testを決めていなかった場合は、trigger testを行う。
6. **報告する。** 変えたファイル、実行したテストと変更前後の結果、実行しなかったテストとその理由を伝える。

commitは、ユーザーが依頼したときだけ行う。
