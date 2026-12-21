---
name: self-review
description: 自分のbranch・未commit変更・指定した1 commitをローカルでレビューするSkill。「PR前に自分の変更をレビューして」「このcommitをself reviewして」など自己レビューの依頼に使う。GitHubに投稿するPRレビューには使わない。
---

# Self Review

元のworking treeを変えず、一時worktreeで反例を探す。作者の想定を証拠とせず、実害の証拠基準も下げない。GitHubから読むのはPRとbaseの情報だけで、投稿しない。

## Arguments

- `commit`: reviewするcommit-ish。指定時は対象を提案せず、そのcommitだけをレビューする
- `--base <ref>`: branchの変更の起点にするref。指定時は対象を提案せず、このbaseからのbranchの変更をレビューする。省略時は現在のbranchのopen PRのbase branch、PRが無ければ`gh`が解決するrepositoryのdefault branchを使う。`commit`指定時は使わない
- `--spec <path>`: 変更が満たすべき完了条件を書いた仕様のファイル (briefや設計doc)。指定時は、Claimが完了条件を実行して確かめる
- `--prior <path>`: 以前のレビューの指摘と、指摘ごとの対応 (`修正済み`、または`見送り`とその理由) を書いたファイル。指定時は、見送りで決着した指摘を繰り返さず、修正済みとされた指摘は修正が足りているかを確かめる。直した差分だけを見直すときは、`--base`に前回レビューしたcommitを指定する

## 対象

| 対象             | baseline               | 含む変更                                                                           |
| ---------------- | ---------------------- | ---------------------------------------------------------------------------------- |
| branchの変更     | baseとHEADのmerge-base | baselineからHEADまでのcommit、staged・unstaged・untracked (`.gitignore`対象外のみ) |
| 未commit変更のみ | HEAD                   | staged・unstaged・untracked                                                        |
| 1 commit         | commitのfirst parent   | そのcommitが導入した差分だけ。現在の未commit変更は含めない                         |

root commitとcheckoutしていない他のbranchやPRは対象外。

## Workflow

### Phase 1: 対象の決定とsnapshotの作成

1. 現在位置からrepository rootを特定する。Git repositoryでなければ終了する。`--spec`と`--prior`のパスは絶対パスにして保持する。レビューはsnapshotの中で行うので、相対パスでは届かない。ファイルが無ければ、そのことを報告して終了する。
2. `commit`指定時は手順4へ。それ以外では`bash "<skill-dir>/scripts/self_review_target.sh" --repo "<repo-root>" [--base "<base>"]`を実行し、JSONの`base`を使う。`pr`があっても、PR情報の利用はbranch全体を対象にし、`--base`が未指定かPRのbaseと同じ場合に限る。
3. `--base`指定時はbranchの変更を対象にする。それ以外は、JSONの`commits`(merge-base以降のcommit数)と`hasUncommitted`から対象を決める。

   | `commits` | `hasUncommitted` | 対象                                                                                           |
   | --------- | ---------------- | ---------------------------------------------------------------------------------------------- |
   | 0         | false            | 対象なしとして終了する                                                                         |
   | 0         | true             | 質問せずに未commit変更のみ                                                                     |
   | 1         | false            | 質問せずにbranchの変更                                                                         |
   | 2以上     | false            | `AskUserQuestion`で「branchの変更(Recommended)」「最新commitのみ」から選ぶ                     |
   | 1以上     | true             | `AskUserQuestion`で「branchの変更(Recommended)」「未commit変更のみ」「最新commitのみ」から選ぶ |

   HEADがmerge commitの場合(`headIsMerge: true`)は「最新commitのみ」を選択肢から外す。merge commitのfirst parentとの差分は、取り込んだ他人の変更になるためである。外した結果、選択肢がbranchの変更だけになった場合は質問せずにbranchの変更を対象にする。

   選択肢の説明には、`stats`の`branch` / `uncommitted` / `head`の変更量を書く。branchの変更にはcommit数とPR番号(PRがあれば)を、branchの変更と未commit変更のみには`untrackedFiles`が1以上ならuntracked fileの数を添える。`stats`はuntracked fileを数えていないためである。

