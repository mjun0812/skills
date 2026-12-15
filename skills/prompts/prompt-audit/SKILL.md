---
name: prompt-audit
description: >-
  `claude-api` skillの `prompt-audit` の手順で、CLAUDE.md・AGENTS.md・skill・tool descriptionなどのprompt textから、対象モデルやprojectに合わなくなった指示を監査するSkill。
  ユーザーがこのSkillを名前で指定したときだけ使うこと。
disable-model-invocation: true
---

# prompt-audit

`claude-api` skillがインストールされていれば、Skill toolで `claude-api prompt-audit <このskillに渡された引数>` の形で呼び、その手順に従う。

インストールされていなければ、[anthropics/skills](https://github.com/anthropics/skills)の `skills/claude-api/shared/prompt-audit.md` に、このskillに渡された引数を依頼として従う。WebFetchのように要約を返すtoolでは手順が欠けるため、`curl -fsSL https://raw.githubusercontent.com/anthropics/skills/main/skills/claude-api/shared/<file>` で一時ディレクトリに保存してから読む。手順が参照する `shared/` のほかのファイルも、必要になった時点で同じように取得する。

手順のファイルは大きいため、出力が途中で切れないように分割して最後まで読む。
