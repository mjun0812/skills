---
name: mjun-implement
description: >-
  mjun-startが書いたbrief (`.mjun/briefs/` や対応するIssue番号) または設計docを起点に実装し、PR作成やmergeまで行うSkill。
  ユーザーが「#Nを実装して」「このbriefを実装して」「実装してPRまで」のように依頼したときに使うこと。
  briefや設計docが無い作業依頼やbrief作成には使わない (mjun-startが扱う)。
  SubAgentやworkerとして動いているagentは、呼び出し元がこのskillを名前で指定したときだけ使うこと。
allowed-tools: Task, Read, Write, Edit, Glob, Grep, Bash(gh:*), Bash(git:*), Bash(jq:*), Bash(cd:*), Bash(cat:*), Bash(ls:*), Bash(shasum:*), Bash(zsh:*), AskUserQuestion, Skill(git-commit), Skill(github-pr-create), Skill(github-resolve-pr-comment), Skill(mjun-start), Skill(mjun-review-loop)
---

# mjun-implement

briefや単発の設計docを実装・検証・独立レビューし、選ばれた操作(PR作成・local commit・fast-forward merge)まで行うSkill。メイン会話(以下、親)が実装・確認・commit・修正を担い、レビュー・実物検証・原因調査は実装に関わっていないfresh contextのSubAgentへ任せる。仕上げのcommitとPR作成はSkill toolで`git-commit`と`github-pr-create`を呼ぶ。

## 全Phase共通の約束

- **自己評価だけに頼らない**: 完了判定は、親が実行した`full_checks.sh`、`reviewer` SubAgent(または`--external-review`・`--pr-review`)、`verifier`の結果で行う
- **内部識別子を外へ出さない**: repositoryに残るもの(コード・コメント・テスト名・ファイル名)やGitHubへ出すもの(commit message・PRタイトル・本文)に、`.mjun/`のパス・完了条件番号・「briefによると」などの言及を書かない。`zsh <skill-dir>/scripts/check_internal_ids.sh`(以下、IDチェック)で検出し、振る舞いや目的の表現へ書き換える
- **contractの範囲外へ広げない**: source本文に無い追加要求を受けてもsourceを書き換えず、そこまでの変更をcommitして止め、sourceの書き直しが先に要る旨を案内する
- **親のcontextを圧迫しない**: 自動チェックは要約(`summary.md`)と失敗したコマンドのログだけを読む

## Arguments

- `source` (必須): GitHub Issue番号(`#123` / `123`)、`.mjun/briefs/<slug>.md`、または単発Markdownのパス
- `--pr` / `--no-pr` / `--merge` (任意): 実装後の操作。未指定ならworktree作成前に確認する
- `--external-review` (任意): Phase 3.2で`reviewer` SubAgentの代わりに`mjun-review-loop`で別agentへレビューを任せる(依頼文が同じ内容を求めている場合も含む)
- `--pr-review` (任意): `reviewer` SubAgentを起動せず、PRを自動でレビューするbotの指摘にPhase 4で対応する。`--pr`のときだけ有効で、`--no-pr`・`--merge`なら`reviewer`を使い、その旨を伝える

### sourceの扱い

sourceはどれもfrontmatterを除く本文をcontractとして扱う(doc mode)。briefの参照と更新にはメインrepositoryの絶対パスを使う(Phase 2でworktree内へ`.mjun`のsymlinkを張る)。

- `.mjun/briefs/<slug>.md`: brief。frontmatterの`kind`(`bug` / `refactor` / `perf` / `feature`)により実装とレビューの観点が変わる
- Issue番号 / GitHub URL: `.mjun/briefs/`から`status: active`かつ`Source: #<number>`を持つbriefを逆引きする(複数あれば選んでもらう)。無ければIssue番号を添え、Skill toolで`mjun-start`を呼んでこのskillを終える(`status: done`は対象外)
- その他のMarkdownパス: 単発の設計doc
- どちらも無い作業依頼: 依頼内容を添えてSkill toolで`mjun-start`へ渡し、このskillを終える

## Task

### Phase 1: 内容の確認

1. **状況の取得**
   - base branch: `gh repo view --json defaultBranchRef,nameWithOwner`。gh不可なら`git symbolic-ref --short refs/remotes/origin/HEAD`、それも不可なら現在branch。呼び出し元が未mergeのbranchへ積んだworktreeだと伝えていれば、そのbranchをbaseにする
   - source本文、現在branch、`git worktree list --porcelain`
   - メインrepositoryのroot(`<repo-root>`): `git rev-parse --path-format=absolute --git-common-dir`の親ディレクトリ
