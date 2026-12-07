# mjun-rule-lint

[English](README.md)

CLAUDE.md・ADR・レビュー指摘・会話などに文章で書かれたコード規約を、repositoryに含めないlocalのlintに変換する。lintは`.mjun/lint/`(Git管理外)にast-grepのruleとscriptとして置くので、他人のrepositoryやチームで合意していない規約でも、他の人の開発環境とCIを変えずに、自分のagentの作業だけで守らせられる。作成済みのlintを直したり消したりするときにも使う。

repositoryのlinter設定・git hook・CIにlintを足す依頼には使わない。その依頼は通常の作業として[`mjun-start`](../mjun-start/README_ja.md)が扱う。

## 使い方

- 「規約をlintにして」
- 「何度も指摘していることを自動チェックにして」
- 「このlintを直して」

```text
/mjun-rule-lint
/mjun-rule-lint --auto
```

## 引数

| 引数     | 効果                                                                                                                                                                                                                                                                                                                                                                                     |
| -------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `--auto` | [`mjun-implement`](../mjun-implement/README_ja.md)が実行させるときに付ける(任意)。`scripts/backlog.sh list <repo-root> 2`が出す指摘だけを対象とし、ユーザーへ確認せずにlintを作る。規約が例外を決めていなければ、除く範囲を推測せず`warning`で作る。repository全体の既存の違反が0件なら`error`、1件以上なら`warning`にする。一時ファイルは呼び出し元が指定した`TMPDIR`に作り、消さない。 |

## 動作

- lintは`.mjun/lint/`に置く。`sgconfig.yml`、`rules/<id>.yml`(ast-grepのrule。1 rule 1ファイル)、`scripts/<id>.sh`(ast-grepで書けないlint)、`backlog.sh`が読み書きする`backlog.tsv`(レビューで出た書き方の指摘)で構成する。`.mjun/`はglobal gitignoreでGit管理外にしてある前提なので、repositoryの`.gitignore`は変えない。
- scriptは、repository rootからの相対パスで渡されたファイルだけを見る。違反は`<file>:<line>: <何が違反で、どう直すか>`で出し、違反があればexit 1で終える。severityを`warning`にしたscriptは、違反を出してもexit 0で終える。
- 新しいlintは次の順序で作る。

  1. 規約を集める。依頼に出典があればそれを、無ければ`CLAUDE.md`、`AGENTS.md`、ADR(`docs/adr/`と`.mjun/adr/`)、READMEの規約節を読む。レビュー指摘からは、2回以上出たものだけを対象にする。1回の指摘をlintにすると、例外の多いlintが増えるからである。
  2. 規約ごとに、完全(規約の対象をlintがすべて判定できる)、部分(一部の書き方だけ判定できる)、不可(手順・判断・プロセスの規約)に判定する。不可はlintにしない。
  3. 手段を選ぶ。repositoryが使っているlinterに同じ判定のruleがあれば、設定ファイルを変えずにコマンドの引数で有効にするscriptを作る。無ければ、構文の形で判定できるものはast-grepのrule、それ以外はscriptにする。repositoryの既存のlinter設定は変えない。
  4. lintを書く。ruleには`id`、`language`、`severity`、`message`(何が違反で、どう直すか)、`note`(出典の場所と規約の要約1文)を書く。scriptは先頭のコメントに同じ内容を書く。規約が認める例外はruleの`ignores`かscriptの中の条件で除き、repositoryのコードに抑制のコメントは書かない。規約が例外を決めていなければ、除く範囲をユーザーに確認する。
  5. 確かめる。違反を含む例と正しい例を一時ファイルに書き、lintが前者だけを検出することを確かめて、一時ファイルを消す。テストやfixtureは残さない。次にrepository全体へ1回実行して既存の違反を数え、既存の違反があれば、`severity: error`のままにするか`warning`(報告だけで止めない)にするかをユーザーに選んでもらう。
  6. 文書を更新する。repositoryの文書(`CLAUDE.md`、`AGENTS.md`、README、Git管理のADR)は変えない。ローカルのADRには、規約の文章を残したまま`Enforced by: .mjun/lint/rules/<id>.yml`の行を足す。
  7. 報告する。規約ごとの表で、判定、lintのファイル、確かめた結果、既存の違反の件数、選んだseverityを示す。部分の規約が拾わない範囲と、不可の規約とその理由も書く。
  8. 貯めた指摘からlintを作ったとき、または作らないと決めたときは、`scripts/backlog.sh close <repo-root> <key> <理由>`で候補を閉じる。閉じないと、mjun-implementが完了のたびに同じ候補を知らせ続ける。

- `scripts/run_local_lint.sh <repo-root> <base>`が、`<base>`から追加・変更したファイルと未追跡のファイルだけにlintを実行する。`sgconfig.yml`があればast-grepのruleを、`scripts/*.sh`があればそれぞれを`zsh <script> <file>...`で実行し、違反があればexit 1で終える。触っていないファイルにある既存の違反では作業が止まらず、触ったファイルにある既存の違反はそのファイルで検出される。
- `scripts/backlog.sh`は、レビューで出た書き方の指摘を`add`で貯め、`list`で2回以上出た種類を読み、`close`で閉じる。指摘を貯めるのは`mjun-implement`である。
- 作成済みのlintを直すときは、`.mjun/lint/`のruleとscriptを読み、`note`や先頭のコメントの出典で対象を探す。直したら、上の手順5と同じ方法で確かめ直す。出典の規約が消えた、または変わったlintは、ユーザーに確認してから直すか消す。消したlintをローカルのADRの`Enforced by:`が指していれば、行は消さずに、ADRを`deprecated`にするかをユーザーに確認する。

## 依存

- Skill: Skill toolで呼ぶskillは無い。[`mjun-implement`](../mjun-implement/README_ja.md)の検証コマンドと[`mjun-start`](../mjun-start/README_ja.md)の小さな変更が、このskillの`scripts/run_local_lint.sh`でlintを実行する。`mjun-implement`は`scripts/backlog.sh`でレビュー指摘も貯める。作業のたびにlintを回すには、これらのskillと一緒にinstallする。
- `ast-grep`(`sg`でも可)、`git`、`zsh`
- 任意: repositoryが使っているlinter。同じ判定のruleを持つ場合に、そのlinterを呼ぶscriptを作る。

手順の詳細は[SKILL.md](SKILL.md)を参照。
