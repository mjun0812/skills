---
name: writing-skills
description: agent skill (SKILL.md) の作成・編集・レビュー・評価を行う。SKILL.mdを作るとき、直すとき、レビュー・評価するときは最初に必ず読み込む。
---

# Writing Skills

agentが実際に従い、contextに置く価値のあるskillを作る。判断の根拠は、実行して観察したagentの挙動に置く。SKILL.mdを読んで立てた予想は、試すシナリオの候補であって根拠ではない。

## playbook

依頼に合うplaybookを1つ選び、全文を読んでから、その手順に従う。

| 依頼                                      | playbook                                   |
| ----------------------------------------- | ------------------------------------------ |
| 新しいskillを作る                         | [playbooks/create.md](playbooks/create.md) |
| 既存のskillを直す                         | [playbooks/edit.md](playbooks/edit.md)     |
| 既存のskillを編集せずにレビュー・評価する | [playbooks/review.md](playbooks/review.md) |

playbookは、次の2つのテストを呼ぶ。テストを実行するときに全文を読む。

| 確かめること                   | テスト                                                   |
| ------------------------------ | -------------------------------------------------------- |
| descriptionでskillが選ばれるか | [playbooks/trigger-test.md](playbooks/trigger-test.md)   |
| agentがskillの本文に従うか     | [playbooks/scenario-test.md](playbooks/scenario-test.md) |

git管理下のskillを編集したら、[scripts/description-changed.sh](scripts/description-changed.sh)でdescriptionの変更を確かめる。

## 原則

playbookが指す原則は、適用する前に全文を読む。

- **観察してから書く** ([principles/observe-before-writing.md](principles/observe-before-writing.md)): skillの文を書く、変える、消すとき。どのテストを実行し、どのテストを実行しないかを決める
- **descriptionに用途と発動条件を書く** ([principles/description-is-a-trigger.md](principles/description-is-a-trigger.md)): `name` と `description` を書く、または変えるとき
- **形式を失敗に合わせる** ([principles/match-form-to-failure.md](principles/match-form-to-failure.md)): agentの行動を変える文を書くとき。禁止、レシピ、templateの欄、条件のどれで書くかを決める
- **抜け道を塞ぐ** ([principles/close-loopholes.md](principles/close-loopholes.md)): ルールを守らせるskillで、agentが言い訳をして従わないとき
- **contextに置く価値のある文だけを残す** ([principles/earn-context.md](principles/earn-context.md)): 文を足すとき、本文が長いとき、ファイルを分けるとき
- **skillだけで完結させる** ([principles/self-contained.md](principles/self-contained.md)): ファイル、script、他のskillの呼び出し、完了条件を書くとき
