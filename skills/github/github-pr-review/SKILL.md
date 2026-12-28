---
name: github-pr-review
description: >-
  GitHubのPull Requestをコードレビューして投稿するSkill (self review対応)。
  ユーザーが「このPRをレビューして」のように依頼したときに使うこと。
allowed-tools: Task, Read, Write, AskUserQuestion, Skill(snapshot-review), Bash(git:*), Bash(gh:*), Bash(jq:*), Bash(jafix:*), Bash(mkdir:*), Bash(mktemp:*), Bash(rm:*), Bash(bash:*), Bash(python:*)
---

# Pull Request Review

PRのhead commitを専用worktreeへcheckoutし、Skill toolで`snapshot-review`を呼んで敵対的にレビューし、検証を通過した指摘だけをレポートとinline commentとして投稿するSkill。1回の実行で扱うPRは1件だけとし、複数PRを依頼されたら1件のPhase 4を終えてから次へ進む。

## Arguments

- `PR number`: 対象PR番号(省略時は現在ブランチのPR)
- `--auto`: Phase 2.3の投稿前確認を省く
- `--full`: 前回のレビュー以降の差分に絞らず、PR全体をレビューする(依頼文が全体の見直しを求めている場合も含む)

## Task

### Phase 1: 準備

#### Phase 1.1: 対象PRの特定

- PR番号指定あり → そのPRを使う
- 引数なし → 現在ブランチに紐づくopen PRがあれば確認なしで使う。無ければRemoteのopen PR一覧からAskUserQuestionで選んでもらう(0件なら終了)

#### Phase 1.2: PR情報と既存状態の収集

次を取得する:

- PR情報: repository名・タイトル・本文・base/head branch・最新head commit SHA(`<latest-commit-sha>`)
- CI結果: 失敗checkの名前・URL・関連ログ(あれば`snapshot-review`へ追加証拠として渡す)
- 自分の既存レビューとthread(resolved済みも含む。決着済み指摘の再提出を防ぐため他レビュアー分は取得しない):

```bash
bash "<skill-dir>/scripts/fetch_prior_findings.sh" --repo "<owner/repo>" --pr "<number>"
```

出力はPhase 1.3で`<review-temp-dir>/prior-findings.json`へ保存し、このskillが投稿した未resolveのthread(`by_skill == true`かつ`is_resolved == false`)のIDを`<existing-thread-ids>`、既存レビューIDを`<existing-review-ids>`として控える。

#### Phase 1.3: worktreeと入力ファイルの準備

1. 専用worktree pathを`<repo-root>/.tmp/<repo-name>-worktrees/pr-<number>-review`とする。既存worktreeに未commit変更があれば中止し、cleanなら作り直す
2. PRの最新head commitとbase branchを取得し、head commitをdetached状態でcheckoutする(以降の参照はすべてこのsnapshot内から行う)
3. `mktemp -d`で一意な`<review-temp-dir>`を作り、`<review-temp-dir>/prior-findings.json`を書き出す
4. このskillの前回のレビューと、その指摘を取得する(無ければ`null`)

```bash
bash "<skill-dir>/scripts/fetch_last_review.sh" --repo "<owner/repo>" --pr "<number>" \
  --prior-findings "<review-temp-dir>/prior-findings.json" > "<review-temp-dir>/last-review.json"
```

5. レビュー範囲・diff・変更ファイル・履歴を出力し、標準出力JSONの`baseline`を`<baseline-sha>`、`prBaseline`を`<pr-baseline-sha>`として控える。`--full`でなければ`--last-review`を渡す

```bash
bash "<skill-dir>/scripts/resolve_review_range.sh" \
  --repo "<owner/repo>" --pr "<number>" \
  --base-ref "<fetched-base-ref>" --head "<latest-commit-sha>" \
  --out-dir "<review-temp-dir>" [--last-review "<review-temp-dir>/last-review.json"]
```

当てはまるものを1行ずつ書き、`<review-scope>`とする(無ければ`なし`)。

- 積み上げPRで`dependencyPr`が返った: 依存PRの変更はレビュー対象外とする
- `baseline`と`prBaseline`が異なる: 今回の対象は`<baseline-sha>`より後の変更だけで、本文はPR全体の説明なので、対象外の変更についての主張は確かめない

### Phase 2: レビューとレポート生成

#### Phase 2.1: レビュー実行

Skill toolで`snapshot-review`を呼び、Claimを起動させて次の入力を渡す。レビュー失敗時は投稿・dismiss・resolveをせずPhase 4へ進み原因を報告する。

| 入力                       | 値                                                           |
| -------------------------- | ------------------------------------------------------------ |
| `<target-kind>`            | `GitHub PR #<number>`                                        |
| `<change-description>`     | `<pr-title-and-body>`                                        |
| `<review-scope>`           | Phase 1.3で書いた`<review-scope>`                            |
| `<changed-files-file>`     | `<review-temp-dir>/changed-files.txt`                        |
| `<diff-file>`              | `<review-temp-dir>/diff.patch`                               |
| `<change-history>`         | `<review-temp-dir>/commits.txt`                              |
| `<snapshot-path>`          | 専用worktreeの絶対パス                                       |
| `<baseline-id>`            | `<baseline-sha>`                                             |
| `<head-id>`                | `<latest-commit-sha>`                                        |
| `<additional-evidence>`    | 失敗CIのサマリ・check名・URL・関連ログ(無ければ`なし`)       |
| `<prior-findings-file>`    | `<review-temp-dir>/prior-findings.json`                      |
| `<open-findings-file>`     | `<review-temp-dir>/last-review.json`(中身が`null`なら`なし`) |
| `<open-findings-baseline>` | `<pr-baseline-sha>`                                          |

