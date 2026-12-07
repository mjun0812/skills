# mjun-grilling

[English](README.md)

計画・設計・specに残る意思決定を、ユーザーへの質問で解決する。ユーザーに委ねるのは調査では決まらない判断(価値判断、スコープ、trade-off)だけで、事実はagentが先に集める。設計全体を対象にする設計全体モードと、呼び出し元の[`mjun-specify`](../mjun-specify/README_ja.md)などから渡されたHuman-owned decisionだけを解決する指定decisionモードがある。specやIssueなどの文書は更新せず、決定内容を呼び出し元または会話へ返す。

質問せずにagentが自分で決める場合は[`grill-self`](../../planning/grill-self/README_ja.md)を使う。

## 使い方

- 「計画を詰めて」
- 「計画を改善して」
- 「設計を厳しく問い詰めて」
- 「grillして」

呼び出し元のskillからHuman-owned decisionを渡されたときは、指定decisionモードで動く。

```text
/mjun-grilling
```

## 動作

- 質問の前に、論点に関係する範囲で次を調べる。調べれば分かることはユーザーに聞かない。
  - コードベース、既存の規約、ドキュメント
  - 用語集`CONTEXT.md`(repo直下にあればそれ、無ければ`.mjun/CONTEXT.md`)
  - ADR(`docs/adr/`か`.mjun/adr/`。置き場所は`mjun-specify`の共通記録規則で決まる)
  - 対象specの`design.md`の`## Decisions`
- superseded / deprecatedのADRと`Status: tentative`のdecisionは確定した規約として扱わない。用語の衝突や有効なADRとの矛盾が見つかれば、それ自体を質問の論点にする。
- 各質問に選択肢、推奨回答、その理由を添える。
- 永続化するデータの形式に関わる論点では、既存のデータと、それを読む旧版や他のツールが今までどおり使える案を推奨にする。使えなくなる案を推奨するのは、互換を保つ案では要求を満たせないときだけにし、旧版や他のツールで何が起きるかを選択肢の説明に書く。
- 前提が解決済みの論点だけを聞く。互いに依存しない論点は1回にまとめて聞く。1回に出せる質問の数に上限があれば、超える分も同じroundとして、他の論点の前提になっているものから順に続けて出す。
- 選択式の質問をユーザーに出す機能があればそれを使う。無い環境では、SKILL.mdのTemplate(`### Round`、`#### Q`、選択肢、推奨、理由)で提示して返信を待つ。
- 設計全体モード(デフォルト)は、会話中の計画・設計・既存specを対象にする。
  - 論点を設計ツリー(1つの決定から派生する決定の木)として持つ。前提となる決定がすべて解決済みで、今すぐ聞ける論点の集合(frontier)を、1 roundでまとめて聞く。回答でツリーを更新し、新たに聞けるようになった論点で次のroundを組む。
  - ファイル、コード、外部仕様の調査が要る論点はSubAgentへ委譲し、結果を待たずに残りのfrontierを先に聞く。結果が届いたら、その下流をfrontierに加える。
  - frontierが空になったら終了する。それまでは終了を提案しない。ユーザーが続行を求めたら、論点の洗い出しからやり直す。
  - 終了時に、質問と回答の対応が分かる形で回答履歴をまとめ、ユーザーに確かめないまま仮定した論点を残さない。ユーザーが共有理解に達したと確認するまで、決めた内容の実行(実装や文書の更新)に移らない。
- 指定decisionモードは、呼び出し元から渡されたHuman-owned decisionだけを解決する。
  - decisionごとの論点、選択肢、調査結果を受け取る。agentの採択案が付いていれば推奨として扱う。調査結果で判断材料が足りないときだけ追加で調べる。別のdecisionの答えで選択肢が変わるdecisionは、前提の回答を得てから聞く。他の論点へは広げない。
  - 回答を得たら、decisionごとに`## Resolution`ブロック(`Decision`、`Owner: human`、`Result`、`Rationale`、`Remaining uncertainty`)を呼び出し元へ返す。残った不確実性がなければ「なし」と書く。
  - 返した後もターンを終えず、呼び出し元の手順の続きへ戻る。

## 依存

- Skill: Skill toolで呼ぶ他のskillはない。[`mjun-specify`](../mjun-specify/README_ja.md)が呼び出し元として、指定decisionモードで使う。
- `mjun-specify`の`references/glossary_and_adr.md`を相対パス(`../mjun-specify/references/`)で読むため、[`mjun-specify`](../mjun-specify/README_ja.md)も一緒にinstallされている必要がある。
- 必要なCLIはない。
- 任意: 選択式の質問をユーザーに出す機能。

手順の詳細は[SKILL.md](SKILL.md)を参照。
