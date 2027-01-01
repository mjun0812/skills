---
name: mjun-review-loop
description: 別のagentによるレビューと修正を、指摘がなくなるまで繰り返す。1回だけのレビューには使わない。
allowed-tools: Read, Write, Edit, Glob, Grep, AskUserQuestion, Bash(git:*), Bash(gh:*), Bash(zsh:*), Bash(ls:*), Bash(cat:*), Bash(mkdir:*), Skill(git-commit)
---

# mjun-review-loop

commit済みの変更を別のagent (レビュー役) にレビューさせ、指摘を自分で直して、同じレビュー役に見直させる。自分のSubAgentをレビュー役にしない。

## 引数

- `<target>`: PR番号かbranch名。省略すると現在のbranch
- `--base <ref>`: 初回の起点。省略するとopen PRのbase、PRが無ければdefault branch
- `--spec <path>`: 完了条件を書いたファイル
- `--reviewer <agent>[:<model>]`: レビュー役。省略すると、自分がclaudeなら`codex`、それ以外なら`claude`。使える名前は`zsh <skill-dir>/scripts/reviewer.sh list`で確かめる
- `--max <n>`: レビューの回数の上限。省略すると3回。「指摘がなくなるまで」と頼まれたら上限なし

`<skill-dir>`は、このSKILL.mdのディレクトリを指す。

## 1. 準備

1. 対象のbranchをcheckoutしている場所を`<worktree>`とする。どこにも無ければ、専用のworktreeを作る。PRなら最新のheadへfast-forwardする。
2. 未commitの変更が、対象の作業の続きならSkill toolで`git-commit`を呼んでcommitし、無関係なら、レビューを頼む前に扱いをユーザーに聞く。
3. 記録の置き場`<out-dir>`として、メインrepositoryのrootに`.mjun/evidence/<branch名>/review-loop-<YYYYmmdd-HHMMSS>/`を作る。

## 2. レビューを頼む

HEADを控え、次の依頼文を`<out-dir>/request-<回>.md`に書く。`<self-review>`は`<skill-dir>/../self-review/SKILL.md`か、無ければ`<skill-dir>/../../review/self-review/SKILL.md`にする。パスはすべて絶対パスで書く。

```text
<self-review> を読み、その手順に従って、<worktree> にあるbranch <branch名> の変更をレビューしてください。引数は --base <base> --spec <spec> です。
対象を選ぶ質問はせず、branchの変更をレビューしてください。ファイルの変更・commit・push・投稿はしないでください。
各指摘には、証拠の全文(発生経路または根拠と、再現のコマンド列と出力)も付けてください。self-reviewの出力は要約せず、全文を報告してください。
```

2回目からは、`--base`を前回頼んだときのHEADに替え、`--prior <out-dir>/prior-findings.md`を足す。

最初に当てはまる方法で頼み、結果を`<out-dir>/review-<回>.md`に残す。待つ間は`<worktree>`を変更しない。変更すると、レビュー役が結果を破棄する。

1. 自分への依頼が`NEEDS_AGENT`での報告を定めていれば、報告の`## Request`に依頼文を書いて止まる。続きの連絡にある報告を`<out-dir>/review-<回>.md`へ写す。
2. HerdrかRexの中 (`HERDR_ENV=1`か、`REX_BLOCK`が空でない) なら、依頼文の末尾に「報告は`<out-dir>/review-<回>.md`へ1回で書いてください。」と足し、次のscriptで送る。`start`は初回だけ実行し、`wait`はbackgroundで実行する。

   ```bash
   zsh <skill-dir>/scripts/reviewer.sh start <reviewer> <worktree>            # pane IDを出力する
   zsh <skill-dir>/scripts/reviewer.sh ask <pane> <out-dir>/request-<回>.md
   zsh <skill-dir>/scripts/reviewer.sh wait <pane> <out-dir>/review-<回>.md
   ```

   `start`か`ask`が失敗したか、`wait`の結果が`done`でなければ、何が止まっているかをユーザーに伝えて待つ。確認画面には代わりに答えない。解消したら、`start`か`ask`の失敗なら`ask`と`wait`を実行し、`wait`が`done`でなかった場合だけ`wait`をやり直す。

3. どちらでもなければ、毎回、別のagentにそのまま貼れるように依頼文の全文をチャットのコードブロックに載せ、結果を待つ。

## 3. 指摘に対応する

レビューが失敗していれば、原因を示して止まる。指摘が0件なら「4. 終える」へ進む。再レビューではまず`prior-findings.md`と照合する。入力例が違っても、直したはずの前提が再び破れるなら、見送りや追加修正を決める前に「4. 終える」で続行を確認する。

1. 指摘ごとに再現コマンドを実行し、再現できなければコードで発生経路を追う。直すときは同じ原因の他の箇所も直す。成り立たない指摘、仕様どおりの振る舞い、実際には起こりにくく処理を足すほうが害になるものは見送る。再現した問題を見送るなら、その入力を除外する仕様や実際の利用経路を示す。PR本文に入力例がないだけでは範囲外と決めない。
2. 直したら、再現コマンド(ある場合)とテスト・lintを通し、Skill toolで`git-commit`を呼ぶ。対象にopen PRがあれば、force pushせずにpushする。呼び出し元のskillが修正からcommitまでの手順を定めていれば、それに従う。
3. `<out-dir>/prior-findings.md`に、指摘ごとの要約、場所、対応 (`修正済み`か`見送り`と理由) を追記する。
4. 次のどれかに当たれば「4. 終える」へ進み、当たらなければ「2. レビューを頼む」へ戻る。
   - 今回の指摘をすべて見送った。
   - 今回直したのが文書とコードのコメントだけで、指摘が解消したことを自分で確かめた。SKILL.md、CLAUDE.md、promptのように、agentや処理が読んで動作を変えるファイルは文書に含めない。
   - 上限の回数に達した。

## 4. 終える

1. scriptで起動したレビュー役を、`zsh <skill-dir>/scripts/reviewer.sh stop <pane>`で終える。
2. 上限の回数か、同じ根本原因の再発で終えたときは、見直されていない修正と残った指摘、止めた理由を示し、続けるかをユーザーに確認する。
3. 次を報告する。呼び出し元のskillがあれば、報告せずに同じ内容を持ってその手順へ戻る。
   - 結論: 指摘が0件になった、文書だけの修正なので再レビューを省いた、見送りだけが残った、直すべきものが残った、のどれか
   - 回ごとの指摘の件数と対応、見送った指摘とその理由
   - commit、pushしたPR、`<out-dir>`
