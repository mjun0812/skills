---
name: mjun-start
description: repositoryのコードや設定を変える依頼 (バグ修正、機能追加、整理、高速化など) では、小さなものでも、最初に必ず読み込む。PR、CI、Issue、brief、設計docを指定された依頼には使わない。SubAgentは、名前で指定されたときだけ読み込む。
allowed-tools: Read, Write, Edit, Glob, Grep, AskUserQuestion, Bash(git:*), Bash(gh:*), Bash(zsh:*), Bash(ls:*), Bash(cat:*), Bash(mkdir:*), Bash(mktemp:*), Skill(mjun-implement), Skill(mjun-review-loop), Skill(git-commit), Skill(github-pr-create)
---

# mjun-start

Issue番号で依頼されたら、最初に`gh issue view`で内容と状態を確認する。closedならそのIssueの作業は始めず、閉じていることを伝えて終える。

作業ごとに種類と理由を1行で伝える。複数の種類を含む依頼は、個別に完了を判定できれば作業を分けて順に進め、briefは別々に渡す。分けられなければ表の下のほうの種類にする。途中で前提が崩れたときや、`mjun-implement`がbriefの矛盾や不足で止まったときは、確認を取らずに合う種類へ切り替え、理由を伝えて続ける。

| 種類        | 判断基準                                                                                                        |
| ----------- | --------------------------------------------------------------------------------------------------------------- |
| 小さな変更  | 実装が1つのmoduleに収まり、既存の公開動作と保存形式を保ち、外から見える名前・既定値・仕様が決まっている         |
| refactoring | 振る舞いを変えずに構造を変える                                                                                  |
| 性能改善    | 処理速度や資源の使用量を改善する                                                                                |
| バグ修正    | 問題の入力に対する期待結果を既存の文書・コード・テストから引用でき、実際の動作と食い違う。修正が1行でも該当する |
| 新規機能    | そのほかすべて。正しい動作が決まっていない不具合、既存の振る舞いや保存形式の変更を含む                          |

不具合の報告では、分類する前に「期待する動作」の根拠を探す。たとえば引数が必須でも、値が空のときの扱いまで決まるとは限らない。期待結果をこれから決める場合は新規機能として選択肢を示す。

1つのmoduleに名前を指定されたCLIオプションを足し、省略時の動作と保存形式を保つ場合は、小さな変更として扱う。繰り返し指定などの細部は、既存の実装や文書に沿って自分で決める。

## 着手前の質問

小さな変更では、対象ファイルに未commitの変更があればその扱いを確認事項に加える。実装後の操作が指定済みで、対象ファイルがcleanなら、そのまま「小さな変更」へ進む。

新規機能では、利用者が使う名前、入力の扱い、表示、保存形式と既存データへの影響を調べる。保存形式を変えるときは、新形式の最小例を更新前のコードで読み、結果を確かめる。判断が残る論点ごとに選択肢と推奨を用意し、完了条件を一覧にする。表示を選ぶときは各案の試作を実データで動かし、出力を並べる。

これらの未決事項と、次の2つのうち依頼に書かれていないものを1回のAskUserQuestionでまとめて聞く。

- 「実装はどうしますか？」: 「PRを作る」(`--pr`)、「commitで止める」(`--no-pr`)、「baseへmergeする」(`--merge`)。小さな変更では前の2つにする。`gh repo view`が失敗するなら「PRを作る」を出さない
- 「レビューはどうしますか？」: 次の順に4つまで。小さな変更と、`NEEDS_AGENT`での報告を求められたworkerでは聞かない
  1. 「実装の中で済ませる」: 実装に関わっていないSubAgentがレビューすると説明に書く
  2. 「PRのレビューbot(`<bot>`)に任せる」(`--pr-review`): PRを選べて、`zsh <skill-dir>/../mjun-implement/scripts/review_bot.sh detect`がbotを出力したときだけ出す
  3. 「`<agent>`を起動し、指摘がなくなるまで繰り返す」(`--external-review <agent>`): `zsh <skill-dir>/../mjun-review-loop/scripts/reviewer.sh list`が出力したagentを、自分と同じ種類を除いて出力順に並べる。並べきれないagentの名前と、`codex:<model>`の形でmodelも自由入力できることを説明に書く。終了コードが3なら、「別のagentと、指摘がなくなるまで繰り返す」の1つにする

