---
name: github-pr-review
description: Pull Requestをレビューし、結果をGitHubに投稿する。
allowed-tools: Task, Read, Write, AskUserQuestion, Skill(snapshot-review), Bash(git:*), Bash(gh:*), Bash(jq:*), Bash(jafix:*), Bash(mkdir:*), Bash(mktemp:*), Bash(rm:*), Bash(bash:*), Bash(python:*)
---

# Pull Request Review

PRのheadを専用のworktreeに固定し、`snapshot-review`の検証を通った指摘だけをGitHubに投稿する。複数のPRを頼まれたら、1件ずつ最後まで終える。

引数はPR番号。無ければ現在のbranchのPRを使い、それも無ければopenのPRから`AskUserQuestion`で選んでもらう。

- `--auto`: 投稿前の確認を省く。「投稿して」と頼まれただけでは省かない
- `--full`: 前回のレビュー以降に絞らず、PR全体をレビューする。全体の見直しを頼まれたときも同じ

`<skill-dir>`は、このSKILL.mdのディレクトリを指す。

## 1. 準備

1. PRのタイトルと本文、base branch、最新のhead commit (`<head>`)、失敗したCIのログを取得し、このskillが投稿した(`Reviewed by .+ at [0-9a-f]{40}`を含む)未片付けの既存レビューのIDを控える。
2. PRのbase側のremoteからbase branchと`refs/pull/<number>/head`をfetchする。PRのSHAが`<head>`と違えば手順1からやり直す。`<head>`を`<repo-root>/.tmp/<repo-name>-worktrees/pr-<number>-review`にdetachedでcheckoutする。そのworktreeがすでにあり、未commitの変更が残っていれば、消さずにユーザーに聞く。
3. `mktemp -d`で`<tmp>`を作り、PRのタイトルと本文を`<tmp>/pr.md`に書く。
4. worktreeで次を実行する。`--full`では`--last-review`を付けない。

   ```bash
   bash "<skill-dir>/scripts/fetch_prior_findings.sh" --repo "<owner/repo>" --pr "<number>" > "<tmp>/prior-findings.json"
   bash "<skill-dir>/scripts/fetch_last_review.sh" --repo "<owner/repo>" --pr "<number>" \
     --prior-findings "<tmp>/prior-findings.json" > "<tmp>/last-review.json"
   bash "<skill-dir>/scripts/resolve_review_range.sh" --repo "<owner/repo>" --pr "<number>" \
     --base-ref "<fetchしたbaseのref>" --head "<head>" --out-dir "<tmp>" --last-review "<tmp>/last-review.json"
   python "<skill-dir>/scripts/render_review.py" --pr-text "<tmp>/pr.md"   # 出力の言語を返す
   ```

5. `prior-findings.json`のうち、`by_skill`が`true`で`is_resolved`が`false`の`thread_id`を控える。

## 2. レビュー

Skill toolで`snapshot-review`を呼び、Claimも起動させて、次を渡す。レビューに失敗したら、何も投稿せずに「5. 終了」へ進み、原因を報告する。

- 変更の説明: `<tmp>/pr.md`
- 対象外: `resolve_review_range.sh`の出力に`dependencyPr`があれば、そのPRの変更。`baseline`と`prBaseline`が異なれば、`baseline`までの変更と、それについてのPR本文の主張
- snapshot: worktreeの絶対パス、`baseline`、`<head-id>`として`<head>`
- 差分: `<tmp>`の`diff.patch`、`changed-files.txt`、`commits.txt`
- 失敗したCIのcheckの名前、URL、ログ
- 以前の指摘とその対応: `<tmp>/prior-findings.json`
- `<tmp>/last-review.json`が`null`でなければ、`<open-findings-file>`としてそのパス、`<open-findings-baseline>`として`prBaseline`

## 3. レポート

1. [references/findings.md](references/findings.md)に従い、確定指摘を`<tmp>/findings.json`に書く。件数、採否、意味、`path`、`line`、`side`は変えない。
   - public repositoryのPRには、private repositoryの情報 (名前、番号、URL、固有の名称) を書かない。
   - `baseline`と`prBaseline`が異なれば、前回のレビューより後の変更だけを対象にしたことを`notes`に書き、`side`が`LEFT`の指摘だけは原因にもっとも近いhead側の行の`RIGHT`にする。
2. 次を実行する。`report.md`と`comments.json`ができ、判定が標準出力に出る。エラーが出たら`findings.json`を直す。

   ```bash
   python "<skill-dir>/scripts/render_review.py" --pr-text "<tmp>/pr.md" --findings "<tmp>/findings.json" --out-dir "<tmp>"
   ```

3. 日本語のレビューで`jafix`が使えれば、`--auto`でも`<tmp>/empty.json`に`[]`を書き、手順2のコマンドに`--posted "<tmp>/empty.json"`を加えて`body.md`を仮生成する。`body.md`、`report.md`、`comments.json`の各コメント本文を`jafix check`にかける。妥当な指摘は`findings.json`に反映し、手順2からやり直す。
4. `--auto`でなければ、`report.md`の全文を示し、`AskUserQuestion`で「投稿する / 修正して再提示 / キャンセル」から選んでもらう。直前の発話は要約されることがあるため、次の内容を`AskUserQuestion`の`question`欄に含める。
   - `report.md`と同じ順で、各指摘の番号、ファイルパスと行番号、要旨。指摘がなければ「指摘なし」
   - 全文を読める`<tmp>/report.md`の絶対パス
   - 判定、投稿の種別、投稿後に片付けるレビューとthreadの件数

## 4. 投稿

投稿の種別は判定のとおり`APPROVE`か`REQUEST_CHANGES`とし、自分のPRでは`COMMENT`にする。

投稿の直前に、PRのheadを取得し直す。`<head>`から進んでいれば、種別を`COMMENT`にして`<head>`に投稿し、既存のレビューは片付けない。指摘が0件なら投稿もしない。

投稿には必ず`post_review.sh`を使い、`gh pr review --body`や`gh api -f body=`は使わない。diff外の指摘は標準エラーに`Warning:`を出してレビュー本文へ載せるため、失敗扱いしない。

```bash
bash "<skill-dir>/scripts/post_review.sh" --repo "<owner/repo>" --pr "<number>" --commit "<head>" --event "<種別>" \
  --pr-text "<tmp>/pr.md" --findings "<tmp>/findings.json" --out-dir "<tmp>"
```

投稿できたら、準備で控えたIDのレビューとthreadを片付ける。それぞれの対象ID一覧が空なら、該当スクリプトは呼ばない(引数0件でexit code 2になる)。

```bash
bash "<skill-dir>/scripts/retire_my_reviews.sh" --repo "<owner/repo>" --pr "<number>" --review-id "<id>" [--review-id "<id>"]...
bash "<skill-dir>/scripts/resolve_review_threads.sh" --thread-id "<id>" [--thread-id "<id>"]...
```

## 5. 終了

中断したときも、worktree、一時的なGit ref、`<tmp>`を消す。

`report.md`の全文、投稿したレビューのURL、片付けたレビューとthreadの件数を示す。headが進んでいたか、投稿しなかったときは、その事情も書く。
