# descriptionには発動条件だけを書く

agentはdescriptionだけを読んで、skillを読み込むかどうかを決める。descriptionは「今このskillを読むべきか」に答える。

- 1文目で、何をするskillかを述べる
- 続けて、いつ使うかを書く。ユーザーが実際に書く依頼フレーズ (「〜して」と依頼したら使うこと)、症状、状況を入れる
- 誤って選ばれやすい隣接ケースがあれば、「〜の場合は使わない」と書く
- 手順やワークフローを要約しない
- 「私が」「あなたは」を主語にせず、語りかけない。descriptionはsystem promptに入る
- 特定の技術に固有のskillでなければ、発動条件を技術に依存しない言葉で書く
- 1024文字以内に収める

**手順を要約しない理由:** descriptionが手順を要約していると、agentは本文を読まずにdescriptionに従うことがある。「task間でcode reviewを行う」と書かれたdescriptionを読んだagentは、本文が2段階のreviewを定めていても、reviewを1回しか行わなかった。

```yaml
# BAD: 手順を要約している
description: 実装計画を実行するSkill。taskごとにsubagentを起動し、task間でcode reviewを行う。

# BAD: いつ使うかが無い
description: 非同期テスト用のSkill。

# GOOD: 何をするかの1文と、発動条件
description: タイミングに依存して不安定なテストを安定させるSkill。ユーザーが「テストがflakyなので直して」と依頼したときや、実行ごとに成否が変わるときに使うこと。
```

`name` は英小文字、数字、ハイフンだけで書き、ディレクトリ名と一致させる。
