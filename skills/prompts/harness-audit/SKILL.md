---
name: harness-audit
description: >-
  `claude-api` skillの `harness-audit` を呼び、agent harness (loop、tool、context管理、sub-agent、request設定など) のコードから、古いモデル向けに書かれた部分を監査するSkill。
  ユーザーがこのSkillを名前で指定したときだけ使うこと。
disable-model-invocation: true
---

# harness-audit

`claude-api` skillがインストールされていれば、Skill toolで `claude-api harness-audit <このskillに渡された引数>` の形で呼び、その手順に従う。インストールされていなければ、そのことをユーザーに伝えて止める。
