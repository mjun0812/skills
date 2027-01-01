---
name: github-fix-ci
description: 失敗しているCIの原因を調べて直す。
allowed-tools: Read, Edit, Write, Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(head:*), Bash(tail:*)
---

# CIの失敗の修正

失敗しているCIの原因を直す。PRがあれば、確認を取らずに修正をcommitしてpushする。PRが無ければ、commitとpushはユーザーに委ねる。

引数`PR number` (省略時は現在のbranchのPR)を対象にする。`--no-commit`ではファイルの修正まで、`--dry-run`では原因と直し方を示すまでで終える。

失敗したrunのSHAと対象branchの最新SHAを照合する。古いcommitだけが失敗していれば、コードを変えず、どのcommitの失敗かと最新のcheckの状態を伝える。CIの完了は待たない。

テストが落ちたら、PRの目的、実装の差分、テストの期待値を照合する。実装とテストのどちらが仕様どおりか決まらなければ、変更する前に双方の挙動を示して確認する。

失敗と成功が混在したら、PRの変更で説明できるか、同じ条件で再現するかを確かめる。不安定なテストを疑う場合はコードを変えず、PRとの関係と、テスト自体や実行環境のどちらに原因がありそうかを根拠と一緒に伝える。secret不足や権限不足などの環境起因のエラーでもコードを変えず、原因を報告して止まる。

commitするときは、今回修正したファイルだけを`git add <file>`でステージングし、無関係な変更やuntracked fileを含めない。報告には失敗の原因と直し方に加え、実行中のcheckがあれば名前を挙げる。修正したときは検証結果とcommit・pushの状況を示し、PRが無ければ残りのcommitとpushをユーザーに案内する。

commit messageは、PRの言語 (曖昧なら英語) で書く。

- 英語: `fix: resolve CI failures - <description>`
- 日本語: `fix: CI失敗を修正 - <説明>`
