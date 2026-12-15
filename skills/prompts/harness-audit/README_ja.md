# harness-audit

[English](README.md)

Claude Codeに同梱された`claude-api` skillの`harness-audit`を、名前で呼び出すためのaliasである。`/claude-api harness-audit`という呼び方を覚えていなくても、`/harness-audit`で実行できる。

`harness-audit`は、agent harness(モデルの周りのコード)から、古いモデル向けに書かれた部分を探す。対象は、loopの上限と停止条件、toolとその結果の扱い、context管理、sub-agent、モデルに注入するテキスト、request設定(model、effort、`max_tokens`など)、sessionの開始・再開時の処理である。結果は監査レポートと修正案のdiffで返し、編集はユーザーの同意を得てから適用する。prompt textそのものは[prompt-audit](../prompt-audit/README_ja.md)で監査する。

`disable-model-invocation: true`のskillである。ユーザーが名前で指定したときだけ実行し、実行中のagentが依頼文から自発的に選ぶことはない。

## 使い方

```text
/harness-audit [<監査するファイルやディレクトリ>]
```

Codexでは`$harness-audit`で指定する。

## 動作

- `claude-api` skillを`claude-api harness-audit <引数>`の形で呼び、以降はその手順に従う。
- 引数でファイルやディレクトリを指定すると、それが監査の範囲になる。指定しなければ、作業ディレクトリ全体が範囲になる。
- `claude-api` skillがインストールされていなければ、そのことを伝えて止まる。

## 依存

- `claude-api` skill: Claude Codeに同梱されている。ほかの環境では[anthropics/skills](https://github.com/anthropics/skills/tree/main/skills/claude-api)からインストールする。
