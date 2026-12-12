---
name: github-resolve-pr-comment
description: >-
  PRのレビューコメントだけを、現在の作業ツリーで確認して修正し、未解決のinline review threadに返信するSkill。
  ユーザーがこのSkillを名前で指定したときや、github-pr-fixから呼ばれたとき、現在の作業ツリーでレビューコメントだけに対応するよう指示されたときに使うこと。
  「レビューコメント来てるよ」「レビューコメントに対応して」のように作業場所を指定しない通常の依頼には使わない(github-pr-fixを使う)。
allowed-tools: Read, Edit, Write, Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(head:*), Bash(tail:*), Bash(jq:*), Bash(jafix:*), Bash(bash:*)
---

# Resolve PR Review Comments

PRのレビューコメント(inline review thread、review summary body、PR-level issue comment)に対応し、未解決のinline review threadすべてにGitHub上で返信するSkill。

## 完了条件

- **未解決のinline review thread (`isResolved=false`) すべてに `scripts/post_review_reply.sh` で返信を投稿するまで完了としない**。修正・不採用・質問回答・既に対応済みのいずれであっても返信は必須であり、コードを直してチャットで報告しただけでは完了ではない。
- GitHubへ投稿するのはinline review threadへの返信だけにする。review summary bodyとPR-level issue commentの結果は、手順4のチャットサマリーに記載する。

## 引数

- `PR number`: 対象PR番号(省略時は現在ブランチのPR)
- `--dry-run`: 分類と対応方針の提示のみ行い、編集・commit・push・返信を一切行わない

## 手順

### 1. 対象PRとコメントの取得

1. `owner/repo` と対象PR番号を特定する(`gh repo view --json owner,name --jq '"\(.owner.login)/\(.name)"'`、番号省略時は `gh pr view --json number --jq '.number'`)。PRが無ければ中止する。
2. PRのタイトルと本文から言語を検出する(曖昧なら英語)。commit messageと返信はこの言語で書く(呼び出し元から言語指定があればそれを使う)。
3. 次の3つを並列に取得する。

- **未解決のinline review thread**: `isOutdated=true` やreview全体のstateでは除外しない。

  ```bash
  bash <skill-dir>/scripts/fetch_review_threads.sh \
    --repo "<owner/repo>" --pr <number> --only-unresolved \
    > /tmp/pr-<number>-respond-threads.json
  ```

- **Review summary body**: 自分のレビューと本文が空の `APPROVED` を除く。

  ```bash
  gh pr view <number> --json reviews \
    --jq '.reviews | map(select(.state != "APPROVED" and (.body | length) > 0))' \
    > /tmp/pr-<number>-respond-reviews.json
  ```

- **PR-level issue comment**:

  ```bash
  gh pr view <number> --json comments --jq '.comments' \
    > /tmp/pr-<number>-respond-issue-comments.json
  ```

4. 同一の話題はinline threadへ集約し、同一レビュアーが後続発言で明示的に撤回した指摘だけ除外する。

### 2. 判断・修正・push

1. 各コメントを **Must Fix** / **Should Fix** / **質問** / **情報共有** に分類する。
   - **Must Fix**(正しさ・仕様・テスト・CI・型・セキュリティ、または `must`/`blocking` 明示): 原則修正する。修正できない場合は技術的理由と代替案を返信する。
   - **Should Fix**(改善提案、`nit`/`suggestion`): 妥当性・スコープ・リスクで採否を決め、不採用なら理由を返信する。
   - 意図が不明確な指摘や大きな設計変更は、編集前にユーザーへ確認する。
2. `--dry-run` 指定時は、分類と対応方針を提示して終了する。
3. コード変更があれば編集し、検出言語のメッセージでcommit・pushする(変更が無ければスキップ)。

### 3. 全未解決inline threadへの返信 (必須)

Step 1で取得したすべての未解決threadに、`root_comment_id`(スレッド先頭コメントの `databaseId`、途中コメントIDだと404になる)宛てで返信する。

- **修正済み**: 短いcommit SHAと変更内容(例: `abc1234 で修正しました。XをYに変更しました。` / `Fixed in abc1234. Changed X to Y.`)
- **不採用・議論**: 技術的根拠と必要なら質問
- **質問・情報共有**: 明確な回答または確認した旨

各スレッドの本文を `/tmp/pr-reply-<root_comment_id>.md` に書き出し(シェル引数での本文渡しは禁止)、日本語でひと言を超える本文かつ `jafix` が使える場合は `jafix check` で確認して直してから投稿する。

```bash
bash <skill-dir>/scripts/post_review_reply.sh \
  --repo "<owner/repo>" \
  --pr <number> \
  --review-comment-id <root_comment_id> \
  --body-file /tmp/pr-reply-<root_comment_id>.md
```

**完了チェック**: 取得した未解決threadの件数と `post_review_reply.sh` の投稿成功件数が一致することを確認する。未返信のスレッドが残っていれば投稿してから次へ進む。

### 4. 対応サマリーの表示

3種すべてのコメントの対応結果をチャットに表示する(template: [EN](references/comment_summary_template.md) / [JA](references/comment_summary_template_ja.md))。review summary bodyとPR-level issue commentはGitHubに返信しないため、回答や不採用理由は要約せず全文を書く。
