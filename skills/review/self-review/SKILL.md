---
name: self-review
description: 自分で書いた変更 (現在のbranchの変更と未commit変更、または指定した1 commit) を敵対的にコードレビューし、検証を通過した指摘だけをチャットへ返すSkill。PRの作成前後に自己採点として使い、GitHubへは投稿しない。ユーザーが「自分の変更を厳しくレビューして」「PRを出す前にself reviewして」「このcommitをself reviewして」のように依頼したら使うこと。
---

# Self Review

自分のbranchの変更または指定commitを一時worktreeのsnapshotへ固定し、元のworking treeを触らずに`snapshot-review`でレビューして結果をlocal出力する。
GitHubへはレビューやコメントを投稿しない(PRのタイトル・本文・base branchを読むだけ)。

## Arguments

- `commit`: レビュー対象のcommit-ish (指定時は対象提案せずそのcommitのみレビュー)
- `--base <ref>`: branch変更の起点ref (指定時は対象提案せずこのbaseからレビュー。省略時はopen PRのbase branch、PRが無ければdefault branch。`commit`指定時は不可)
- `--spec <path>`: 完了条件を書いた仕様ファイル(brief・設計doc)。指定時はClaimが完了条件を実行して確かめる
- `--prior <path>`: 前回レビューの指摘と対応(`修正済み` / `見送り`と理由)を書いたファイル。直した差分だけ見直すときは`--base`に前回commitを指定する

## レビュー対象の3種類

| 対象             | baseline               | 含む変更                                                                     |
| ---------------- | ---------------------- | ---------------------------------------------------------------------------- |
| branchの変更     | baseとHEADのmerge-base | baseline〜HEADのcommit、staged・unstaged・untracked (`.gitignore`対象外のみ) |
| 未commit変更のみ | HEAD                   | staged・unstaged・untracked                                                  |
| 1 commit         | commitのfirst parent   | そのcommitの差分のみ(現在の未commit変更は含めない)                           |

root commitとcheckoutしていない別branch/PRは対象外。

## Workflow

`<skill-dir>`はこのSKILL.mdのディレクトリ。Phase 2以降は`--spec`・`--prior`とPhase 4のhunk表示を除き元repoを読まず、すべてsnapshot内で行う。

### Phase 1: 対象の決定とsnapshotの作成

1. Git repository rootを特定する(Git管理外なら終了)。`--spec`・`--prior`はsnapshot内から参照するため絶対パスへ変換し、存在しなければ報告して終了する。
2. `commit`指定時は手順4へ。それ以外は対象候補を集計する:

   ```bash
   bash "<skill-dir>/scripts/self_review_target.sh" --repo "<repo-root>" [--base "<base>"]
   ```

   - 出力JSONの`base`を保持する。
   - `pr`のタイトル・本文は、`--base`省略またはPRのbaseと同じ値を指定し、かつ手順3で対象が「branchの変更」に決まったときだけ`<change-description>`に使う。
   - `--base`省略時に終了コード10 (base解決失敗)が返った場合は`git -C "<repo-root>" status --porcelain`を確認し、出力があれば「未commit変更のみ」で手順4へ進む(base未解決の理由はPhase 5へ添える)。出力が無ければ`--base`の指定を求める。

3. `--base`指定時は「branchの変更」に確定。それ以外はJSONの`commits`と`hasUncommitted`で決める:

   | `commits` | `hasUncommitted` | 対象                                                                                           |
   | --------- | ---------------- | ---------------------------------------------------------------------------------------------- |
   | 0         | false            | 対象なしとして終了                                                                             |
   | 0         | true             | 質問せず「未commit変更のみ」                                                                   |
   | 1         | false            | 質問せず「branchの変更」                                                                       |
   | 2以上     | false            | `AskUserQuestion`で「branchの変更(Recommended)」「最新commitのみ」から選択                     |
   | 1以上     | true             | `AskUserQuestion`で「branchの変更(Recommended)」「未commit変更のみ」「最新commitのみ」から選択 |
   - `headIsMerge: true`なら「最新commitのみ」を除外する(残り1択なら質問せず確定)。
   - 選択肢には`stats` (`branch` / `uncommitted` / `head`)の変更量を添え、branchの変更にはcommit数とPR番号、branchの変更と未commit変更のみには`untrackedFiles >= 1`ならその件数も添える。

4. 対象に応じてsnapshotを作成し、返された`metadata.json`のパスを保持する:

   ```bash
   # branchの変更 (未commit変更のみの場合は --base HEAD)
   metadata_path=$(bash "<skill-dir>/scripts/self_review_snapshot.sh" create-branch --repo "<repo-root>" --base "<base | HEAD>")
   # 1 commit (最新commitのみの場合は HEAD)
   metadata_path=$(bash "<skill-dir>/scripts/self_review_snapshot.sh" create-commit --repo "<repo-root>" --commit "<commit>")
   ```

   - 対象差分なし・終了コード10 (base解決失敗→`--base`指定を依頼)・終了コード12 (commit解決失敗またはroot commit)・作成中のworking tree変更・作成失敗時はレビューせず報告して終了する。

5. `metadata.json` (`mode`, `repoRoot`, `worktree`, `baseRef`, `baselineSha`, `headSha`, `hasUncommitted`, `diffFile`, `changedFilesFile`, `commitsFile`)と`diffFile`・`changedFilesFile`を読む。再確認はbranch modeでは`git diff --cached <baselineSha>`、commit modeでは`git diff <baselineSha> <headSha>`を使う。

