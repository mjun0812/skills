---
name: mjun-review-loop
description: >-
  実装済みの変更を別のagentにレビューさせ、指摘がなくなるまで修正と再レビューを繰り返すSkill。
  ユーザーが「codexにレビューさせて、指摘がなくなるまで直して」「レビューloopを回して」のように依頼したときや、mjun-startかmjun-implementから呼ばれたときに使うこと。
  1回だけのレビューや、PRに付いたレビューコメントへの対応には使わない。
allowed-tools: Read, Write, Edit, Glob, Grep, AskUserQuestion, Bash(git:*), Bash(gh:*), Bash(zsh:*), Bash(ls:*), Bash(cat:*), Bash(mkdir:*), Skill(git-commit)
---

# mjun-review-loop

commit済みの変更を別のagent(以下、レビュー役)に`self-review`でレビューさせ、指摘を自分で直して、同じレビュー役に見直させるSkill。レビュー役はファイルを変更せず、修正・commit・終了の判断は自分が行う。自分のSubAgentをレビュー役にしない。

## Arguments

- `target`: PR番号かbranch名(省略時は現在のbranch)
- `--base <ref>`: 初回レビューの起点(省略時はopen PRのbase、無ければdefault branch)
- `--spec <path>`: 完了条件を書いたファイル(briefや設計doc)
- `--reviewer <agent>[:<model>]`: レビュー役。`<agent>`は`zsh <skill-dir>/scripts/reviewer.sh list`が出力する名前(省略時は、自分がclaudeなら`codex`、それ以外なら`claude`)
- `--max <n>`: レビュー回数の上限(既定3。依頼が「指摘がなくなるまで」と求めていれば上限なし)

## Task

`<skill-dir>`はこのSKILL.mdのディレクトリ。`<self-review>`は`<skill-dir>/../self-review/SKILL.md`で、無ければ`<skill-dir>/../../review/self-review/SKILL.md`。依頼文と報告に書くパスはすべて絶対パスにする。

### Phase 1: 対象の準備

1. 対象branchのcheckout(`<worktree>`)を決める。現在のcheckoutか`git worktree list`にあればそれを使い、無ければ専用worktreeを作る。PRなら最新のheadへfast-forwardする
2. 未commitの変更があれば、対象の作業の続きならSkill toolで`git-commit`を呼び、無関係ならユーザーに確認する
3. 記録の置き場`<out-dir>` = `<repo-root>/.mjun/evidence/<branch名>/review-loop-<YYYYmmdd-HHMMSS>/`を作る(`<repo-root>`はメインrepositoryのroot)

### Phase 2: レビューの依頼

1. HEADを控え、次の依頼文を`<out-dir>/request-<回>.md`へ書く。2回目以降は`--base`を前回依頼時のHEADに替え、`--prior <out-dir>/prior-findings.md`を足す。`self-review`はユーザーが名前で指定したときしか起動できないため、レビュー役にはskillの名前ではなくファイルを渡す

   ```text
   <self-review> を読み、その手順に従って、<worktree> にあるbranch <branch名> の変更をレビューしてください。引数は --base <base> --spec <spec> です。
   対象を選ぶ質問はせず、branchの変更をレビューしてください。ファイルの変更・commit・push・投稿はしないでください。
   各指摘には、証拠の全文(発生経路または根拠と、再現のコマンド列と出力)も付けてください。self-reviewの出力は要約せず、全文を報告してください。
   ```

2. 次の表で最初に当てはまる方法で送り、結果を`<out-dir>/review-<回>.md`に残す。待つ間は`<worktree>`を変更しない(`self-review`が結果を破棄するため)

   | 状況                                                     | 方法                                                                                                         |
   | -------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------ |
   | 自分への依頼が`NEEDS_AGENT`での報告を定めている          | 報告の`## Request`に依頼文を書いて止まる。続きの連絡で示された報告ファイルを`<out-dir>/review-<回>.md`へ写す |
   | HerdrかRexの中(`HERDR_ENV=1`または`REX_BLOCK`が空でない) | 依頼文の末尾に「報告は`<out-dir>/review-<回>.md`へ1回で書いてください。」を足し、下のscriptで送る            |
   | どちらでもない                                           | 依頼文をユーザーに示し、結果を待つ                                                                           |

   ```bash
   zsh <skill-dir>/scripts/reviewer.sh start <reviewer> <worktree>            # 初回だけ。pane IDを出力する
   zsh <skill-dir>/scripts/reviewer.sh ask <pane> <out-dir>/request-<回>.md
   zsh <skill-dir>/scripts/reviewer.sh wait <pane> <out-dir>/review-<回>.md   # backgroundで実行する
   ```

   `start`か`ask`が終了コード1、または`wait`が`done`以外なら、隣のpaneで何が止まっているかをユーザーに伝えて待つ。確認画面には代わりに答えない

### Phase 3: 判定と修正

1. 結果を読む。レビューが失敗していれば、原因を示して止まる。指摘が0件ならPhase 4へ進む
2. 指摘を1件ずつ、再現のコマンドで確かめてから扱いを決める。再現できなかったと書かれた指摘は、発生経路のコードを読んで確かめる
   - **直す**: 指摘された入力だけでなく、崩れた前提を直し、同じ原因の他の箇所も直す
   - **見送る**: 確かめると成り立たない、仕様が定めた振る舞いである、または実際には起こりにくく処理を足すほうが害になる場合。理由を記録する
3. 呼び出し元のskillが修正・検証・commitの手順を持つなら、それに従う。無ければ、再現のコマンドと関係するテスト・lintを通してSkill toolで`git-commit`を呼ぶ。対象にopen PRがあれば、force pushせずにpushする
4. `<out-dir>/prior-findings.md`へ、指摘ごとに要約・場所・対応(`修正済み`か`見送り`と理由)を追記する
5. 次のどれかに当たればPhase 4へ、当たらなければPhase 2へ戻る
   - 今回の指摘をすべて見送った(見直す差分が無い)
   - 今回直した差分が文書とコードのコメントだけで、直した指摘が解消したことを再現のコマンドで確かめた。SKILL.md・CLAUDE.md・promptのようにagentや処理が読んで動作を変えるファイルは、文書に含めない
   - 上限の回数に達した
   - 前回直した指摘と同じ根本原因の指摘が、また出た

### Phase 4: 終了

1. `reviewer.sh start`で起動したレビュー役を`zsh <skill-dir>/scripts/reviewer.sh stop <pane>`で終える
2. 上限の回数か同じ根本原因の再発で終えたときは、残った指摘と止めた理由を示し、続けるかをユーザーに確認する。最後の回の指摘をすべて見送ったか、文書とコメントだけを直して終えたなら確認しない
3. 次を報告する(呼び出し元のskillがあれば、報告せずに同じ内容を持って戻る)
   - 結論: 指摘が0件になったか、最後の回は文書とコメントだけを直して再レビューを省いたか、見送りだけが残ったか、直すべきものが残ったか
   - 回ごとの指摘の件数と対応、見送った指摘とその理由
   - commit(pushした場合はPR)、`<out-dir>`
