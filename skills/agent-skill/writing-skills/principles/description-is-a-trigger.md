# descriptionに用途と発動条件を書く

- 何をするskillかと、いつ使うかを書く。ユーザーが実際に書く言い回しか、症状や状況を入れ、紛らわしい隣のskillがあれば「〜には使わない」と書く。
- 手順、保存先、出力の形を要約しない。agentが本文を読まずに、descriptionだけに従うことがある。
- 1024文字以内にし、`name`はディレクトリ名と同じ小文字のkebab-caseにする。

```yaml
# BAD: 手順を要約している
description: 実装計画を実行するSkill。taskごとにsubagentを起動し、task間でcode reviewを行う。

# BAD: いつ使うかが無い
description: 非同期テスト用のSkill。

# GOOD: 何をするかの1文と、発動条件
description: タイミングに依存して不安定なテストを安定させるSkill。ユーザーが「テストがflakyなので直して」と依頼したときや、実行ごとに成否が変わるときに使うこと。
```