2. **出力言語**: repositoryの既存PR・commit message・READMEに合わせる(判別不能なら英語)。コメント・commit・PRへ使う
3. **停止条件の確認**
   - 方針の判断に要る情報が欠けている → コードで分かる事実は自分で調べ、補えない項目を挙げて中止する(briefは種類ごとの節・`完了条件`・`範囲`があれば足りる)
   - 本文に未決の要確認事項が残っている → 一覧を示して続行可否を確認する
   - `Source: #N`のIssueがclosed → 実装済みの可能性を警告して続行を確認する
4. **実装後の操作の確認**: `--pr` / `--no-pr` / `--merge`が未指定ならAskUserQuestion(不可ならテキスト選択肢)で「実装はどうしますか？」と聞く。選択肢は「PRを作る」(`--pr`)・「commitで止める」(`--no-pr`)・「baseへmergeする」(`--merge`)とする。GitHub remoteが無ければ`--no-pr`と`--merge`の2択にする
5. 実装方針を簡潔に示し、確認を取らずPhase 2へ進む

### Phase 2: worktreeの作成

起動場所が次の3条件をすべて満たす場合(orchestrator等が用意済みのworktree)、そのまま再利用し手順3〜4だけを行う。

- linked worktreeである(`git rev-parse --git-dir`と`--git-common-dir`が異なる)
- checkout中のbranchがbase branchではない
- `git status --porcelain`が空である

満たさなければ手順1から行う。

1. **branch名**: `<type>/<slug>`(`Source: #N`があれば`<type>/<N>-<slug>`)。`<type>`は`kind`に応じて`bug`→`fix`、`refactor`→`refactor`、`perf`→`perf`、それ以外は`feat`。`<slug>`は英語kebab-case(40文字以内)。既存branchと衝突すれば末尾に`-2`, `-3`を付ける
2. base branchから手順1のbranchと専用worktreeを作る(失敗時は中止)
3. worktreeの絶対パスを`<worktree-path>`とし、`<worktree-path>/.mjun`が無ければ`ln -s <repo-root>/.mjun <worktree-path>/.mjun`を張る
4. メインrepositoryに`.mjun/verify/README.md`が無ければ、`git worktree add --detach <worktree-path>-verify <base-branch>`と`.mjun`のsymlinkを作り、`verify-author`を新規起動して完了を待たずPhase 3へ進む。起動promptには`<skill-dir>/templates/verify-author-prompt.md`の絶対パス、作業ディレクトリ、証拠置き場`<repo-root>/.mjun/evidence/<branch-name>/verify-author/`、一時データ置き場`<run-dir>/verify-author/`を書く

### Phase 3: 実装と独立レビュー

#### SubAgentのrole

| role          | テンプレート                                                 | 起動条件と役割                                                                                     |
| ------------- | ------------------------------------------------------------ | -------------------------------------------------------------------------------------------------- |
| reviewer      | [reviewer-prompt.md](templates/reviewer-prompt.md)           | branch全体を敵対的にレビューし、`## Review Verdict`を返す(2周目以降は継続、不可なら前回指摘を渡す) |
| verifier      | [verifier-prompt.md](templates/verifier-prompt.md)           | 画面の表示・操作を述べる完了条件のうち自動チェックが画面を操作しないものだけを実物検証する(同上)   |
| debugger      | [debugger-prompt.md](templates/debugger-prompt.md)           | 実装の行き詰まりや差し戻し未収束時に毎回fresh contextで起動し、`## Debug Report`を返す             |
| verify-author | [verify-author-prompt.md](templates/verify-author-prompt.md) | `.mjun/verify/`が無いrepositoryでPhase 2直後に並行起動し、検証手順と機能マップを作る               |
| lint-author   | `mjun-rule-lint` (`--auto`)                                  | Phase 3.2後にPhase 4と並行起動し、2回以上出た規約指摘をlocal lintにする                            |

レビューと検証には、親と同等以上の判断力を持つモデル・推論設定を使う。

#### 受け渡しファイル(`<run-dir>`)

実装前に`<repo-root>/.mjun/runs/<branch-name>/`を作る(標準入力にPhase 1の実装方針を渡す)。

```bash
zsh <skill-dir>/scripts/prepare_run.sh <repo-root> <worktree> <source> <検証コマンド>... <<'EOF'
<実装方針>
EOF
```

- sourceに`## 完了条件`のchecklistが無い設計docでは、受け入れ基準を1行1件書いたファイルを作り`--conditions <file>`で渡す(contractに無い条件は足さない)
- scriptは`<role>-prompt.md`(原則本文を連結済み)・`common.md`・`contract.md`・`kind-<kind>.md`・`principles/`・`checks.txt`・`checks.adopted.txt`・`progress.md`・`verify.md`を配置する
- SubAgentには`<run-dir>`とworktreeだけを読ませ、`.mjun/`の原本(briefなど)は読ませない(`.mjun/verify/`と`.mjun/evidence/`は除く)
- 起動promptにはファイル内容を書き写さず、パスとそのroleへの差分だけを書く:

