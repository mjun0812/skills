---
name: mjun-implement
description: brief (`.mjun/briefs/`) や対応するIssue番号、設計docのとおりに実装し、PRやmergeまで進める。briefや設計docが無い依頼には使わない。SubAgentやworkerが使えるのは、親が`mjun-implement`を名指ししたときだけ。
allowed-tools: Task, Read, Write, Edit, Glob, Grep, Bash(gh:*), Bash(git:*), Bash(jq:*), Bash(cd:*), Bash(cat:*), Bash(ls:*), Bash(shasum:*), Bash(zsh:*), AskUserQuestion, Skill(git-commit), Skill(github-pr-create), Skill(github-resolve-pr-comment), Skill(mjun-start), Skill(mjun-review-loop)
---

# mjun-implement

briefか設計docを実装し、独立したレビューを通して、選ばれた操作 (PR作成、local commit、fast-forward merge) まで行う。実装、確認、commit、修正はメイン会話 (以下、親) が行い、レビュー、実物の検証、原因調査は、実装に関わっていない新しいSubAgentに任せる。

`<skill-dir>`は、このSKILL.mdのディレクトリを指す。各scriptの使い方は、冒頭のコメントにある。

## 守ること

- 引き受ける単位はsourceの本文。設計変更の依頼は同じメッセージにあっても次の作業として保留する。
- コード、テスト名、commit message、PRに、`.mjun/`のパス、完了条件の番号、「briefによると」のような言及を書かない。
- 親が独立したレビューを手配する。自己レビューで代用しない。結果を受け取るまでpush、PR作成、mergeは行わない。`--pr`と`--pr-review`を併用するときだけ、先にpushしてPRを作る。
- 破壊的なリセットはしない。

## 引数

- `source` (必須): 次のどれか。frontmatterを除いた本文をcontractと呼ぶ。
  - `.mjun/briefs/<slug>.md`: brief。frontmatterの`kind` (`bug`、`refactor`、`perf`、`feature`) で、実装とレビューの観点が変わる
  - Issue番号かURL: `.mjun/briefs/`から、`status: active`で`Source: #<番号>`を持つbriefを探す。複数あれば選んでもらう
  - ほかのMarkdownのパス: 設計doc
- `--pr` / `--no-pr` / `--merge`: 実装後の操作
- `--external-review`: `reviewer`の代わりに、`mjun-review-loop`で別のagentにレビューさせる。依頼文が同じことを求めているときも有効
- `--pr-review`: `reviewer`の代わりに、PRを自動でレビューするbotの指摘に対応する。`--pr`のときだけ有効で、それ以外では`reviewer`を使い、そう伝える

使えるbriefも設計docも無ければ、依頼内容かIssue番号を添えて、Skill toolで`mjun-start`を呼んで終える。

## 1. 内容を確かめる

1. sourceを読む。base branchはdefault branchとし、呼び出し元が別のbranchに積んだworktreeだと伝えていれば、そのbranchにする。briefの参照と更新には、メインrepository (`<repo-root>`) の絶対パスを使う。
2. 進める前に、sourceの不足と状態を確認する。
   - 方針を決める情報が、コードを調べても足りないときは、勝手に進まず不足している項目を挙げて中止する。
   - 本文に未決の要確認事項が残っているときは、一覧を示して続行するかをユーザーに聞く。
   - `Source: #N`のIssueがclosedになっているときは、実装済みの可能性を伝えて続行するかをユーザーに聞く。
3. 依頼された機能ごとに、根拠となるcontractの一節を探す。本文にない機能があれば、先にsourceへの追記が必要だと伝え、`prepare_run.sh`の`--defer`にまとめて渡す。sourceは書き換えず、本文の範囲だけを実装してcommitで止める(`--no-pr`)。
4. 実装後の操作が決まっていなければ、`AskUserQuestion`で「PRを作る」「commitで止める」「baseへmergeする」から選んでもらう。GitHubのremoteが無ければ、PRの選択肢を出さない。
5. 実装する項目を短く示し、確認を取らずに進む。

コメント、commit、PRは、repositoryで使われている言語で書く。

## 2. worktreeを作る

起動した場所が、base branchではないbranchの、未commitの変更が無いlinked worktreeなら、それを使う。それ以外では、base branchから新しいbranchと専用のworktreeを作る。

- branch名は`<type>/<slug>`とし、`Source: #N`があれば`<type>/<N>-<slug>`にする。`<type>`は`fix` (bug)、`refactor`、`perf`、`feat` (それ以外)、`<slug>`は40文字以内の英語のkebab-caseにする。
- worktreeに`.mjun`が無ければ、`ln -s <repo-root>/.mjun <worktree>/.mjun`を張る。
- `<repo-root>/.mjun/verify/README.md`が無ければ、`git worktree add --detach <worktree>-verify <base>`で検証用のworktreeを作って`.mjun`のsymlinkを張り、`verify-author`を起動する。完了は待たない。起動promptには、`<skill-dir>/templates/verify-author-prompt.md`の絶対パス、作業ディレクトリ、証拠の置き場`<repo-root>/.mjun/evidence/<branch>/verify-author/`、一時データの置き場`<run-dir>/verify-author/`を書く。

## 3. 実装する

[実装と検証の手順](references/implementation.md)を読み、SubAgentへの受け渡し、実装、全チェック、commit、記録を順に行う。範囲を超える変更が必要なときや同じ原因で2回修正しても通らないときは、[行き詰まったときの手順](references/recovery.md)に従う。

## 4. レビューから片付けまで

[references/validation-and-delivery.md](references/validation-and-delivery.md)を読み、レビュー、選ばれた操作、報告、片付けまで行う。途中で終えるときも、報告と片付けは行う。最終報告には`git diff --shortstat <base>...HEAD`で確認した変更規模、見送った要求と理由、未検証の項目を人が確かめる手順を含める。
