---
name: mjun-implement
description: >-
  mjun-startが書いたbrief (`.mjun/briefs/`、またはそれを指すGitHub Issue番号) や単発の設計docを起点に、実装からAcceptance Criteriaの照合、commit、必要ならPR作成までを一気通貫で行うSkill。
  ユーザーが「#Nを実装して」「このbriefを実装して」「実装してPRまで」のように依頼したら使うこと。
  briefの作成や、briefの無いIssueの取り込みには使わない。
  brief・設計docのどちらも無い作業の依頼にも使わない (mjun-startが作業の種類を振り分ける)。
  呼び出し元から作業指示を渡された実装担当 (SubAgentやorchestratorのworker) は、指示がこのSkillの実行を明示しているときだけ使い、それ以外はその指示に従う。
allowed-tools: Task, Read, Write, Edit, Glob, Grep, Bash(gh:*), Bash(git:*), Bash(jq:*), Bash(cd:*), Bash(cat:*), Bash(ls:*), Bash(shasum:*), Bash(zsh:*), AskUserQuestion, Skill(git-commit), Skill(github-pr-create), Skill(mjun-start)
---

# mjun-implement

briefや単発の設計docを、実装とcommit、独立したレビューを経て、選ばれた方法(PR、local commit、fast-forward merge)で届けるSkill。
メイン会話(以下、親)は、内容の確認、worktreeの作成、実装と検査、commit、SubAgentへの受け渡し、指摘の修正、片付けを担う。レビューと独立検証・原因調査は実装に関わっていないfresh contextのSubAgentに任せ、仕上げのcommitとPR作成(Phase 4)は`git-commit` skillと`github-pr-create` skillに任せる。

全Phaseを通して、次のことを守る。

- 完了の判定を自己評価だけに頼らない。判定は、親が`full_checks.sh`で実行した検査、実装に関わっていない`reviewer` SubAgent (または`--external-review`)の判定、`verifier`の判定で行う
- repositoryに残るもの(コード、コメント、テスト名、ファイル名)とGitHubへ出すもの(commit message、PRのタイトルと本文)に、作業の内部の識別子(`.mjun/`のパス、完了条件の番号、「briefによると」のようなcontractへの言及)を書かない。briefや設計docはrepositoryに無い内部文書で、読む人はそこへ辿れない。`zsh <skill-dir>/scripts/check_internal_ids.sh` (以下、ID検査)で機械的に確かめ、検出されたら振る舞いや目的を表す言葉に書き換える
- 実装をcontract (sourceの本文)に書かれた範囲の外へ広げない。contractに無い追加要求を受けてもsourceを書き換えて実装に入らず、そこまでの変更をcommitした時点で止めて、sourceの書き直しが先に必要であることを案内する。contractは依頼者と決めた範囲であり、実装側で広げると確かめていない変更が入る
- 検査の長い出力で親の文脈を圧迫しない。検査は要約(`summary.md`)と失敗したコマンドのログだけを読む

## Arguments

- `source` (必須): 実装対象。GitHub Issue番号 (`#123` / `123`)、`.mjun/briefs/<slug>.md` のbrief、または単発Markdownのパス
- `--pr` / `--no-pr` / `--merge` (任意): 実装をPRとして届けるか、local commitまでで終えるか、base branchへfast-forward mergeして届けるか。いずれも未指定なら、worktree作成前に確認する (長時間の自律実装の最後で確認待ちにしない)
- `--external-review` (任意): Phase 3.2で、`reviewer` SubAgentの代わりに別のagentへレビューを任せる。依頼が同じことを文で求めているとき(「レビューは別のagentに頼んで」など)も、指定されたものとして扱う

### source種別

sourceはどれもMarkdownの文書で、その本文 (frontmatterを除く) をcontractとして進める (doc mode)。

- `.mjun/briefs/<slug>.md` → brief。mjun-startがバグ修正・refactoring・性能改善・新規機能のために書いたもので、frontmatterの`kind` (`bug` / `refactor` / `perf` / `feature`)によって、Phase 3.1で親が従う実装の観点と、Phase 3.2で`reviewer`が確かめる観点が変わる
- Issue番号またはGitHub URL → briefへの逆引き (下記) を経てbriefとして扱う
- その他のMarkdownパス → 単発の設計doc
- brief・設計docのどちらも無い作業の依頼を渡されたら、依頼内容を添えてmjun-startへ渡し、このskillを終える。作業の種類によって進め方の重さが違うので、振り分けはmjun-startが持つ

