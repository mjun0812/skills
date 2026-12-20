---
name: github-resolve-pr-comment
description: >-
  PRのレビューコメントだけを、現在の作業ツリーで確認して修正し、未解決のinline review threadに返信するSkill。
  ユーザーがこのSkillを名前で指定したときや、github-pr-fixから呼ばれたとき、現在の作業ツリーでレビューコメントだけに対応するよう指示されたときに使うこと。
  「レビューコメント来てるよ」「レビューコメントに対応して」のように作業場所を指定しない通常の依頼には使わない(github-pr-fixを使う)。
allowed-tools: Read, Edit, Write, Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(head:*), Bash(tail:*), Bash(jq:*), Bash(jafix:*), Bash(bash:*)
---

# Resolve PR Review Comments

PRのレビューコメント(inline review thread・review summary body・PR-level issue comment)に対応し、未解決のinline review threadすべてへGitHub上で返信するSkill。

## 完了条件

- **未解決のinline review thread(`isResolved=false`)すべてへ`scripts/post_review_reply.sh`で返信を投稿するまで完了としない**。修正・不採用・質問回答・対応済みのいずれも返信必須であり、チャット報告だけでは完了ではない
- GitHubへ投稿するのはinline review threadへの返信だけとし、review summary bodyとPR-level issue commentの結果は手順4のチャットサマリーへ載せる

## 引数

- `PR number`: 対象PR番号(省略時は現在ブランチのPR)
- `--dry-run`: 分類と対応方針の提示のみ。編集・commit・push・返信を一切しない

## 手順

### 1. 対象PRとコメントの取得

1. `owner/repo`(`gh repo view --json owner,name --jq '"\(.owner.login)/\(.name)"'`)とPR番号(省略時は`gh pr view --json number --jq '.number'`)を特定する。PRが無ければ中止する
2. 言語を決める(呼び出し元指定を優先。無ければPRタイトル・本文から判定し、曖昧なら英語)。commit messageと返信に使う
3. 次の3つを並列取得する
   - 未解決inline review thread(`isOutdated=true`やreview全体のstateで除外しない):

     ```bash
     bash <skill-dir>/scripts/fetch_review_threads.sh \
       --repo "<owner/repo>" --pr <number> --only-unresolved \
       > /tmp/pr-<number>-respond-threads.json
     ```

   - Review summary body(自分のレビューと本文が空の`APPROVED`を除く):

     ```bash
     gh pr view <number> --json reviews \
       --jq '.reviews | map(select(.state != "APPROVED" and (.body | length) > 0))' \
       > /tmp/pr-<number>-respond-reviews.json
     ```

   - PR-level issue comment:

     ```bash
     gh pr view <number> --json comments --jq '.comments' \
       > /tmp/pr-<number>-respond-issue-comments.json
     ```

4. 同一の話題はinline threadへ集約し、同一レビュアーが後続発言で明示的に撤回した指摘だけ除外する

### 2. 判断・修正・push

1. 各コメントを**Must Fix**(正しさ・仕様・テスト・CI・型・セキュリティ、`must`/`blocking`) / **Should Fix**(`nit`/`suggestion`などの改善提案) / **質問** / **情報共有**に分類する
   - Must Fixは原則修正する(修正不可なら技術的理由と代替案を返信)
   - Should Fixは妥当性・スコープ・リスクで採否を決め、不採用なら理由を返信する
   - 意図が不明確な指摘や大きな設計変更は、編集前にユーザーへ確認する
2. `--dry-run`時は分類と対応方針を提示して終了する
3. 変更があれば編集し、検出言語でcommit・pushする(変更無しならスキップ)

### 3. 全未解決inline threadへの返信

取得した全未解決threadへ、`root_comment_id`(スレッド先頭コメントの`databaseId`。途中コメントIDは404になる)宛てで返信する。

- 修正済み: 短いcommit SHAと変更内容(例: `abc1234 で修正しました。XをYに変更しました。` / `Fixed in abc1234. Changed X to Y.`)
- 不採用・議論: 技術的根拠と必要なら質問
- 質問・情報共有: 明確な回答または確認した旨

各本文を`/tmp/pr-reply-<root_comment_id>.md`へ書き出し(シェル引数渡し禁止)、日本語でひと言を超える本文かつ`jafix`が使える場合は`jafix check`で確認・修正してから投稿する。

```bash
bash <skill-dir>/scripts/post_review_reply.sh \
  --repo "<owner/repo>" \
  --pr <number> \
  --review-comment-id <root_comment_id> \
  --body-file /tmp/pr-reply-<root_comment_id>.md
```

取得した未解決thread件数と投稿成功件数が一致することを確認し、未返信が残っていれば投稿してから次へ進む。

### 4. 対応サマリーの表示

3種すべての対応結果をテンプレート([EN](references/comment_summary_template.md) / [JA](references/comment_summary_template_ja.md))でチャットへ表示する。review summary bodyとPR-level issue commentはGitHubへ返信しないため、回答・不採用理由を要約せず全文書く。
