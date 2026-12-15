---
name: prompt-audit
description: >-
  `claude-api` skillの `prompt-audit` を呼び、CLAUDE.md・AGENTS.md・skill・tool descriptionなどのprompt textから、対象モデルやprojectに合わなくなった指示を監査するSkill。
  ユーザーがこのSkillを名前で指定したときだけ使うこと。
disable-model-invocation: true
---

# prompt-audit

`claude-api` skillがインストールされていれば、Skill toolで `claude-api prompt-audit <このskillに渡された引数>` の形で呼び、その手順に従う。インストールされていなければ、そのことをユーザーに伝えて止める。
