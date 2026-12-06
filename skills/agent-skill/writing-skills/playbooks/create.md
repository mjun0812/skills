# 新しいskillを作る

1. **作るべきかを決める。** 次のどれかに当たるなら、skillを作らずに、代わりの手段をユーザーに伝えて終了する。
   - 一度きりの解決策
   - 他で十分に文書化されている標準的な慣行
   - プロジェクト固有の規約 (CLAUDE.mdやAGENTS.mdに書く)
   - lint、hook、validationで機械的に強制できる制約 (自動化する)
2. **失敗を観察する。** [scenario-test.md](scenario-test.md) の手順で、skillなしのagentにシナリオを実行させる。agentが失敗しなければ、skillを書かずに終了し、その結果を報告する。
3. **形式を選ぶ。** 観察した失敗を [principles/match-form-to-failure.md](../principles/match-form-to-failure.md) で分類する。
4. **書く。** 観察した失敗に対処する文だけを書く。
   - `name` と `description`: [principles/description-is-a-trigger.md](../principles/description-is-a-trigger.md)
   - 本文の量と分割: [principles/earn-context.md](../principles/earn-context.md)
   - ファイルの置き方、script、他のskillの呼び方、完了条件: [principles/self-contained.md](../principles/self-contained.md)
5. **確かめる。** 同じシナリオをskillありで実行し、失敗が消えたことを確かめる。続けて [trigger-test.md](trigger-test.md) でdescriptionを確かめる。
6. **抜け道を塞ぐ。** ルールを守らせるskillで、skillありのagentが言い訳をして従わなかった場合は、[principles/close-loopholes.md](../principles/close-loopholes.md) に従って直し、手順5を繰り返す。
7. **報告する。** 観察した失敗、書いたファイル、skillありの結果、trigger testの結果を伝える。

置き場所は、ユーザーの指定かrepositoryの規約に従う。どちらも無ければ、実行環境のskillsディレクトリ (Claude Codeでは `~/.claude/skills/`) に置く。commitは、ユーザーが依頼したときだけ行う。