## 小さな変更

依頼用のcleanなlinked worktreeがあれば使う。無ければ現在のcommitから`<type>/<slug>`のbranchと専用のworktreeを作り、メインのrepositoryの`.mjun`をsymlinkで張る。

- 新しい振る舞いは、境界入力も含めて先にテストを書き、失敗を確かめてから実装する。READMEなどの利用者向け文書に使い方を追記する
- 触るファイルにある規約(`AGENTS.md`・`CLAUDE.md`)違反も、振る舞いを変えずに直す
- repositoryのテストとlintに加えて、`zsh <skill-dir>/../mjun-rule-lint/scripts/run_local_lint.sh <worktree> HEAD`を通す
- 新しい振る舞いはアプリを動かして確かめる。`.mjun/verify/README.md`があればそれに従う

自分で決めた細部は、入力条件ごとに`- <条件> → <振る舞い>`を1行ずつ書く。Skill toolで`git-commit`を呼び、その一覧と直した規約違反を本文に書く。別のagentのレビューを頼まれたらSkill toolで`mjun-review-loop`を、PRを作るならSkill toolで`github-pr-create`を呼ぶ。worktreeとbranchは残し、種類と理由、worktreeの絶対パス、branch名、同じ一覧を報告する。

## そのほかの種類

Issue番号の依頼で、`.mjun/briefs/`に`Source: #<番号>`を持つ`status: active`のbriefがあれば、それをそのまま渡す。無ければ、次の形で`.mjun/briefs/<英語のkebab-case>.md`を書く。

```markdown
---
kind: bug | refactor | perf | feature
status: active
---

# <作業を表す短いタイトル>

Source: #<Issue番号> (Issueから始めた場合だけ)

## 背景

<依頼の要約と、調べて分かった関係するコード>

<種類ごとの節>

## 完了条件

- [ ] <操作や入力 → 観察できる結果。1件を1つのコマンドで判定できる形にし、境界の場合も書く>

## 範囲

- 触る: <moduleやdirectory>
- 触らない: <変えない領域と、今回はやらないこと>

## Run Log
```

- `bug`: `## 再現手順`、`## 期待する動作` (根拠の`file:line`か引用)、`## 実際の動作` (再現手順を実行した出力)、`## 原因の見当`
- `refactor`: `## 目的` (変更後に観察できる形)、`## 変えない振る舞い`
- `perf`: `## 計測方法` (コマンドと条件)、`## 変更前の値` (複数回の値とばらつき)、`## 目標値`、`## 変えない振る舞い`
- `feature`: `## 目的`、`## 決めたこと` (自分で決めたことと根拠、人間が決めたこと)

briefを渡すまでに、次を守る。

- 既存のテストとlintが通ることは`mjun-implement`が確かめるので、完了条件に書かない
- 外れると方針が変わる技術的な前提は、briefを書く前に`mktemp -d`で最小のコードを動かして確かめ、コマンドと結果を`## 背景`に書く
- `feature`では着手前に合意した仕様と完了条件を使う
- `perf`の目標値が依頼に無ければ、変更前の値を示して聞く
- 複数moduleにまたがる`refactor`と、完了条件が24件を超える作業は、1つのbriefに書き、人間が決めるべき分岐が無くても、渡す前に目的・完了条件・変えない振る舞い・範囲を1回確認する

briefの完了条件と範囲(触るもの・触らないもの)を読み返し、briefごとに1回、Skill toolで`mjun-implement .mjun/briefs/<slug>.md <選ばれたflag>`を呼ぶ。最後に、種類と理由、切り替えた経緯、briefのパスを報告する。