### Issue番号の逆引き

Issueを読んで作業の種類を決め、briefにするのはmjun-startの仕事であり、Issueが直接実装できる品質かをこのskillで判断しない。

1. `.mjun/briefs/` から、`status: active` で `Source: #<number>` を持つbriefを探す。見つかればそれを対象にする (複数あれば一覧を示して選んでもらう)
2. 無ければ、Issue番号を添えてmjun-startへ渡し、このskillを終える。`status: done` のbriefは作業を終えたもので、対象にしない。mjun-startがIssueから作業の種類を決め、briefを書いてこのskillへ戻す

briefの参照と更新は、メインrepositoryの絶対パスで行う。`.mjun/` はgit管理外なので、新規のworktreeには存在しない。Phase 2でworktree内に `.mjun` へのsymlinkを張り、相対パスでも同じファイルを指すようにする。

## Task

### Phase 1: 内容の確認

実装に入ってよいかを確かめ、どこまで進めるか(PR作成 / commit / base branchへのmerge)を決める。

1. 状況を集める
   - リポジトリ情報: `gh repo view --json defaultBranchRef,nameWithOwner`。ghが使えなければ `git symbolic-ref --short refs/remotes/origin/HEAD`、それも失敗したら現在のbranchをbaseとする。呼び出し元の依頼が、未mergeのbranchへ積んだworktreeであることを伝えていれば、そのbranchをbaseにする。default branchを基準にすると、積んだ先の変更まで自分の差分に数えるためである
   - source本文、現在のbranch、`git worktree list --porcelain`
   - メインrepositoryのroot (`<repo-root>`): `git rev-parse --path-format=absolute --git-common-dir` の親ディレクトリ。起動場所がworktreeでもメインのcheckoutを指す
2. 出力言語は、repositoryの既存のPR・commit message・READMEに合わせる (判別できなければ英語)。sourceや依頼の言語には合わせない。コメント、commit、PRに使う
3. 内容の確認。次のどれかに当たれば止める
   - Goal、受け入れ基準、実装方針など、方針の判断に要る情報が欠けている。コードを読めば分かる事実は自分で調べる。方針を推測で補わず、欠けている項目を具体的に挙げて中止する。briefでは、種類ごとの節、`完了条件`、`範囲`がそろっていれば足りる(実装方針はここで決める)
   - 本文に要確認の記載 (決まっていない論点) が残っている。一覧を示して進めてよいかをユーザーに確認する
   - `Source: #N` を持つbriefで、`gh issue view <N> --json state` がclosedを示す。実装済みの可能性を警告して続行を確認する
4. どこまで進めるかが未指定なら、AskUserQuestion (使えなければテキストの選択肢)で確認する。GitHub remoteが無ければ`--no-pr`と`--merge`の2択にする
5. 実装方針を簡潔に示し、確認を取らずにPhase 2へ進む

### Phase 2: worktreeの作成

起動場所が、呼び出し元(orchestratorなど)がこの作業のために用意したworktreeなら、それを使う。次をすべて満たすときがそれに当たる。

- linked worktreeである (`git rev-parse --git-dir` と `--git-common-dir` が異なる)
- checkoutしているbranchがbase branchではない
- `git status --porcelain` が空である

この場合は手順3の `.mjun` のsymlinkと手順4だけを行う。満たさなければ手順1から行う。

1. branch名: `<type>/<slug>` (briefが `Source: #N` を持てば `<type>/<N>-<slug>`)。`<type>` はConventional Commitsの種別(briefの `kind` が `bug` なら `fix`、`refactor` なら `refactor`、`perf` なら `perf`。判別できなければ `feat`)、`<slug>` はタイトルのkebab-case (英数字とハイフン、40文字以内)。常に新規のbranchで始め、既存のbranchとの衝突は末尾の `-2`, `-3` で避ける
2. base branchから手順1のbranchと専用worktreeを作る。失敗したら中止する
3. 作成したworktreeの絶対パスを `<worktree-path>` とする
   - `<worktree-path>/.mjun` が無ければ `ln -s <repo-root>/.mjun <worktree-path>/.mjun` を張る。無いと、worktree内から相対パスで行ったbriefの更新が失われる
