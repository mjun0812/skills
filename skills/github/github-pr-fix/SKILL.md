---
name: github-pr-fix
description: PRの指摘確認・対応、コンフリクト解消、CIの失敗をまとめて直す。コンフリクトだけ、CIだけの依頼には使わない。
allowed-tools: Skill, Write, Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(head:*), Bash(tail:*), Bash(jq:*), Bash(bash:*)
---

# GitHub PR Fix

PRのコンフリクト、CIの失敗、未対応のレビューの指摘を、専用のworktreeで直す。子skillが確認を求める条件(大きな設計変更、意図が分からない指摘、設計が両立しないコンフリクト、履歴の書き換え)に当たらない限り、確認を取らずにPRのhead branchへのpushと返信まで行う。元の作業ツリーでは編集やcommitを行わない。

引数はPR番号。省略すると、現在のbranchのPRを対象にする。PRが無いか、forkのheadへpushできなければ中止する。

1. `git worktree list`で、元の作業ツリー以外にこのPRの未commitの修正が残っているか調べる。残っていれば中止し、パスとbranch名を示して扱いを聞く。元の作業ツリーだけが編集中なら、PRのhead branchを開いていても、そのまま残して手順2へ進む。
2. PRのbase側のremoteから`refs/pull/<number>/head`をfetchし、その`FETCH_HEAD`を`git worktree add --detach`でcheckoutする。以降はそのworktreeで作業し、`git push <remote> HEAD:<head branch>`でpushする。forkのPRでは、headのrepositoryのURLへpushする。
3. `bash <skill-dir>/scripts/fetch_review_threads.sh --repo <base-owner/repo> --pr <number> --only-unresolved`で未解決のthreadを取得する。review本文とPRのコメントも調べ、未解決のthreadがあるか、自分以外の`APPROVED`以外の本文ありreviewかPRコメントに後続commitや自分のコメントで未対応の依頼・質問があるときだけ指摘対応の対象にする。見つかった問題だけを、次の順に、Skill toolで対応するskillを呼んで直す。1つが失敗しても次へ進む。
   1. コンフリクト: `git-fix-conflict`
   2. CIの失敗: `github-fix-ci`。実行中のcheckは待たず、最後の報告に書く
   3. 未対応の指摘(未解決のthread、上記のreview本文・PRコメント): `github-resolve-pr-comment`

   どのskillにも、PR番号、worktreeのパス、base branch、手順2のpushのコマンド、PRのタイトルと本文の言語を渡し、worktreeの外は編集しないと伝える。

4. pushした修正があれば、PRの本文のうち事実と合わなくなった記述だけを直し、本文に無い新しい挙動の変更を足す。見出しとほかの記述は保ち、修正の経緯は書かない。他人のPRなら本文を更新せず、書き換えた後の文の案を最後の報告に載せる。
5. 未commitの変更が無く、`git merge-base --is-ancestor <worktreeのHEAD> <最新のPR head>`でpush済みを確認できたときだけ、今回作ったworktreeを消す。それ以外は残し、パスと理由を報告する。削除に失敗したときや承認を拒否されたときは、forceや再帰削除などの別手段で迂回せずそのまま報告し、親ディレクトリーやほかのworktreeには触らない。
6. 依頼の言語に合わせて[日本語](references/summary_template_ja.md)か[英語](references/summary_template.md)の書式で報告し、呼び出した各skillの報告の全文を順に添える。
