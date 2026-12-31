---
name: mjun-start
description: repositoryのコードや設定を変える依頼 (バグ修正、機能追加、整理、高速化など) では、小さなものでも、最初に必ず読み込む。PR、CI、Issue、brief、設計docを指定された依頼には使わない。SubAgentは、名前で指定されたときだけ読み込む。
allowed-tools: Read, Write, Edit, Glob, Grep, AskUserQuestion, Bash(git:*), Bash(gh:*), Bash(zsh:*), Bash(ls:*), Bash(cat:*), Bash(mkdir:*), Bash(mktemp:*), Skill(mjun-implement), Skill(mjun-review-loop), Skill(git-commit), Skill(github-pr-create)
---

# mjun-start

依頼を次の種類のどれかに決め、種類と理由を1行で伝えて進める。複数の種類を含む依頼は分けて順に進め、分けられなければ下のほうの種類にする。途中で前提が崩れたときや、`mjun-implement`がbriefの矛盾や不足で止まったときは、確認を取らずに合う種類へ切り替え、理由を伝えて続ける。

- **小さな変更**: 変えるmoduleが1つで、公開された振る舞い(CLIの出力、APIの応答、設定の意味)は足すだけで変えず、人間が決めるべき分岐(外から見える名前、既定値、仕様の解釈)が残らない
- **refactoring**: 振る舞いを変えずに構造を変える
- **性能改善**
- **バグ修正**: 文書・コード・テストが定める動作との食い違いを直す。1行の修正でもこれにする
- **新規機能**: そのほかすべて。正しい動作がどこにも定められていない不具合、既存の振る舞いの変更、保存するデータの形式の変更は、小さくてもこれにする

## 着手前の質問

次の2つのうち依頼に書かれていないものを、1回のAskUserQuestionでまとめて聞く。

- 「実装はどうしますか？」: 「PRを作る」(`--pr`)、「commitで止める」(`--no-pr`)、「baseへmergeする」(`--merge`)。小さな変更では前の2つにする。`gh repo view`が失敗するなら「PRを作る」を出さない
- 「レビューはどうしますか？」: 次の順に4つまで。小さな変更と、`NEEDS_AGENT`での報告を求められたworkerでは聞かない
  1. 「実装の中で済ませる」: 実装に関わっていないSubAgentがレビューすると説明に書く
  2. 「PRのレビューbot(`<bot>`)に任せる」(`--pr-review`): PRを選べて、`zsh <skill-dir>/../mjun-implement/scripts/review_bot.sh detect`がbotを出力したときだけ出す
  3. 「`<agent>`を起動し、指摘がなくなるまで繰り返す」(`--external-review <agent>`): `zsh <skill-dir>/../mjun-review-loop/scripts/reviewer.sh list`が出力したagentを、自分と同じ種類を除いて出力順に並べる。並べきれないagentの名前と、`codex:<model>`の形でmodelも自由入力できることを説明に書く。終了コードが3なら、「別のagentと、指摘がなくなるまで繰り返す」の1つにする

## 小さな変更

現在のcommitから`<type>/<slug>`のbranchと専用のworktreeを作り、メインのrepositoryの`.mjun`をsymlinkで張って、その中で直す。この依頼用のcleanなlinked worktreeにいれば、それを使う。対象のファイルに未commitの変更があれば、先に確認する。

- 新しい振る舞いは、実装の前にテストを書き、失敗することを確かめる
- 触るファイルにある規約(`AGENTS.md`・`CLAUDE.md`)違反も、振る舞いを変えずに直す
- repositoryのlintに加えて、`zsh <skill-dir>/../mjun-rule-lint/scripts/run_local_lint.sh <worktree> HEAD`を通す
- アプリの動かし方は、`.mjun/verify/README.md`があればそれに従う

Skill toolで`git-commit`を呼び、自分で決めたことと直した規約違反を本文に書く。続けて、依頼が別のagentのレビューを求めていれば`mjun-review-loop`を、PRを作るなら`github-pr-create`を呼ぶ。worktreeとbranchは残し、種類と理由、worktreeの絶対パス、branch名、自分で決めたことの一覧を報告する。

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
- `feature`で人間が決めるべき分岐が残れば、briefを書く前に、論点ごとの選択肢と推奨、完了条件の一覧を、1回のAskUserQuestionで示して決めてもらう。見た目の論点には、案ごとの試作を実際のデータで動かした出力を添える
- `perf`の目標値が依頼に無ければ、変更前の値を示して聞く
- 複数moduleにまたがる`refactor`と、完了条件が24件を超える作業は、1つのbriefに書き、人間が決めるべき分岐が無くても、渡す前に目的・完了条件・変えない振る舞い・範囲を1回確認する

Skill toolで`mjun-implement .mjun/briefs/<slug>.md <選ばれたflag>`を呼ぶ。最後に、種類と理由、切り替えた経緯、briefのパスを報告する。