4. メインrepositoryに`.mjun/verify/README.md`が無ければ、verify-authorを新しく起動し、完了を待たずにPhase 3へ進む。検証手順はアプリの今の振る舞いを書くものなので、実装を待たなくてよい。実装中のworktreeとぶつからないよう、`git worktree add --detach <worktree-path>-verify <base-branch>`でbase branchを別のworktreeに出し、`.mjun`のsymlinkを張って、そこを作業ディレクトリにする。起動promptには、`<skill-dir>/templates/verify-author-prompt.md`の絶対パスを読んで従うこと、作業ディレクトリ、証拠の置き場所`<repo-root>/.mjun/evidence/<branch-name>/verify-author/`、一時データの置き場所`<run-dir>/verify-author/`を書く

### Phase 3: 実装と独立レビュー

実装と検査・commitは親が直接行い、レビュー・画面の実物検証・原因調査は実装に関わっていないfresh contextのSubAgentに任せる。

role:

- reviewer ([templates/reviewer-prompt.md](templates/reviewer-prompt.md)): 実装が終わったbranch全体を敵対的にレビューし、検査の弱体化や検出力の疑い、実物操作による組み合わせの確認を行って`## Review Verdict`を返す
- verifier ([templates/verifier-prompt.md](templates/verifier-prompt.md)): 画面の表示や操作を述べる完了条件のうち、検査が実物の画面を操作していないものがあるときだけ起動する。渡された完了条件を1件ずつ実物の操作で確かめ、`## Verification Report`を返す
- debugger ([templates/debugger-prompt.md](templates/debugger-prompt.md)): 実装中に行き詰まったとき、またはレビューの差し戻しが収束しないときに、root causeを分類して`## Debug Report`を返す
- verify-author ([templates/verify-author-prompt.md](templates/verify-author-prompt.md)): 検証手順(`.mjun/verify/`)の無いrepositoryで、Phase 2の後に実装と並行して、アプリを起動・操作して確かめる検証手順と機能マップを作る
- lint-author: Phase 3.2の判定の後にPhase 4と並行して、レビューで2回以上出た書き方の指摘を、mjun-rule-lintを `--auto` で実行してlocalのlintにする

debugger、verify-author、lint-authorは毎回新しく起動する(fresh context)。reviewerとverifierは1周目だけ新しく起動し、直した差分の確認は同じSubAgentを継続する(継続できない環境では新しく起動し、前回の指摘や報告を渡す)。

SubAgentのモデルと推論設定は、作業の難しさに応じて実行環境の基準で選ぶ。レビューと検証には、親と同等以上の判断力を持つ設定を使う。

#### 受け渡しファイル

SubAgentへの文脈は、親が書いたファイルのパスで渡す。テンプレートやcontractを起動のたびにpromptへ書き写すと、その時間がすべて待ちになる。

- 受け渡しディレクトリ`<run-dir>`は`<repo-root>/.mjun/runs/<branch-name>/` (Git管理外)とする。実装を始める前に、次のコマンドで作る。標準入力には、Phase 1の実装方針を渡す

  ```bash
  zsh <skill-dir>/scripts/prepare_run.sh <repo-root> <worktree> <source> <検証コマンド>... <<'EOF'
  <実装方針>
  EOF
  ```

  scriptは次を置く
  - roleごとの手順`<role>-prompt.md`。テンプレートの後ろに、そのroleの原則の本文をつなげたもの。原則を別のファイルの一覧で渡すとSubAgentはほとんど読まないため、手順と同じファイルにまとめる
  - 全roleに共通の約束`common.md`、contract (sourceのfrontmatterより後)の`contract.md`、全原則の`principles/`
  - briefなら、`kind`に対応する観点`kind-<kind>.md`。種類ごとに重視する確かめ方(バグ修正の再現と原因、refactoringの振る舞い不変、性能改善の計測、新規機能のテスト先行)を、親の実装と`reviewer`でそろえるためである
  - 検査のファイル`checks.txt`と、採用済みの検査の控え`checks.adopted.txt`
  - 作業の状況`progress.md`。実装方針、完了条件の一覧、検査と置き場所、実装の記録、Implementation Notesを持つ。完了条件の一覧は、contractの`## 完了条件`を文を変えずに上から番号を振ったもので、1件ごとに満たしたかどうかと、自動検査で覆えないことを表す`review-only`の印が付く
  - verifierに渡す`verify.md`。完了条件の一覧と、検証手順、一時データ、証拠、結果のファイルの置き場所を持つ

