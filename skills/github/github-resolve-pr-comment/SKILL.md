---
name: github-resolve-pr-comment
description: 現在の作業ツリーで、PRのレビューの指摘だけを直して返信する。作業場所の指定が無ければgithub-pr-fixを使う。
allowed-tools: Read, Edit, Write, Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(head:*), Bash(tail:*), Bash(jq:*), Bash(jafix:*), Bash(bash:*)
---

# Resolve PR Review Comments

引数の番号のPRか、番号が無ければ現在のbranchのPRを対象にする。PRが無ければ、別のPRを推測で選ばず、そのことを伝えて終える。`--dry-run`では、対応方針を示すだけで終える。

`bash <skill-dir>/scripts/fetch_review_threads.sh --repo <owner/repo> --pr <number> --only-unresolved`で未解決のthreadを取得する。review本文とPRコメントの指摘も確認する。

レビュアーの表記(重要度ラベル・表現の強弱・review state)や投稿者(人間・bot)に関わらず、すべての指摘を等しく扱う。修正や返信を決める前に、対象コード・呼び出し元・テスト・仕様・git履歴で指摘の前提と主張を裏取りする。

裏取りの結果、妥当かつスコープ内の指摘を直し、確認を求めずにcommitとpushまで行う。事実誤認・すでに対処済み・仕様との矛盾・過剰設計・スコープ外・リスクが利得を上回る指摘はコードを変えず、確認した根拠を返信する。大きな設計変更になる指摘と、意図が分からない指摘は、編集やそのthreadへの返信に先立ってユーザーへ聞き、回答を待つ。

未解決のthreadには、情報共有や取り下げられた指摘も含めて、すべてに返信する。GitHubに書き込むのはこの返信だけにする。修正した指摘への返信にはpush済みのcommitのSHAを含める。

commitメッセージと返信は、PRのタイトルと本文の言語 (曖昧なら英語) で書く。`jafix`が使えれば、日本語の返信を`jafix check`で直してから投稿する。

返信はファイルに書き、各threadの先頭コメントに投稿する。

```bash
bash <skill-dir>/scripts/post_review_reply.sh --repo <owner/repo> --pr <number> --review-comment-id <root_comment_id> --body-file <file>
```

最後にreview本文とPRコメントも含め、[日本語](references/comment_summary_template_ja.md)か[英語](references/comment_summary_template.md)の書式で依頼の言語に合わせてチャットに報告する。review本文とPRコメントはGitHubへ返信しないため、回答や不採用理由を要約せず全文書く。同じ修正で解決した指摘は1項目にまとめ、指摘者と各コメントへのリンクをすべて残す。
