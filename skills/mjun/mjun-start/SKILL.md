---
name: mjun-start
description: repositoryのコードや設定を変える依頼 (バグ修正、機能追加、整理、高速化など) では、小さなものでも、最初に必ず読み込む。PR、CI、Issue、brief、設計docを指定された依頼には使わない。SubAgentやworkerは、名前で指定されたときだけ読み込む。
allowed-tools: Read, Write, Edit, Glob, Grep, AskUserQuestion, Bash(git:*), Bash(gh:*), Bash(zsh:*), Bash(ls:*), Bash(cat:*), Bash(mkdir:*), Bash(mktemp:*), Skill(mjun-implement), Skill(mjun-review-loop), Skill(git-commit), Skill(github-pr-create)
---

# mjun-start

Issue番号で依頼されたら、最初に`gh issue view`で内容と状態を確認する。closedならそのIssueの作業は始めず、閉じていることを伝えて終える。openで、`.mjun/briefs/`に`Source: #<番号>`を持つ`status: active`のbriefがあれば、種類の分類や小さな変更の判定をせず、そのままSkill toolで`mjun-implement`へ渡す。

作業ごとに種類と理由を1行で伝える。複数の種類を含む依頼は、個別に完了を判定できれば作業を分けて順に進め、briefは別々に渡す。分けられなければ表の下のほうの種類にする。途中で前提が崩れたときや、`mjun-implement`がbriefの矛盾や不足で止まったときは、確認を取らずに合う種類へ切り替え、理由を伝えて続ける。

| 種類                                     | 判断基準                                                                                                        |
| ---------------------------------------- | --------------------------------------------------------------------------------------------------------------- |
| [小さな変更](references/direct.md)       | 実装が1つのmoduleに収まり、既存の公開動作と保存形式を保ち、外から見える名前・既定値・仕様が決まっている         |
| [refactoring](references/refactoring.md) | 振る舞いを変えずに構造を変える                                                                                  |
| [性能改善](references/performance.md)    | 処理速度や資源の使用量を改善する                                                                                |
| [バグ修正](references/bugfix.md)         | 問題の入力に対する期待結果を既存の文書・コード・テストから引用でき、実際の動作と食い違う。修正が1行でも該当する |
| [新規機能](references/feature.md)        | そのほかすべて。正しい動作が決まっていない不具合、既存の振る舞いや保存形式の変更を含む                          |

不具合の報告では、分類する前に「期待する動作」の根拠を探す。たとえば引数が必須でも、値が空のときの扱いまで決まるとは限らない。期待結果をこれから決める場合は新規機能として選択肢を示す。

1つのmoduleに名前を指定されたCLIオプションを足し、省略時の動作と保存形式を保つ場合は、小さな変更として扱う。繰り返し指定などの細部は、既存の実装や文書に沿って自分で決める。

種類を決めたら、質問の前に表のリンクからその種類の手順を読む。種類を切り替えたら、切り替え先の手順を読む。

## 着手前の質問

小さな変更では、対象ファイルに未commitの変更があればその扱いを確認事項に加える。実装後の操作が指定済みで、対象ファイルがcleanなら、そのまま小さな変更の手順へ進む。

種類ごとの手順で見つけた未決事項と、次の2つのうち依頼に書かれていないものを1回のAskUserQuestionでまとめて聞く。

- 「実装はどうしますか？」: 「PRを作る」(`--pr`)、「commitで止める」(`--no-pr`)、「baseへmergeする」(`--merge`)。小さな変更では前の2つにする。`gh repo view`が失敗するなら「PRを作る」を出さない
- 「レビューはどうしますか？」: 次の順に4つまで。小さな変更と、`NEEDS_AGENT`での報告を求められたworkerでは聞かない
  1. 「実装の中で済ませる」: 実装に関わっていないSubAgentがレビューすると説明に書く
  2. 「PRのレビューbot(`<bot>`)に任せる」(`--pr-review`): PRを選べて、`zsh <skill-dir>/../mjun-implement/scripts/review_bot.sh detect`がbotを出力したときだけ出す
  3. 「`<agent>`を起動し、指摘がなくなるまで繰り返す」(`--external-review`とレビュー役を指定): `zsh <skill-dir>/../mjun-review-loop/scripts/reviewer.sh list`が出力したagentを、自分と同じ種類を除いて出力順に並べる。並べきれないagentの名前と、`codex:<model>`の形でmodelも自由入力できることを説明に書く。終了コードが3なら、「別のagentと、指摘がなくなるまで繰り返す」の1つにする

## 実装への引き渡し

小さな変更は、読んだ手順に沿ってこのskillで実装し、報告して終える。

それ以外では、[briefの書き方](references/brief.md)と種類ごとの手順に従い、briefを作る。

briefの完了条件と範囲(触るもの・触らないもの)を読み返し、briefごとに1回、Skill toolで`mjun-implement .mjun/briefs/<slug>.md <選ばれたflag>`を呼ぶ(別のagentのレビューを選んだときは、`--external-review`にレビュー役の指定を添える)。最後に、種類と理由、切り替えた経緯、briefのパスを報告する。