- sourceに`## 完了条件`のchecklistが無いとき(設計doc)は、本文の受け入れ基準を文を変えずに1行に1件書いたファイルを作り、`--conditions <file>`で渡す。contractに無い完了条件は足さない
- `progress.md`は、親が実装の記録やImplementation Notesを更新し、`reviewer`と`debugger`が同じファイルを読む
- 起動promptは次の形にする。ファイルの内容は書き写さず、本文にはそのroleだけに渡すものを書く

  ```text
  mjun-implementの<role>として作業する。役割と手順は <run-dir>/<role>-prompt.md、全roleに共通の約束は <run-dir>/common.md に従う。
  - worktree: <worktreeの絶対パス> (base: <base branch>、branch: <作業branch>)
  - contract: <run-dir>/contract.md
  - 種類の観点: <run-dir>/kind-<kind>.md (置いた場合だけ。reviewer)
  - 作業の状況: <run-dir>/progress.md (verifierは <run-dir>/verify.md)
  <このroleへの差分: ROUND、直した差分の基準commit、確かめる完了条件の番号、失敗の要約やログのパスなど>
  ```

- SubAgentには`<run-dir>`のファイルとworktreeだけを読ませ、`.mjun/`の原本(briefなど)は読ませない。渡す範囲を親が決めるためである(検証手順`.mjun/verify/`と証拠の置き場所`.mjun/evidence/`は除く)

#### 検証コマンドと検査

実装を始める前に、repositoryの正規の検証コマンドを`TEST_COMMANDS` / `LINT_COMMANDS` / `BUILD_COMMANDS` / `SMOKE_COMMANDS`として洗い出す。repositoryの自動化が既に使っているものを優先する。`SMOKE_COMMANDS`は、起動して最初の利用可能な状態に達することを確かめるコマンドで、宣言されているものだけを使い、無ければ空にする。メインrepositoryに`.mjun/lint/`があれば、`zsh <skill-dir>/../mjun-rule-lint/scripts/run_local_lint.sh <worktree> <base-branch>`を`LINT_COMMANDS`に加える。mjun-rule-lintが作る、repositoryに含めないlocalのlintで、base branchから追加・変更したファイルだけを見る。

検査のコマンドは、検査のファイル`<run-dir>/checks.txt`にまとめる。1行に1コマンドで、空行と`#`で始まる行は実行されない。洗い出した検証コマンドは、`prepare_run.sh`の引数で渡すとここに入る。親は実装中に、完了条件ごとの検証コマンドを`# <完了条件の番号>`の行のすぐ次の行に足す。

検査のファイルは、`zsh <skill-dir>/scripts/run_checks.sh <worktree> <run-dir> <name> <run-dir>/checks.txt`で実行する(`<name>`は`implement`や`review`のような実行ごとの名前)。

- scriptはworktreeの内容の指紋(commitしても変わらない)ごとに成功を記録し、同じ内容で成功済みのコマンドは実行せず`CACHED (PASS)`と返す。だから、後の手順で同じコマンドを何度実行しても、内容が変わっていなければ時間はかからない
- 親は要約(`summary.md`)と失敗したコマンドのログだけを読む
- `FAIL (worktreeを書き換えた)` は、formatterの自動修正やlockfileの更新などで内容が変わったことを示す。失敗と同じに扱う
- toolのtimeoutに収まらない見込みなら、検査のファイルを分けて実行する