4. 次のうち該当する1つだけを実行する。未commit変更のみなら`<base>`は`HEAD`、最新commitのみなら`<commit>`は`HEAD`とする。

   ```bash
   metadata_path=$(bash "<skill-dir>/scripts/self_review_snapshot.sh" create-branch --repo "<repo-root>" --base "<base>")
   metadata_path=$(bash "<skill-dir>/scripts/self_review_snapshot.sh" create-commit --repo "<repo-root>" --commit "<commit>")
   ```

5. `metadata_path`のJSON、`diffFile`と`changedFilesFile`を読み、対象差分を確定する。再確認にはbranch mode(未commitのみを含む)で`git diff --cached <baselineSha>`、commit modeで`git diff <baselineSha> <headSha>`を使う。

対象差分なしやscript失敗時はレビューせず、メッセージを報告して終了する。base解決失敗(終了コード10)では`--base`の指定を求める。ただし`--base`なしの`self_review_target.sh`が10を返し、`git -C <repo-root> status --porcelain`に出力があれば、未commit変更のみで手順4へ進み、Phase 5にbase解決失敗の理由を添える。

Phase 2以降では、`--spec`と`--prior`のファイルとPhase 4のhunk表示を除いて元のrepositoryを読まず、対象ファイルとコマンド実行をすべてsnapshot内に限定する。

### Phase 2: レビューの実行

Skill toolで `snapshot-review` を呼び、次の入力を渡す。

- `<target-kind>`は`Local branch changes`、未commitのみなら`Local uncommitted changes`、commit指定なら`Local commit`。
- `<change-description>`はbranch modeではユーザー指定の目的、手順2で利用可能なPRのタイトルと本文、「`<baseRef>`からの変更」の順で選ぶ。commit modeではcommit message。
- `<changed-files-file>`、`<diff-file>`、`<snapshot-path>`、`<baseline-id>`には順にmetadataの`changedFilesFile`、`diffFile`、`worktree`、`baselineSha`を渡す。
- `<change-history>`は`commitsFile`のパス。branch modeで`hasUncommitted`なら「未commit変更を含む」と添える。
- `<head-id>`はcommit modeでは`headSha`。branch modeでは未commit変更が抜けないよう「HEAD `<headSha>`に未commit変更を重ねたsnapshotのindex。比較にはsnapshot内で`git diff --cached <baselineSha>`を使う」と渡す。
- `--spec`と`--prior`は指定されたものだけ絶対パスで`<spec-file>`と`<prior-findings-file>`に渡す。

Claimは、PRのタイトルと本文を`<change-description>`に使う場合と、`--spec`を指定された場合に起動させる。どちらでもなければ、確かめる主張が無いのでClaimを起動させず、その旨をPhase 5の出力に含める。

`snapshot-review`が確定指摘と件数を返したら、Phase 3へ進む。レビューできなかったと返した場合は、Phase 6のcleanupを実行し、レビューできなかったことと原因だけを報告して終了する。

### Phase 3: snapshotの有効性確認

出力前に`verify`を実行する。branch modeでは元のrepositoryのHEADとworking treeがsnapshot作成時から変化していないことを、両modeではreview用worktreeがagentに変更されていないことを確認する。

```bash
bash "<skill-dir>/scripts/self_review_snapshot.sh" verify --metadata "$metadata_path"
```

一致しない場合はレビュー結果を破棄し、変更後に再レビューが必要なことだけを報告する。古い指摘内容は出力せず、Phase 4も実行しない。

### Phase 4: hunkへの表示

確定指摘を差分上に表示する。既存sessionの利用やherdrでの起動はscriptに任せる。

1. 指摘ごとに次のentryを作り、`metadata.json`と同じdirectoryの`hunk-notes.json`へ`{"comments": [...]}`の形で書き出す。指摘が0件なら空の配列にする。古いnoteを消すため、0件でもscriptを実行する。
   - `filePath`: `path:line`のpath
   - `newLine`: `path:line`のline。`(side=LEFT)`が付いた削除行への指摘では`newLine`を書かず、`oldLine`にlineを書く。renameしたファイルの削除行への指摘では`filePath`に変更前のpathを、追加行への指摘では変更後のpathを使う。
   - `summary`: `<Phase 5の連番>. <要約> [影響: <値>]`
   - `rationale`: 問題と完了条件を改行で区切った文。Claim由来の指摘では根拠も含める