```text
mjun-implementの<role>として作業する。役割と手順は <run-dir>/<role>-prompt.md、全roleに共通の約束は <run-dir>/common.md に従う。
- worktree: <worktreeの絶対パス> (base: <base branch>、branch: <作業branch>)
- contract: <run-dir>/contract.md
- 種類の観点: <run-dir>/kind-<kind>.md (置いた場合だけ。reviewer)
- 作業の状況: <run-dir>/progress.md (verifierは <run-dir>/verify.md)
<このroleへの差分: ROUND、直した差分の基準commit、確かめる完了条件の番号、失敗の要約やログのパスなど>
```

#### 検証コマンドと全チェック

1. 実装前にrepositoryの自動化から`TEST_COMMANDS` / `LINT_COMMANDS` / `BUILD_COMMANDS` / `SMOKE_COMMANDS`(宣言がある場合のみ)を洗い出し、`prepare_run.sh`へ渡す。`.mjun/lint/`があれば`zsh <skill-dir>/../mjun-rule-lint/scripts/run_local_lint.sh <worktree> <base-branch>`も`LINT_COMMANDS`へ加える
2. `<run-dir>/checks.txt`に1行1コマンドで管理する。実装中に完了条件ごとの検証コマンドを末尾へ足し、直前の行へ`# <完了条件の番号>`(複数なら`# 3, 4`)を書く。番号行とコマンドの間に空行やコメントを挟まない
3. 個別実行は`zsh <skill-dir>/scripts/run_checks.sh <worktree> <run-dir> <name> <run-dir>/checks.txt`。worktree内容の指紋ごとに成功をキャッシュするため再実行は速い。`FAIL (worktreeを書き換えた)`は失敗扱い。timeoutに収まらなければファイルを分けて実行する
4. 以下、`zsh <skill-dir>/scripts/full_checks.sh <worktree> <run-dir> <name> <base-branch>`の実行を**全チェック**と呼ぶ。`checks.txt`と`check_mechanical.sh`(TODO類・内部ID・secrets・テスト弱体化候補を`<run-dir>/mechanical.md`へ出力)をまとめて実行する。終了コードは成功が0、失敗が1、チェック通過だがコマンド未紐付けの完了条件または採用済みチェックからの削除行ありが3
5. `commit_checked.sh`はcommit時の`checks.txt`を`<run-dir>/checks.adopted.txt`(採用済みチェック)へ写す。後から直す場合は期待値を実装に合わせて弱めず、変更内容と理由を`progress.md`の`## 実装の記録`とRun Logへ残す

#### Phase 3の約束

- SubAgent共通の約束は[templates/common.md](templates/common.md)にある。追加の委譲は親だけが判断する
- commitは全チェック通過ごとに親が行い、pushとPR作成はPhase 4まで行わない
- `git reset --hard`などの破壊的リセットをしない
- SubAgentの構造化ブロックが欠損・曖昧なら同じSubAgentを継続して1回だけ再要求する(継続不可ならそのroleを最初からやり直す)
- SubAgent報告の`NOT_RUN`は親か再実行で確かめ、推測で埋めない
- ユーザー指示で手順の一部を変える場合も、role・テンプレート・構造化ブロック・回数上限はそのまま使う
- 数分以上かかる外部の完了待ちは待機コマンド1本で待ち、短いポーリングを繰り返さない

#### Phase 3以降の手順

必要になった時点で次を読む(記憶で補わない)。

- [references/implementation.md](references/implementation.md): Phase 3.1(実装と全チェック)・Run Log形式。Phase 3開始前に読む
- [references/recovery.md](references/recovery.md): Phase 3.1'(debugger)と未達時の扱い。同じ原因で2回以上直らない・contractと現実の矛盾・Phase 3.2の差し戻しが2周へ達したときに読む
- [references/validation-and-delivery.md](references/validation-and-delivery.md): Phase 3.2(レビュー・実物検証)とPhase 4〜6(実装後の操作・結果表示・片付け)。Phase 3.1完了時に読む

全完了条件の実装がcommitされ、Phase 3.2が`GO`または`MANUAL_VERIFY_REQUIRED`なら`COMPLETE`としてPhase 4〜6を行う。未達の完了条件が残る場合は`PARTIAL`としてPhase 5〜6だけを行う。エラーや中止での途中終了でもPhase 6は必ず実行する。
