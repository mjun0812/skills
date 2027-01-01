---
name: github-resolve-pr-comment
description: 現在の作業ツリーで、PRのレビューの指摘だけを直して返信する。作業場所の指定が無ければgithub-pr-fixを使う。
allowed-tools: Read, Edit, Write, Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(head:*), Bash(tail:*), Bash(jq:*), Bash(jafix:*)
---

# Resolve PR Review Comments

引数の番号のPRか、番号が無ければ現在のbranchのPRを対象にする。PRが無ければ、別のPRを推測で選ばず、そのことを伝えて終える。`--dry-run`では、対応方針を示すだけで終える。

妥当な指摘を直し、確認を求めずにcommitとpushまで行う。大きな設計変更になる指摘と、意図が分からない指摘は、編集やそのthreadへの返信に先立ってユーザーへ聞き、回答を待つ。

未解決のthreadには、情報共有や取り下げられた指摘も含めて、すべてに返信する。GitHubに書き込むのはこの返信だけにする。

commitメッセージと返信は、PRのタイトルと本文の言語 (曖昧なら英語) で書く。`jafix`が使えれば、日本語の返信を`jafix check`で直してから投稿する。

最後に、review本文とPRコメントも含めたすべての対応結果を、修正・不採用・質問・情報共有に分けてチャットに書く。同じ修正で解決した指摘は1項目にまとめ、該当するコメントへのリンクをすべて添える。
