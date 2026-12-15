# prompt-audit

[English](README.md)

Claude Codeに同梱された`claude-api` skillの`prompt-audit`を、名前で呼び出すためのaliasである。`claude-api`が無い環境では、[anthropics/skills](https://github.com/anthropics/skills/tree/main/skills/claude-api)から同じ手順を取得して実行する。`/claude-api prompt-audit`という呼び方を覚えていなくても、`/prompt-audit`で実行できる。

`prompt-audit`は、CLAUDE.md・AGENTS.md・skill・tool descriptionなどのprompt textから、対象モデル・project・ほかの指示と合わなくなった指示を探す。結果は監査レポートと修正案のdiffで返し、編集はユーザーの同意を得てから適用する。

`disable-model-invocation: true`のskillである。ユーザーが名前で指定したときだけ実行し、実行中のagentが依頼文から自発的に選ぶことはない。

## 使い方

```text
/prompt-audit [<監査するファイルやディレクトリ>]
```

Codexでは`$prompt-audit`で指定する。

## 動作

- `claude-api` skillがインストールされていれば、`claude-api prompt-audit <引数>`の形で呼び、以降はその手順に従う。
- インストールされていなければ、anthropics/skillsの`shared/prompt-audit.md`を`curl`で一時ディレクトリに保存し、その手順に従う。手順が参照する`shared/`のほかのファイルも、必要になった時点で同じ場所から取得する。
- 引数でファイルやディレクトリを指定すると、それが監査の範囲になる。指定しなければ、作業ディレクトリ全体のprompt textが範囲になる。`~/.claude/`など作業ディレクトリの外にあるファイルは、引数で指定したときだけ範囲に入る。
- 手順のファイルは大きいため、出力が途中で切れないように分割して最後まで読む。

Claude Codeの設定(`~/.claude/`を含む)だけを監査したいときは、`/doctor prompt-audit`も使える。

## 依存

- `claude-api` skill(任意): Claude Codeに同梱されている。無ければ、anthropics/skillsから手順を取得する。
- `curl`とGitHubへのネットワーク接続: `claude-api` skillが無いときに、手順の取得に使う。
