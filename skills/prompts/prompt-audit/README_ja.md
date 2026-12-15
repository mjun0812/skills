# prompt-audit

[English](README.md)

Claude Codeに同梱された`claude-api` skillの`prompt-audit`を、名前で呼び出すためのaliasである。`/claude-api prompt-audit`という呼び方を覚えていなくても、`/prompt-audit`で実行できる。

`prompt-audit`は、CLAUDE.md・AGENTS.md・skill・tool descriptionなどのprompt textから、対象モデル・project・ほかの指示と合わなくなった指示を探す。結果は監査レポートと修正案のdiffで返し、編集はユーザーの同意を得てから適用する。

`disable-model-invocation: true`のskillである。ユーザーが名前で指定したときだけ実行し、実行中のagentが依頼文から自発的に選ぶことはない。

## 使い方

```text
/prompt-audit [<監査するファイルやディレクトリ>]
```

Codexでは`$prompt-audit`で指定する。

## 動作

- `claude-api` skillを`claude-api prompt-audit <引数>`の形で呼び、以降はその手順に従う。
- 引数でファイルやディレクトリを指定すると、それが監査の範囲になる。指定しなければ、作業ディレクトリ全体のprompt textが範囲になる。`~/.claude/`など作業ディレクトリの外にあるファイルは、引数で指定したときだけ範囲に入る。
- `claude-api` skillがインストールされていなければ、そのことを伝えて止まる。

Claude Codeの設定(`~/.claude/`を含む)だけを監査したいときは、`/doctor prompt-audit`も使える。

## 依存

- `claude-api` skill: Claude Codeに同梱されている。ほかの環境では[anthropics/skills](https://github.com/anthropics/skills/tree/main/skills/claude-api)からインストールする。
