---
name: doc-sync
description: リポジトリのドキュメントを実装と比べ、食い違いを直す。名前で指定されたときだけ使う。
allowed-tools: Read, Edit, Write, Glob, Grep, Bash(find:*), Bash(rg:*), Bash(grep:*), Bash(git:*), Bash(ls:*), Bash(cat:*), Bash(head:*), Bash(tail:*), Bash(wc:*)
disable-model-invocation: true
---

# doc-sync

リポジトリのドキュメント (docstring、OpenAPI、設定ファイル例も含む) を実装と比べ、古い記述と抜け落ちた変更だけを、確認を取らずに直す。commitはしない。

引数にパスがあれば、対象をその範囲に絞る。`--dry-run`では編集せず、変更箇所ごとに元の記述とそのまま置き換えられる修正案を対にして示す。`language`があれば、書き換える箇所だけをその言語で書く。

- 正しい記述への補足、誤字の修正、文体や構成の変更はしない。
- docstringは、最近変更されたファイルから調べる。
- 実装から生成されるファイルは手で編集しない。古ければ再生成が必要な箇所を報告し、生成コマンドが見つかれば添える。
- 依存先(`vendor/`、`node_modules/`、`.venv/`)、ビルド出力(`dist/`、`build/`)、`.mjun/`の計画や仕様は変更しない。
- 既定値などの動作は、commit messageや仕様と食い違っていても、今の実装に合わせて直し、食い違いを報告に添える。実装とテストも食い違う箇所は変更せず、スキップ欄に実装・テスト・文書それぞれの値を並べる。
- 対応する実装が見つからない記述は、変えずにスキップとして報告する。

最後に、ファイルごとに変更した節・関数・設定項目の名前を挙げ、次の形で報告する。`--dry-run`では「更新済み」を「更新予定」とする。

```text
更新済み: 3セクション (2ファイル)
- README.md: インストール, 使い方
- src/cli.ts: parseArgs() docstring

スキップ: 1セクション
- docs/internal.md: "## 構成図" — 該当する実装が見つからず判断保留
```
