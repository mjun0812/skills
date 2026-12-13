---
name: github-pr-review
description: >-
  GitHubのPull Requestを敵対的にコードレビューし、検証を通過した指摘だけをレビューレポートとinline commentで投稿するSkill。self reviewにも対応する。
  ユーザーが「このPRをレビューして」のように依頼したら使うこと。
allowed-tools: Task, Read, Write, AskUserQuestion, Skill(snapshot-review), Bash(git:*), Bash(gh:*), Bash(jq:*), Bash(jafix:*), Bash(mkdir:*), Bash(mktemp:*), Bash(rm:*), Bash(bash:*), Bash(python:*)
---

# Pull Request Review

PRのhead commitをworktreeにチェックアウトしてsnapshotとし、`snapshot-review` skillでレビューする。
`snapshot-review` は、Finder、Claim、VerifierのSubAgentで指摘候補を探して検証し、確定指摘と変更全体の影響を返す。
再現できて影響が中以上の確定指摘と、再現できなくても影響が高い確定指摘を要修正事項として、それ以外の確定指摘を参考の指摘として、レビューレポートとinline commentに投稿する。
レビューレポートには、変更全体の影響を指摘とは別の節に載せる。変更全体の影響はVerdictを変えない。

## Arguments

- `PR number`: レビューするPR番号 (optional, defaults to PR for current branch)
- `--auto`: Phase 2.3のユーザーによる投稿前確認を省く

## Task

1回の実行で扱うPRは1件だけとする。複数のPRのレビューを依頼された場合は、同じcontextで並行させず、1件のPhase 4が終わってから次のPRを始める。並行させると、別のPRのdiffや本文を入力として渡してしまう。

### Phase 1: 準備

#### Phase 1.1: 対象PRの特定

- **引数にPR番号が指定されている場合**: 指定されたPRを対象にする
- **引数なし**
  - **現在のブランチに紐づくopen PRが存在する場合**: そのPRをそのまま使用する(確認なし)
  - **現在のブランチに紐づくopen PRが存在しない場合**: RemoteのOpen PR一覧を取得し、`AskUserQuestion`でユーザーに対象PRを確認する。Open PRが1件もなければその旨を報告して終了する

#### Phase 1.2: PR情報とGitHub上の状態の収集

以下を取得する。

- PR情報: repository名、タイトル、本文、base・head branch、最新head commit SHA
- CI: checkの結果、失敗したcheckの名前・URL・取得可能な関連ログ
- 自分の既存レビュー: 以前に投稿した指摘と返信、`APPROVED` / `CHANGES_REQUESTED` レビューID

最新head commit SHAは `<latest-commit-sha>` として保持する。
CIの失敗はレポートの概要に記載し、`snapshot-review` へ追加証拠として渡す。
以前に投稿した指摘は、resolve済みのthreadも含めて返信とともに取得する。返信には、各指摘を修正したか、見送ったか、却下したかが記録されている。再レビューのたびに以前のthreadはresolveされるため (Phase 3.3)、未resolveのthreadだけを見ると前々回以前の判断が抜け落ち、決着済みの指摘を蒸し返すことになる。

```bash
bash "<skill-dir>/scripts/fetch_prior_findings.sh" --repo "<owner/repo>" --pr "<number>"
```

出力はPhase 1.3で `<review-temp-dir>/prior-findings.json` に書き出す。このうち `is_resolved` がfalseのthread IDを `<existing-thread-ids>`、レビューIDを `<existing-review-ids>` として保持する。

他のレビュワーのレビューやthreadは参照しない。初回レビューではどちらのID一覧も空になる。

#### Phase 1.3: worktreeとレビュー環境の準備

