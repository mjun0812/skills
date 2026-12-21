---
name: writing-skills
description: agent skillを作成・編集・レビューし、agentが実際に従うかを検証するSkill。ユーザーが「skillを作って」「このskillを直して」「このskillをレビューして」「このskillを評価して」と依頼したときや、deploy前にskillの動作を確かめるときに使うこと。
---

# Writing Skills

判断の根拠はagentを実行して観察した挙動に置く。読んで立てた予想はテストの題材にする。

依頼に合うplaybookを1つ選び、全文を読んで従う。指示された原則とテスト手順は適用前に全文を読む。

| 依頼                                      | playbook                                   |
| ----------------------------------------- | ------------------------------------------ |
| 新しいskillを作る                         | [playbooks/create.md](playbooks/create.md) |
| 既存のskillを直す                         | [playbooks/edit.md](playbooks/edit.md)     |
| 既存のskillを編集せずにレビュー・評価する | [playbooks/review.md](playbooks/review.md) |