判断の要らない確認(足した行のTODO類、内部の識別子、secrets)は、全検査が`check_mechanical.sh`で行い、結果を`<run-dir>/mechanical.md`に置く。commit済みの変更と未commitの変更の両方を見る。同じscriptは、検査を弱めうる変更(skipや抑制を足した行、assertの行が減ったファイル)も候補として同じファイルに挙げる。候補は検査の移動や統合でも挙がるので失敗にせず、Phase 3.2のレビューで判断する。

以下、`zsh <skill-dir>/scripts/full_checks.sh <worktree> <run-dir> <name> <base-branch>`を実行することを全検査と呼ぶ。検査のファイルと機械的な確認を実行し、判断が要るものだけを出力する。成功しなかった検査、機械的な確認の検出、検査を弱める候補の有無、検査の行(`# <番号>`と、すぐ次の行のコマンド)が無い完了条件、採用済みの検査から消えた行である。番号の行は、番号だけを書いたコメントで、すぐ次の行が実行されるコマンドであるものだけを数える。終了コードは、すべて成功なら0、失敗があれば1、検査は成功したが検査の行が無い完了条件か消えた行があれば3である。

親がcommitした時点の検査のファイルの行が、採用済みの検査である。`prepare_run.sh`と、commitのたびに`commit_checked.sh`が、その内容を`<run-dir>/checks.adopted.txt`に写す。採用済みの検査を後から直すときは、期待値を実装に合わせて弱めず、変えたファイル・コマンドと理由を`progress.md`の`## 実装の記録`とRun Logに残す。

#### Phase 3の間の約束

- SubAgent共通の約束(再委譲しない、途中経過を送らない、検証コマンドを前面で実行する、worktreeのファイルを変更しないなど)は[templates/common.md](templates/common.md)にある。追加の委譲は親だけが判断する
- commitは、変更が全検査を通るごとに親が行う。pushとPR作成はPhase 4まで行わない
- `git reset --hard`などの破壊的リセットをしない。未commitの成果を失うからである
- SubAgentの報告に構造化値が無い、または曖昧なときは、作業したSubAgentを継続して1回だけ再要求する。継続できない環境では、そのroleを最初からやり直す(作業していないagentにブロックだけを書かせると捏造になる)
- SubAgentの報告で`NOT_RUN`の項目は、親か再実行で確かめて埋める。推測で埋めない
- ユーザーの指示で手順の一部を変えるときも、role、テンプレート、構造化ブロック、回数の上限はそのまま使う。親が構造化ブロックをパースして動くので、独自の役割名や報告形式を作ると結果を読み取れない
- CIのrunなど数分以上かかる外部の完了待ちは、完了まで戻らない待機コマンドを1本だけ実行して待つ。短い間隔の再確認や、待機の張り直しを繰り返さない

#### Phase 3以降の手順

必要になった時点で次を読む。読んでいない手順を記憶で補わない。

- [references/implementation.md](references/implementation.md): Phase 3.1 (実装と全検査)、Run Logの形式。Phase 3を始める前に読む
- [references/recovery.md](references/recovery.md): Phase 3.1' (debuggerによる原因調査)と、満たせない完了条件が残ったときの扱い。次のどれかのときに読む: 実装中に同じ原因で2回以上直らず行き詰まった / contractと現実の矛盾に当たった / Phase 3.2の差し戻しが2周に達した
- [references/validation-and-delivery.md](references/validation-and-delivery.md): Phase 3.2 (SubAgentによるレビューと実物の確認)、Phase 4 (commitとPR作成・merge)、Phase 5 (結果の表示)、Phase 6 (worktreeクリーンアップ)。Phase 3.1を終えたときに読む

全完了条件の実装がcommitされ、Phase 3.2の判定が`GO`または`MANUAL_VERIFY_REQUIRED`である状態を完了(`COMPLETE`)と呼ぶ。そのうえで選ばれたところまで進め、Phase 5の結果を示し、Phase 6で片付ける。満たせない完了条件が残るときは`PARTIAL`として、Phase 5とPhase 6だけを行う。エラーやユーザーの中止で途中終了するときも、Phase 6は必ず行う。
