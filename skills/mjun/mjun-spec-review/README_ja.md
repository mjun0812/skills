# mjun-spec-review

[English](README.md)

specを、それを書いた会話とは別のfresh contextで敵対的にレビューし、検証を通過した指摘だけをチャットへ返す。書き手の判断と根拠を未検証の仮説として扱い、sourceの原文、ADR、用語集、他のactiveなspec、既存のコードと照らし合わせて、承認や実装の前に解消すべき食い違いを探す。ファイルは読むだけで、spec、design、decisions、コードを変更しない。

人間との対話で仕様の分岐を決めるには[`mjun-grilling`](../mjun-grilling/README_ja.md)を、コード差分のレビューには[`self-review`](../../review/self-review/README_ja.md)を使う。

## 使い方

- 「このspecをレビューして」
- 「#Nの仕様を検査して」
- 「specがコードやADRと食い違っていないか見て」

```text
/mjun-spec-review
/mjun-spec-review .mjun/specs/<slug>
/mjun-spec-review #123
/mjun-spec-review pr#45
```

承認前のspec reviewとして、他のskillから呼ばれることもある。

## 引数

| 引数     | 効果                                                                                                                                                                                                             |
| -------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `source` | レビュー対象(任意)。`.mjun/specs/<slug>`(配下のファイルパスでも可)、Issue番号(`#123`または`123`)、PR番号(`pr#45`またはPRのURL)、設計を書いたMarkdownのパスのいずれか。未指定なら会話中の設計や計画を対象にする。 |

## 動作

- 指摘の根拠は、specの外に実在するもの(実コードの`file:line`、sourceの原文、ADR・用語集・既存の文書、他のspec)か、人間が決めたdecisionでなければならない。spec内の記述どうしの読み比べや一般論だけを根拠にした懸念は扱わない。ただし、永続データの形式を変える設計は、根拠が設計の記述だけでも、既存データの扱いを承認前に見る。task分解はレビューしない。
- 厳しさは探索範囲と反証の深さに使い、指摘の証拠基準は下げない。

手順は次の4段階で進む。

1. 材料の収集。reviewerとverifierはこの会話を読めないので、contract(要求・制約・スコープ)、実装設計、決定の経緯、sourceの原文、Human-owned decisionの一覧、参照文書のパス一覧をここで揃える。sourceの形で材料の取り方が変わる。
   - spec mode(`.mjun/specs/<slug>`): `spec.md`がcontract、`design.md`が実装設計になる。`spec.md`に`Source: #N`があれば、そのIssueの本文とコメントをsourceの原文にする。あわせて`mjun-implement`の`scripts/check_spec_format.sh`を実行し、出力の各行を形式の指摘として扱う。
   - Issue番号: 取り込み済みの`status: active`のspecがあればspec modeで扱う。無ければissue modeとして`gh issue view`で本文とコメントを読み、投影された判断シートとAcceptance Criteriaがあればそれをcontractと決定の経緯にする。
   - PR番号: PR本文の`Closes #N`などからIssue番号を取り出し、Issue番号として解決する。取り出せなければ中止する。PRのコード差分は読まない。
   - Markdownのパス(doc mode): 要求・制約・スコープの記述をcontract、実装方針の記述を実装設計にする。
   - 未指定(conversation mode): 会話中の設計や計画を、contractと設計本文に分けて書き起こす。素材が無ければ中止する。
   - どのmodeでも、用語集`CONTEXT.md`、ADR、対象以外のactiveなspecのパス一覧を集める。`gh`が失敗したら中止してエラーを報告する。
2. reviewerによる候補の発見。fresh contextのSubAgentを1体起動し、読み取り(Read / Glob / Grep)だけを許可する。観点は、sourceとの乖離、ADR・用語集との衝突、他のactiveなspecとの衝突、既存コードとの整合、永続データの扱い、Human-owned decisionとの矛盾の6つである。採否は次の段階で決めるので、取りこぼさないことを優先し、書き手の意図を理由に候補を捨てない。
3. verifierによる反証。全候補を1体のverifier SubAgentへ渡し、候補ごとに誤りである理由を探させる。許可するのはrepository内の読み取りと`git`の読み取り系コマンドだけである。`confirmed`だけを確定指摘にし、`refuted`と`uncertain`は捨てる。確定指摘の根拠に`file:line`があれば、親がその行を読み、引用が実在して主張と一致するものだけを残す。
4. 出力。確定指摘だけをチャットへ出力し、ファイルには保存しない。形式の指摘を先に、次に観点番号順に並べる。応答の最後に、`SOURCE`、`VERDICT`、`FINDINGS`、`HUMAN_DECISION_CONFLICTS`、`SUMMARY`を持つ構造化ブロックを1つだけ置く。`FINDINGS`が0件で`HUMAN_DECISION_CONFLICTS`もnoneのときだけ`VERDICT`が`PASS`になり、それ以外は`NEEDS_FIXES`になる。見られなかった範囲は`SUMMARY`に書く。呼び出し元のskillから呼ばれたときは、ブロックを出力した後も呼び出し元の手順へ戻る。

## 依存

- Skill: Skill toolで呼ぶskillは無い。ただし次の2つのskillのファイルを相対パスで読むので、同じ階層に一緒にinstallする必要がある。
  - [`mjun-implement`](../mjun-implement/README_ja.md): `scripts/check_spec_format.sh`(spec modeでspecの形式を検査する)
  - [`mjun-specify`](../mjun-specify/README_ja.md): `references/glossary_and_adr.md`(ADRと用語集の置き場所の決め方)
- `git`、zsh。Issue番号やPR番号をsourceにするときは`gh`。`check_spec_format.sh`は`awk`、`grep`、`sort`を使う

手順の詳細は[SKILL.md](SKILL.md)を参照。