#### Phase 2.2: 校正とレポート生成

1. PRのタイトルと本文を`<review-temp-dir>/pr.md`へ書き出し、出力言語をscriptで決める(会話言語やグローバル指示に関わらずこの出力を使う)

   ```bash
   python "<skill-dir>/scripts/render_review.py" --pr-text "<review-temp-dir>/pr.md"
   ```

2. [確定指摘の書き方とfindings.json](references/findings.md)に従い、確定指摘を出力言語で校正して`<review-temp-dir>/findings.json`へ書き出す(件数・順序・採否・意味・対象範囲・`path` / `line` / `side`は変えない。確定指摘の内部レコードも保持する)
   - `baseline`と`prBaseline`が異なる場合だけ、`side`が`LEFT`の指摘を、原因に最も近いhead側の行へ移して`RIGHT`にする(GitHubの`LEFT`の行番号はPR全体のdiffのもので、今回のdiffとは一致しないため)。また、前回レビューしたcommitより後の変更を対象にし、前回の指摘と、それより前の未解決の指摘が直ったかを確かめたことを`notes`へ1行で書く
3. **公開境界**: public repositoryへ投稿するとき、private(internal含む) repositoryの情報を書かない(公開状態不明ならprivate扱い)。repository名・番号・URL・branch・固有パス・固有名詞を伏せ、確認した事実だけ残す
4. レポート(`report.md`)とinline comments(`comments.json`)を生成し、標準出力のVerdictを受け取る(検証エラー時は`findings.json`を直して再実行)

   ```bash
   python "<skill-dir>/scripts/render_review.py" \
     --pr-text "<review-temp-dir>/pr.md" \
     --findings "<review-temp-dir>/findings.json" \
     --out-dir "<review-temp-dir>"
   ```

5. 日本語出力かつ`jafix`が使える場合は(`--auto`でも)、空配列`[]`の一時JSONを`--posted`へ渡して`body.md`を生成し、`comments.json`の各`.body`をファイルへ書き出して`jafix check`をかける。妥当な指摘は`findings.json`を直して手順4から再実行する

#### Phase 2.3: 投稿前の確認

`--auto`未指定時のみ、次を提示してAskUserQuestionで「投稿する / 修正して再提示 / キャンセル」を確認する。

- VerdictとPhase 3.1で決まるGitHub API event
- `<review-temp-dir>/report.md`の全文
- 投稿後に片付ける(dismissまたは折りたたむ)既存レビュー件数とresolveする既存thread件数

「修正して再提示」は`findings.json`へ反映して手順4から再実行、「キャンセル」はPhase 3を省きPhase 4へ進む。

### Phase 3: 投稿と後始末

`--auto`またはPhase 2.3承認後のみ実行する。最初にPRの現在head commit SHAを再取得して`<latest-commit-sha>`と比べる。

- 一致しない場合:
  - 確定指摘1件以上 → `<latest-commit-sha>`へ`--event COMMENT`で投稿し、Phase 3.3は実行しない
  - 確定指摘0件 → 投稿・dismiss・resolveをすべて省きPhase 4へ進む

#### Phase 3.1: event種別の決定

- self review、またはhead commitが進んでいた場合 → `COMMENT`(レポート本文のVerdict表記は変えない)
- それ以外 → Phase 2.2のVerdict(`APPROVE` / `REQUEST_CHANGES`)をそのまま使う

#### Phase 3.2: レビューの投稿

本文とinline commentは必ず`scripts/post_review.sh`で投稿する(`gh pr review --body`や`gh api -f body=`は使わない)。成功時は標準出力へレビューURLが返る(diff外の指摘は標準エラーへ`Warning:`を出してreview本文へ載せるため、失敗と扱わない)。

```bash
bash "<skill-dir>/scripts/post_review.sh" \
  --repo "<owner/repo>" \
  --pr "<number>" \
  --commit "<latest-commit-sha>" \
  --event "<APPROVE|REQUEST_CHANGES|COMMENT>" \
  --pr-text "<review-temp-dir>/pr.md" \
  --findings "<review-temp-dir>/findings.json" \
  --out-dir "<review-temp-dir>"
```

#### Phase 3.3: 既存レビューの片付けとthreadのresolve

Phase 3.2の投稿成功後だけ実行する(対象ID一覧が空ならscriptを呼ばない)。

```bash
bash "<skill-dir>/scripts/retire_my_reviews.sh" \
  --repo "<owner/repo>" --pr "<number>" \
  --review-id "<id1>" --review-id "<id2>"

bash "<skill-dir>/scripts/resolve_review_threads.sh" \
  --thread-id "<id1>" --thread-id "<id2>"
```

### Phase 4: 終了処理

専用worktree・一時Git ref・`<review-temp-dir>`を削除する(中断時も同様)。`<latest-commit-sha>`に対する結果として次をまとめて提示する。

- `report.md`全文
- レビューURL(head更新で`COMMENT`投稿した旨、または未投稿なら理由)
- dismiss・折りたたみをしたレビュー件数とresolveしたthread件数(Phase 3.3実行時のみ)