1. `<repo-root>/.tmp/<repo-name>-worktrees/pr-<number>-review` を専用worktree pathとする。
2. 同じpathのworktreeが存在し、未commit変更がある場合は中止する。cleanな場合のみ作り直してよい。
3. PRの最新head commitとbase branchを取得し、head commitをdetached状態で専用worktreeにcheckoutする。
4. 専用worktreeをレビュー対象のsnapshotとし、Phase 2以降では対象ファイルをすべてこのsnapshot内から参照する。
5. レビュー実行ごとに `mktemp -d` で一意な `<review-temp-dir>` を作成する。レビューへの大きな入力は、このdirectoryのファイルで渡す。
6. レビュー範囲を決め、diff、変更ファイル一覧、変更履歴を `<review-temp-dir>` に書き出す。

   ```bash
   bash "<skill-dir>/scripts/resolve_review_range.sh" \
     --repo "<owner/repo>" --pr "<number>" \
     --base-ref "<fetched-base-ref>" --head "<latest-commit-sha>" \
     --out-dir "<review-temp-dir>"
   ```

   標準出力のJSONの `baseline` を `<baseline-sha>` として保持する。baselineはbase branchとのmerge-baseで、base branchに後から入った変更をdiffに含めない。PRのcommitに未mergeの別のopen PRのheadが含まれる積み上げPRでは、そのheadがbaselineになる。このとき `dependencyPr` のPRの変更はレビュー対象外とし、その旨を `<pr-title-and-body>` の末尾に1行追記する。

7. Phase 1.2で取得した以前の指摘を `<review-temp-dir>/prior-findings.json` に書き出す。

### Phase 2: レビュー

#### Phase 2.1: レビューの実行

Skill toolで `snapshot-review` を呼び、次の入力を渡す。Claimは起動させる。

| 入力                    | 値                                                                                  |
| ----------------------- | ----------------------------------------------------------------------------------- |
| `<target-kind>`         | `GitHub PR #<number>`                                                               |
| `<change-description>`  | `<pr-title-and-body>` (PRのタイトルと本文)                                          |
| `<changed-files-file>`  | `<review-temp-dir>/changed-files.txt`                                               |
| `<diff-file>`           | `<review-temp-dir>/diff.patch`                                                      |
| `<change-history>`      | `<review-temp-dir>/commits.txt`                                                     |
| `<snapshot-path>`       | Phase 1.3の専用worktreeの絶対パス                                                   |
| `<baseline-id>`         | `<baseline-sha>`                                                                    |
| `<head-id>`             | `<latest-commit-sha>`                                                               |
| `<additional-evidence>` | 失敗したCI結果のサマリとcheckの名前・URL・関連ログ。該当するCI結果がなければ `なし` |
| `<prior-findings-file>` | `<review-temp-dir>/prior-findings.json`                                             |

`snapshot-review` が確定指摘、変更全体の影響、件数を返したら、Phase 2.2へ進む。レビューできなかったと返した場合は、投稿、dismiss、resolveをせずにPhase 4へ進み、レビューできなかったことと原因を報告する。

#### Phase 2.2: 確定指摘の校正とレポートの生成

1. PRのタイトルと本文を `<review-temp-dir>/pr.md` に書き出す
2. 出力言語をscriptで決める。標準出力の `ja` または `en` を、ユーザーとの会話言語やグローバル指示に関係なく使う

   ```bash
   python "<skill-dir>/scripts/render_review.py" --pr-text "<review-temp-dir>/pr.md"
   ```

3. [確定指摘の書き方と findings.json](references/findings.md) に従い、確定指摘を出力言語で校正して `<review-temp-dir>/findings.json` に書き出す。件数、順序、採否、技術的な意味、対象範囲、`path` / `line` / `side` は変えない。`impact` には、verifierの `影響` を `高` は `high`、`中` は `medium`、`低` は `low` として書く。`snapshot-review` が変更全体の影響を返した場合は、`change_impact` の `level` に同じ対応で段階を、`description` に段落を出力言語で書く。返さなかった場合は `change_impact` を書かない
   - 実行順や分岐が原因で発生経路を追いにくい指摘には、`references/findings.md` に従って `execution_diagram` を付ける。GitHubの指摘詳細では「発生経路」の折りたたみ内にMermaid図と番号付きの経路が並ぶ