### Phase 2: レビューの実行

Skill toolで`snapshot-review`を呼び、次を渡す:

| 入力                    | 値                                                                                                                                                                       |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `<target-kind>`         | branch変更: `Local branch changes` / 未commit変更のみ: `Local uncommitted changes` / 1 commit: `Local commit`                                                            |
| `<change-description>`  | branch modeはユーザー指定の目的 → PRタイトルと本文(branch変更時のみ) → 「`<baseRef>`からの変更」の順。commit modeはcommit message                                        |
| `<changed-files-file>`  | `changedFilesFile`                                                                                                                                                       |
| `<diff-file>`           | `diffFile`                                                                                                                                                               |
| `<change-history>`      | `commitsFile` (branch modeで`hasUncommitted`がtrueなら「未commit変更を含む」を添える)                                                                                    |
| `<snapshot-path>`       | `worktree`                                                                                                                                                               |
| `<baseline-id>`         | `baselineSha`                                                                                                                                                            |
| `<head-id>`             | commit mode: `headSha` / branch mode: 「HEAD `<headSha>`に未commit変更を重ねたsnapshotのindex。baselineとの比較にはsnapshot内で`git diff --cached <baselineSha>`を使う」 |
| `<spec-file>`           | `--spec`の絶対パス(指定時のみ)                                                                                                                                           |
| `<prior-findings-file>` | `--prior`の絶対パス(指定時のみ)                                                                                                                                          |

- ClaimはPRタイトルと本文を使う場合、または`--spec`指定時だけ起動させる(それ以外は起動せずPhase 5に`skipped`と記載)。
- レビュー失敗が返ったらPhase 6のcleanupを実行し、失敗原因だけ報告して終了する。

### Phase 3: snapshotの有効性確認

```bash
bash "<skill-dir>/scripts/self_review_snapshot.sh" verify --metadata "$metadata_path"
```

元repoまたはreview用worktreeに変化があれば結果を破棄し、再レビューが必要なことだけ報告してPhase 6へ進む(古い指摘出力とPhase 4は行わない)。

### Phase 4: hunkへの表示

`hunk`がある環境で確定指摘をnote表示する(実行不能環境ではscriptが終了コード3を返すためスキップしてPhase 5へ)。

1. `metadata.json`と同じディレクトリに`hunk-notes.json` (`{"comments": [...]}`)を書く。古いnoteを消すため0件でも空配列で実行する:
   - `filePath`: `path:line`のpath (renameファイルの削除行は変更前path、追加行は変更後path)
   - `newLine`: 行番号(削除行`(side=LEFT)`は`newLine`でなく`oldLine`を使う)
   - `summary`: `<Phase 5の連番>. <要約> [影響: <値>]`
   - `rationale`: 問題と完了条件を改行区切り(Claim由来は根拠も含める)
2. scriptを実行し、標準出力JSONの`applied` (表示件数)・`omitted` (hunk外)・`kept` (返信付きで残した旧note)をPhase 5へ使う。終了コード3以外のエラーはPhase 5へ添えて続行する。開いたherdr paneは閉じない。

```bash
bash "<skill-dir>/scripts/self_review_hunk.sh" show --metadata "$metadata_path" --notes "<metadata-dir>/hunk-notes.json"
```

### Phase 5: local出力

ユーザーの言語でチャットへ出力する(hunk表示済みでも全指摘を出力。ファイル保存・GitHub投稿はしない)。

- **Verdict**: 要修正1件以上なら`CHANGES_REQUIRED`、0件なら`PASS` (参考件数はVerdictに影響しない)。
- **並び順**: 影響(高→中→低) → 証明(再現→追跡) → 由来(Finder→Claim)の順で1から連番を振る。0件なら表の代わりに`なし`。
- **詳細欄の出し分け**:
  - 由来: Finderは`**発生経路**`、Claimは`**根拠**` (説明・仕様の引用)
  - 証明: `再現`は`**再現**` (Verifier実行のコマンド列と出力)、`追跡`は`**再現できなかった理由**`
- **メタ行**: `Range`にSHA先頭7文字(branch modeはbase ref・PR番号・未commit有無を添える)、`Reviewer`に実行agent名(Claude Codeなら`Claude`)とsystem promptのmodel名、`Dropped`に`--prior`指定時のみ末尾へ`, prior <n>`を足す。Verifierの検証過程や破棄内容は出さない。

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

**発生経路** (Claim由来は **根拠**)

1. `file:line` (説明)

**再現** (追跡のみの場合は **再現できなかった理由**)

```text
$ <コマンド列>
<出力>
```
````

### Phase 6: cleanup

終了・中断・snapshot無効・agent失敗のいずれでも、`metadata_path`が作成済みなら必ず実行する:

```bash
bash "<skill-dir>/scripts/self_review_snapshot.sh" cleanup --metadata "$metadata_path"
```

- 削除対象は今回作成したworktreeのみ。変更検出や削除失敗時はworktreeを残しパスと理由を報告する。
- 承認拒否をforce・reset・clean・再帰削除・wrapper置換で迂回しない。metadata作成前の失敗で残った部分worktreeもパスを報告するだけにする。
- 親ディレクトリ・レビュー資料・他worktree・hunk session/note・開いたherdr paneは削除しない。
- 元repositoryへ`reset` / `restore` / `stash` / `checkout` / `clean`を実行しない。
