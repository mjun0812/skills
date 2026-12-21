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

## Arguments

- `--dry-run`: 検出のみ行い、ファイルは更新しない(差分プレビュー)
- `<path>`: 対象を絞り込むパス(任意。例: `docs/` や `README.md`。指定しない場合はリポジトリ全体)
- `language`: 更新時の文章言語(任意。指定しない場合は**既存ドキュメントの言語**を維持する)

## 対象ドキュメント

| 種別               | 検出パターン                                                         |
| ------------------ | -------------------------------------------------------------------- |
| Markdown           | `*.md`(`README.md`, `CLAUDE.md`, `docs/**/*.md` など)                |
| docstring/コメント | コード内の関数・クラスのdocstring、ファイル冒頭のheaderコメント      |
| OpenAPI/Swagger    | `openapi.{yaml,yml,json}`, `swagger.{yaml,yml,json}`                 |
| 設定ファイル例     | `.env.example`, `*.example.{yaml,toml,json,ini}`, `config.example.*` |

`node_modules/`, `.git/`, `dist/`, `build/`, `vendor/`, `.venv/`, `.mjun/` は常に除外する。`.mjun/`の計画や仕様を実装に合わせて書き換えない。

## 作業手順

### 1. 探索と照合

指定範囲で対象を列挙する。大規模ならパスを絞り、モノレポではパッケージごとに扱う。docstringとコメントは最近変更されたコードから調べる。対象がなければ「対象ドキュメントなし」と報告して終了する。

各記述を該当する実装と直接照合し、事実の誤りと記載漏れを探す。

- 関数・クラスの名前と引数、ファイルの移動、機能の追加・削除
- CLIの引数定義、APIのルート、設定の読み込み箇所
- 依存関係、バージョン、インストール手順

実装が見つからない、解釈が複数あるなど根拠が足りない箇所は推測で直さず、理由とともにスキップする。OpenAPI/Swaggerをコードから生成している場合も更新せず、ユーザーに知らせる。

### 2. 差分と更新

ファイル別・セクション別に現状と実装上の根拠を示す。

- `--dry-run`ではEdit・Writeを呼ばず、変更前後の案だけを示す。
- 通常は確認を挟まず、確かめた差分をすべてEditで更新する。変更は該当箇所だけに絞り、無関係なtypoや文体は直さない。`language`指定時だけ翻訳する。見出し階層、表・リストの形式、コードブロックの言語指定、docstringの様式を維持する。

`git add`も`git commit`も行わない。

### 3. 報告

ファイル数とセクション数、対象の一覧、スキップ箇所と理由を返す。`--dry-run`では「更新済み」を「更新予定」に替え、変更がないことを明記する。

```text
更新済み: 5セクション (3ファイル)
- README.md: インストール, 使い方
- docs/api.md: ユーザー作成, ユーザー更新
- src/cli.ts: parseArgs() docstring

スキップ: 1セクション
- docs/internal.md: "## 構成図" — 該当する実装が見つからず判断保留
```