4. public repositoryへ投稿するとき、private (internalを含む) repositoryの情報を書かない。参照先の公開状態は書く前に確認し、確認できなければprivateとして扱う。伏せるときはrepository名、Issue/PR番号、URL、branch名、参照先固有のファイルパスや固有名詞を書かず、参照先で確認した事実だけを残す
5. 全文のレポートとinline commentsを生成する。並び順、連番、項目名、Verdict、フッターはscriptが決める。検証エラーが出た場合は`findings.json`を直して再実行する

   ```bash
   python "<skill-dir>/scripts/render_review.py" \
     --pr-text "<review-temp-dir>/pr.md" \
     --findings "<review-temp-dir>/findings.json" \
     --out-dir "<review-temp-dir>"
   ```

   スクリプトはチャット用の全文レポート(`report.md`)とinline comment(`comments.json`)を生成し、標準出力にVerdictを出す。`report.md`の判定と各指摘の評価はテキストで表示する。

   GitHubへの投稿では、`assets/github-pr-review/`のSVGを参照するライト・ダーク対応の1行の`<picture>`バッジで評価を表示する。`comments.json`の各inline commentでは影響と確信度のバッジを並べる。Phase 3.2で`post_review.sh`が生成するreview本文(`body.md`)では判定をバッジにし、diff外の指摘詳細にも影響と確信度のバッジを並べる。指摘一覧表のセルはテキストで表示する。

   `report.md`と`body.md`では、`# PR Review`の直下に概要文を置き、次に`## 判定`を載せる。`change_impact`があれば、判定の後に`## 変更の影響`の節を載せる。`report.md`には`<段階>: <段落>`を載せる。`body.md`では影響バッジの後に空行を入れ、次の段落に説明を載せる。

   Verdictは要修正事項が1件以上なら`REQUEST_CHANGES`、0件なら`APPROVE`になる。参考の指摘と変更全体の影響はVerdictを変えない。参考の指摘はレポートとinline commentに載せる。self reviewを含め、レポート内では`COMMENT`を使用しない。GitHub APIへ渡すeventはPhase 3.1で決める。

6. 日本語で出力し、`jafix` を使える場合は、`--auto` でも投稿文面を確認する。
   - 空配列 `[]` を書いた一時JSONファイルを手順5のコマンドに `--posted` で渡し、リンク追加前の `body.md` を生成する。
   - `comments.json` の各 `.body` を別々のMarkdownファイルに取り出す。`body.md` と各コメントのファイルに `jafix check` をかける。
   - 妥当な指摘は `findings.json` の文面を直し、手順5から再実行する。

確定指摘の内部レコードは校正後も保持する。

#### Phase 2.3: 投稿前の確認

`--auto` が指定されていない場合のみ実行する。

次をチャットに提示し、`AskUserQuestion` で「投稿する / 修正して再提示 / キャンセル」を確認する。承認されるまでPhase 3へ進まない。

- Verdictと、Phase 3.1で決まるGitHub APIのevent
- `<review-temp-dir>/report.md`の全文
- 投稿後にdismissする既存レビューとresolveする以前のthreadの件数

「修正して再提示」の場合は、指示を `findings.json` に反映してPhase 2.2の手順5から再実行し、再び確認する。「キャンセル」の場合はPhase 3を実行せずPhase 4へ進む。

### Phase 3: レビューの投稿と置き換え

`--auto` が指定されているか、Phase 2.3で投稿が承認された場合のみ実行する。
最初にPRの現在のhead commit SHAを再取得し、Phase 1で保持した`<latest-commit-sha>`と比較する。一致しない場合は次のとおりにしてPhase 4に進む。

- 確定指摘が1件以上: Phase 3.2の手順で `<latest-commit-sha>` に対して `--event COMMENT` で投稿する。古いcommitに対するVerdictで現在のPRを承認・差し戻ししないためにCOMMENTを使い、確定した指摘はPR上に残す。Phase 3.3は実行しない
- 確定指摘が0件: 投稿、dismiss、resolveをすべてスキップする