2. 次を実行する。終了コード3なら表示をスキップしてPhase 5へ進む。

```bash
bash "<skill-dir>/scripts/self_review_hunk.sh" show --metadata "$metadata_path" --notes "<metadata-dir>/hunk-notes.json"
```

標準出力のJSONの`applied`は表示したnoteの件数、`omitted`はdiffのhunk外を指すためhunkに表示できなかった件数、`kept`は返信が付いているため消さずに残した以前のnoteの件数である。終了コード3以外で失敗した場合は、エラーメッセージをPhase 5の出力に添えて続ける。scriptが開いたherdrのpaneは、ユーザーが結果を見るために残し、閉じない。

### Phase 5: local出力

結果はユーザーの言語に合わせ、チャットまたはterminalへ出力する。hunkへ表示した場合も、すべての指摘をチャットへ出力する。ファイルへの保存やGitHubへの投稿は行わない。

- 要修正の指摘が1件以上: `CHANGES_REQUIRED`
- 要修正の指摘が0件: `PASS`。参考の指摘が何件あっても、Verdictは変えない

次の形式で各欄を埋める。

- SHAは先頭7文字。branch modeだけbaseを示し、PR番号と未commit変更は該当時だけ添える。実行agent名(Claude Codeなら`Claude`)とsystem promptどおりのmodel名を書く。
- Claimを起動しなければ`skipped`。`--prior`指定時だけDropped末尾に`, prior <n>`を足す。破棄は件数だけとし、内部証拠・検証過程は出さない。
- 影響の高い順、同じなら再現優先、さらに同じならFinder優先で連番を振る。0件なら表の代わりに`なし`と書く。
- 詳細は表と同順。Claimは発生経路を`根拠`に替えて説明・仕様を引用する。証明が再現ならVerifierのコマンド列と出力を、追跡なら`再現`の代わりに`再現できなかった理由`を書く。

````markdown
Verdict: CHANGES_REQUIRED
Range: <baseline-short-sha>..<head-short-sha> (base: <baseRef>, PR #<N>, 未commit変更を含む)
Intent: <言い直した変更の意図>
Findings: 要修正 <n>, 参考 <n>, Claim: 不一致 <n> / 一致 <n> / 未確認 <n> | skipped
Dropped: refuted <n>, uncertain <n>
Hunk: <applied>件を表示, <omitted>件はhunk外, 以前のnote <kept>件を残した | skipped (<理由>)
Reviewer: <レビュワー名> (<model>)

## 指摘事項

| #   | 場所        | 指摘 | 影響 |
| --- | ----------- | ---- | ---- |
| 1   | `path:line` | 要約 | 高   |

### 指摘1. 要約

`path:line`

影響: 高

<問題>

**完了条件**

- ...

**発生経路**

1. `file:line` (説明)
2. `file:line` (説明)

**再現**

```text
$ <コマンド列>
<出力>
```
````

### Phase 6: cleanup

終了、中断、snapshot無効、agent失敗のいずれの場合も、metadataが作成済みなら`cleanup`を実行する。初期入力以外の変更は捨てない。

```bash
bash "<skill-dir>/scripts/self_review_snapshot.sh" cleanup --metadata "$metadata_path"
```

cleanup対象は今回scriptが作成したworktreeだけとする。変更があった場合や削除に失敗した場合はworktreeを残し、パスと理由を報告する。承認拒否をforce、reset、clean、再帰削除、wrapperへの置換で迂回しない。metadata作成前の失敗では部分的なworktreeを残し、scriptが報告したパスを伝える。親ディレクトリとレビュー資料、他のworktreeは削除しない。元のrepositoryへreset、restore、stash、checkout、cleanを実行しない。hunkのsessionとnote、scriptが開いたherdrのpaneは残す。
