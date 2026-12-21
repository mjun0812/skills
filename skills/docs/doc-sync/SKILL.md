---
name: doc-sync
description: >-
  リポジトリ内のドキュメントを実際の実装と比較し、乖離している箇所を検出して更新するSkill。
  検出した全乖離を確認なしで一括更新し、`--dry-run`指定時は更新せず差分のみ報告する。
  ユーザーがこのSkillを名前で指定したときだけ使うこと。
allowed-tools: Read, Edit, Write, Glob, Grep, Bash(find:*), Bash(rg:*), Bash(grep:*), Bash(git:*), Bash(ls:*), Bash(cat:*), Bash(head:*), Bash(tail:*), Bash(wc:*)
disable-model-invocation: true
---

# doc-sync

リポジトリ内のドキュメントを実装と比べ、古い記述や抜け落ちた変更を検出して更新する。commitは行わない。

## Arguments

- `--dry-run`: 検出と修正案の提示のみ行い、ファイルを編集しない
- `<path>` (任意): 対象を絞り込むパス(省略時はリポジトリ全体)
- `language` (任意): 更新時の文章言語(省略時は既存ドキュメントの言語を維持)

## 対象ドキュメント

| 種別               | 対象パターン                                                         |
| ------------------ | -------------------------------------------------------------------- |
| Markdown           | `*.md` (`README.md`, `CLAUDE.md`, `docs/**/*.md`など)                |
| docstring/コメント | 関数・クラスのdocstring、ファイル冒頭コメント                        |
| OpenAPI/Swagger    | `openapi.{yaml,yml,json}`, `swagger.{yaml,yml,json}`                 |
| 設定ファイル例     | `.env.example`, `*.example.{yaml,toml,json,ini}`, `config.example.*` |

除外パス: `node_modules/`, `.git/`, `dist/`, `build/`, `vendor/`, `.venv/`, `.mjun/`。
`.mjun/`配下のspec・steering・実験計画はコードに先行する意図文書または専用skillが管理する文書のため、実装へ合わせて書き換えない。

## 手順

### 1. 探索と乖離検出

1. 指定パス(省略時はリポジトリ全体)から対象ドキュメントを列挙する。1件も無ければ報告して終了する。
   - docstring/コメントは全件スキャンせず、直近の変更ファイル(`git log`等)を起点にする。
   - リポジトリが大きい場合は`README.md`・`docs/`・`CLAUDE.md`など主要文書を優先する。
2. 各ドキュメントの記述を実装の該当箇所と比べ、**事実が古い・間違っている箇所だけ**を抽出する。
   - 実装を読まずに推測で書かない。
   - 実装由来のスキーマ自動生成ツール(zod-to-openapi等)で管理されているOpenAPI/Swaggerは手編集せず、通知だけ行う。

### 2. 更新と報告

1. `--dry-run`が無ければ、検出した乖離を最小限の範囲で更新する。
   - 元の言語(明示指定がない限り)・文体・見出し階層・表や箇条書きの形式・docstringスタイルを維持する。
   - 文体の好み、typo修正、構成改変など無関係な変更は行わない。
   - 実装の意図が不明確または判断に迷う箇所は更新せずスキップする。
2. ファイル単位 → セクション単位の乖離一覧と、更新(または`--dry-run`時は更新予定＋before/after)・スキップの要約を報告する:

```text
更新済み: 3セクション (2ファイル)
- README.md: インストール, 使い方
- src/cli.ts: parseArgs() docstring

スキップ: 1セクション
- docs/internal.md: "## 構成図" — 該当する実装が見つからず判断保留
```