#### Phase 3.1: event種別の決定

- self reviewモードでは `--event COMMENT` を渡すが、body内のVerdict表記は元のまま(`APPROVE` または `REQUEST_CHANGES`)にする(GitHubの仕様で自分のPRに `APPROVE` / `REQUEST_CHANGES` は投稿できないため)。
- self review以外の通常レビューでは、Phase 2.2のVerdictをそのまま `--event` に渡す
- head commitが進んでいた場合は、self reviewかどうかに関係なく `--event COMMENT` を渡す

#### Phase 3.2: レビューの投稿

Phase 2.2の手順5と同じ`--pr-text`、`--findings`、`--out-dir`を`scripts/post_review.sh`に渡して、GitHub API経由でレビューを投稿する。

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

- 成功時はPRレビューのURLが標準出力に出力される
- scriptは`comments.json`のinline commentを下書きのreviewとして作り、そのURLへリンクする一覧表をreview本文(`<review-temp-dir>/body.md`)にして公開する。公開前に失敗した場合は、scriptが下書きを削除する
- レビュー本文とinline commentはscriptに生成・投稿させる。`gh pr review --body ...`、`gh api -f body=...`、シェル上で組み立てたJSON文字列の直接渡しは、引用符やJSONのエスケープが崩れるため使わない
- diffに含まれない`(path, line, side)`の指摘はinline commentにできない。`post_review.sh`は標準エラーに`Warning:`を出力し、その指摘の詳細をreview本文に載せる

#### Phase 3.3: 以前のレビューの後始末

Phase 3.2の投稿が成功した後にのみ実行し、最新レビューだけを現在有効なレビューとして残す。投稿が失敗した場合は何もしない(古いレビューを残すことで「新規レビューなし」の空白状態を回避する)。初回レビュー時は対象0で自然にスキップされる。

**既存レビューのdismiss**

Phase 1.2で取得した `<existing-review-ids>` (投稿前のsnapshot) を `--review-id` で渡す。

```bash
bash "<skill-dir>/scripts/dismiss_my_reviews.sh" \
  --repo "<owner/repo>" \
  --pr "<number>" \
  --review-id "<id1>" --review-id "<id2>"
```

`<existing-review-ids>` が空の場合はdismissスクリプトを呼び出さない。

**以前のinline commentのresolve**

Phase 1.2で取得した `<existing-thread-ids>` のthreadを、outdatedかどうかに関係なくすべてresolveする。最新headへの新しいレビューが投稿済みのため、以後は新しいレビューだけを対応対象とする。

```bash
bash "<skill-dir>/scripts/resolve_review_threads.sh" \
  --thread-id "<id1>" --thread-id "<id2>"
```

`<existing-thread-ids>` が空の場合はresolveスクリプトを呼び出さない。
スクリプトは指定されたthread IDだけをresolveする。

### Phase 4: 終了処理

レビュー用に作成したworktree、一時Git ref、`<review-temp-dir>` を削除する。処理が中断した場合も同様に削除する。

開始時の`<latest-commit-sha>`に対するレビューとして、以下をまとめてユーザーに提示して終了する。

- Verdict、言い直した変更の意図、要修正事項と参考の指摘のそれぞれの件数と由来の内訳、PR本文の主張のうち実行して一致した件数と実行できなかった件数、verifierが `refuted` と `uncertain` で破棄した候補のそれぞれの件数、以前の判断と同じ根本原因として破棄した候補の件数、`report.md`の全文
- レビューURL(`post_review.sh` の標準出力)。head commitの更新によりCOMMENTで投稿した場合はその旨を書く。Phase 2.3でのキャンセル、SubAgentの起動失敗、指摘0件でのhead commit更新、投稿失敗のいずれかで未投稿の場合は、その理由を明記する
- dismissした既存レビューとresolveした以前のthreadの件数(Phase 3.3を実行した場合のみ)
