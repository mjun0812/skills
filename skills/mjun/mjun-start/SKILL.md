---
name: mjun-start
description: >-
  開発作業の依頼を規模・種類に応じて適切な流れで進めるSkill。
  ユーザーが「これを直して」「この不具合を修正して」「ここを整理して」「遅いので速くして」「この機能を足して」のように作業を依頼したときや、mjun-implementから振り戻されたときに使うこと。
  SubAgentやworkerとして動いているagentは、呼び出し元がこのskillを名前で指定したときだけ使うこと。
allowed-tools: Read, Write, Edit, Glob, Grep, AskUserQuestion, Bash(git:*), Bash(gh:*), Bash(zsh:*), Bash(ls:*), Bash(cat:*), Bash(mkdir:*), Bash(mktemp:*), Skill(mjun-implement), Skill(mjun-review-loop), Skill(git-commit), Skill(github-pr-create)
---

# mjun-start

依頼を作業の種類へ振り分け、合った流れで進めるSkill。実装は小さな変更も含めて専用のlinked worktreeで行う(小さな変更はこのskill、それ以外は`mjun-implement`が用意する)。

## 作業の種類

| 種類        | 当てはまる依頼                                                           | 進め方                                                                                              |
| ----------- | ------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------- |
| 小さな変更  | [条件](references/direct.md#条件)をすべて満たす局所的な変更              | このskillの中で直す([references/direct.md](references/direct.md))                                   |
| バグ修正    | 既存の振る舞いが文書・コード・テストの期待から外れている                 | briefを書いて`mjun-implement`へ渡す([references/bugfix.md](references/bugfix.md))                   |
| refactoring | 振る舞いを変えずに構造を変える                                           | briefを書いて`mjun-implement`へ渡す([references/refactoring.md](references/refactoring.md))         |
| 性能改善    | 計測できる遅さや重さを減らす                                             | 計測条件と変更前の値を決めてbriefを書き渡す([references/performance.md](references/performance.md)) |
| 新規機能    | 新しい振る舞いの追加(小さな変更を除く)、または期待する振る舞い自体の変更 | briefを書いて`mjun-implement`へ渡す([references/feature.md](references/feature.md))                 |

### 振り分けの基準

- 動作の誤りを直す変更は、1行でもバグ修正にする
- 「正しい動作」が文書・コード・テストのどれにも決まっていない不具合は、仕様の判断なので新規機能にする
- 永続化するデータ形式を変える変更は、規模が小さくても新規機能にする
- 大きな作業(完了条件が24件超の見込み、複数moduleにまたがるrefactoring)も1つのbriefにまとめる。brief作成後、人間が決める分岐は無くても完了条件と範囲をAskUserQuestionで1回確認する
- 複数種類を含む依頼は分けられるなら分けて順に進め、分けられなければ重い種類で扱う

## 進め方

1. **依頼を読む**: Issue番号なら`gh issue view <N> --json number,state,title,body,labels,comments,url`で取得し、closedなら中止して報告する。`.mjun/briefs/`に`Source: #N`を持つactiveなbriefがあれば、そのまま`mjun-implement`へ渡す
2. **種類を決める**: 判断に必要な範囲だけコードを読み、調べれば分かることは聞かない
3. **種類を伝える**: 選んだ種類と理由を1行で伝えて進む。判断に迷うときだけAskUserQuestionで確認する
4. **実装後の操作とレビューを決める**: 次の2つを1回のAskUserQuestionでまとめて聞く。依頼に書いてあるものは聞かない
   - 実装後の操作: 「実装はどうしますか？」と聞く(小さな変更は「PRを作る / commitで止める」、それ以外は「PRを作る」(`--pr`) / 「commitで止める」(`--no-pr`) / 「baseへmergeする」(`--merge`)。`gh repo view`が失敗するならPRの選択肢を出さない)
   - レビュー: 「レビューはどうしますか？」と聞く。小さな変更と、依頼が`NEEDS_AGENT`での報告を定めている場合(orchestratorのworker)は聞かず、依頼が求めているときだけ使う。選択肢は次の順に並べ、4つまでにする
     1. 「実装の中で済ませる」: 実装に関わっていない`reviewer` SubAgentがレビューすると説明に書く
     2. 「PRのレビューbot(`<bot>`)に任せる」: 実装後の操作でPRを選べて、`zsh <skill-dir>/../mjun-implement/scripts/review_bot.sh detect`がbotを出力したときだけ出す。選ばれたら`--pr-review`を渡す。PRを作らない操作と一緒に選ばれたら「実装の中で済ませる」として扱い、その旨を伝える
     3. 「`<agent>`を起動し、指摘がなくなるまで繰り返す」: `zsh <skill-dir>/../mjun-review-loop/scripts/reviewer.sh list`が出力したagentを、自分と同じ種類を除いて出力順に並べる。並べきれないagentの名前と、`codex:<model>`の形でmodelも自由入力で指定できることを説明に書く。終了コードが3ならHerdrとRexのどちらの中でもなくagentを起動できないので、「別のagentと、指摘がなくなるまで繰り返す」の1つにする。選ばれたら`--external-review`と、レビュー役(`codex`や`codex:<model>`)を渡す
5. **進める**: 種類ごとのreferenceを読んで実行する
6. **報告する**: 選んだ種類と理由、途中の切り替え経緯(あれば)、成果(PR URL・commit)、briefパスを示す

## brief

小さな変更以外では、[references/brief.md](references/brief.md)の形式で`.mjun/briefs/<slug>.md`にbriefを書く(slugは英語kebab-case。重複時は末尾に`-2`)。

briefを書く前に、選ぼうとしている方針が未確認の技術的前提(API・libraryの挙動、既存処理の返り値、保存データの形など)に立っていないかを確認する。外れると方針が変わる前提だけは、`mktemp -d`上の最小コマンド・scriptで確かめ、コマンドと結果を`## 背景`に書く。コードを読めば分かることや細部の前提は実行しない。

`mjun-implement`はSkill toolで`mjun-implement .mjun/briefs/<slug>.md <実装後の操作のflag>`として呼ぶ(PRのレビューbotに任せるなら`--pr-review`を、別のagentのレビューを使うなら`--external-review`を足し、レビュー役や回数の指定があれば文で添える)。

## 重い種類へ切り替える

作業中に前提が崩れたら、確認を取らずより重い種類へ切り替え、理由を1行で伝えて続ける。

- 小さな変更で既存の振る舞いの誤りを直していると分かった → バグ修正
- 小さな変更・refactoring・性能改善で既存の振る舞いを変える必要が出た → 新規機能
- バグの「正しい動作」は未定義または変更が必要だと分かった → 新規機能
- 小さな変更の[条件](references/direct.md#条件)を1つでも外れた → 新規機能
- refactoringが複数moduleへ広がった → briefの範囲を広げ、完了条件と範囲を1回確認する
- `mjun-implement`がcontractと現実の矛盾(`RETURN_TO_SOURCE`)やbrief不足で止まった → briefと停止理由を素材に新規機能へ切り替える
