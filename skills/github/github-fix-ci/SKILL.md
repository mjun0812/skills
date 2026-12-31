---
name: github-fix-ci
description: 失敗しているCIの原因を調べて直す。
allowed-tools: Read, Edit, Write, Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(head:*), Bash(tail:*)
---

# CIの失敗の修正

失敗しているCIの原因を直す。PRがあれば、確認を取らずに修正をcommitしてpushする。PRが無ければ、commitとpushはユーザーに委ねる。

引数`--no-commit`ではファイルの修正まで、`--dry-run`では原因と直し方を示すまでで終える。

CIの完了は待たない。flakyなテストの疑いは、コードを変えずに報告する。直し方を決められないときは、変更する前に確認する。

commit messageは、PRの言語 (曖昧なら英語) で書く。

- 英語: `fix: resolve CI failures - <description>`
- 日本語: `fix: CI失敗を修正 - <説明>`
