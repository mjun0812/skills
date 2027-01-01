---
name: github-issue-resolve
description: GitHub Issueを、原因の調査からPRの作成まで通して解決する。
allowed-tools: Task, Read, Write, Edit, Glob, Grep, Bash(gh:*), Bash(git:*), Bash(jq:*), Bash(cd:*), Skill(git-commit), Skill(github-pr-create)
---

# GitHub Issue Resolve

Issueを調べ、専用のworktreeで実装し、独立したレビューを通してPRを作る。元の作業ツリーは変更しない。

引数はIssue番号。`--draft`ではdraft PRにし、`--dry-run`では実装方針を示して止まる。

## 中止するとき

次のどれかに当たれば、推測や回避策で進めず、中止してユーザーに伝える。

- Issueがclosedになっている。
- 方針を決める情報が欠けている。欠けた項目ごとに、選択肢か推奨案を添えて質問する。
- Issueの指示が、リポジトリの規約やコードの現状と矛盾する。両方の根拠を示し、どちらを優先するか尋ねる。

## 手順

1. Issueの本文、コメント、labelから受け入れ基準を決め、実装方針を示す。確認は取らずに次へ進む。
2. 最新のdefault branchから、branch `<type>/<Issue番号>-<slug>`と専用のworktreeを作る。`<type>`はConventional Commitsの種別、`<slug>`は40文字以内の英語のkebab-caseにする。
3. worktreeで実装する。テストスイートがあれば、振る舞いを変える前にテストを書き、失敗した出力を控える。レビュー(手順5)が終わるまで、commit・push・PR作成や、`git reset --hard`などの破壊的リセットは行わない。
4. CIやmanifestにある検証コマンドをすべて実行し、出力とexit codeをworktreeの外に保存する。この変更による失敗は直し、同じ原因で2回直しても通らなければ中止する。変更前から落ちているものは直さず、PRと最後の報告に書いて先へ進む。
5. 実装に関わっていないSubAgentに、[templates/reviewer-prompt.md](templates/reviewer-prompt.md)の絶対パスを最初に読ませ、レビューさせる。worktreeのパス、base branch、Issueの要約、受け入れ基準、実装方針、変更前のテストの失敗出力、手順4の保存先、変更前から落ちている検証を渡す。`VERDICT: APPROVED`のときだけ手順6へ進む。判定がなければ同じSubAgentに判定を求め、得られなければ中止する。`REJECTED`なら、指摘を直して手順4からやり直し、同じSubAgentに見直させる。2周で通らなければ、残った指摘を報告して中止する。
6. worktreeで、Skill toolで`git-commit`を呼び、続けて`github-pr-create`を呼ぶ。どちらにもIssueの言語を`language`で渡し、`github-pr-create`には`spec`にIssue番号を、指定があれば`--draft`を渡す。PRの本文に`Closes #<Issue番号>`が無ければ足す。
7. PRができ、未commitの変更も未pushのcommitも無ければ、worktreeとlocal branchを消す。それ以外は両方を残す。消せないときも強制しない。
8. Issue、branch、PRのURL、変更したファイル数と増減行数を報告する。worktreeを残したときは、そのパスと理由も書く。
