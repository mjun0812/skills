# mjun-spec-review

[English](README.md)

specが前提にする既存コードの事実を、それを書いた会話とは別のfresh contextで確かめ、コードの行を根拠に持つ食い違いだけをチャットへ返す。書き手は自分の調査を信じているので、思い込みとコードの食い違いに自分では気付けない。ファイルは読むだけで、spec、design、コードを変更しない。

人間との対話で仕様の分岐を決めるには[`mjun-grilling`](../mjun-grilling/README_ja.md)を、コード差分のレビューには[`self-review`](../../review/self-review/README_ja.md)を使う。

## 使い方

- 「このspecをレビューして」
- 「#Nの仕様を検査して」
- 「specがコードと食い違っていないか見て」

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

- 見るのは、既存のコードとの整合だけである。指摘の根拠は、実コードの`file:line`とその行の引用でなければならない。文書どうしを読み比べる観点と、コードで確かめられない懸念は扱わない。
- それ以外の確認は、次のものが受け持つ。
  - specの形式、ACのテストが骨組みにあるか、他のactiveなspecとのChange Outlineの重なり、既存データの扱いの記載: `mjun-implement`の`scripts/check_spec_format.sh`
  - sourceの要求との乖離と、人間の決定と本文の食い違い: 判断シートを読んで承認する人間
  - 設計が成り立つかどうかの不安: [`mjun-specify`](../mjun-specify/README_ja.md)の骨組みとACのテスト、試作、最小実装
  - 実装の構造とtask分解: 実装のreviewerと、実装中の再分解

手順は次の3段階で進む。

1. 材料の収集。reviewerはこの会話を読めないので、contract(要求・制約・スコープ)、実装設計、Human-owned decisionの一覧をここで揃える。sourceの形で材料の取り方が変わる。
   - spec mode(`.mjun/specs/<slug>`): `spec.md`がcontract、`design.md`と`skeleton.patch`(ACのテストと骨組み)が実装設計になる。あわせて`mjun-implement`の`scripts/check_spec_format.sh`を実行し、出力の各行を形式の指摘として扱う。
   - Issue番号: 取り込み済みの`status: active`のspecがあればspec modeで扱う。無ければissue modeとして`gh issue view`で本文とコメントを読み、投影された判断シートとAcceptance Criteriaがあればそれをcontractにする。
   - PR番号: PR本文の`Closes #N`などからIssue番号を取り出し、Issue番号として解決する。取り出せなければ中止する。PRのコード差分は読まない。
   - Markdownのパス(doc mode): 要求・制約・スコープの記述をcontract、実装方針の記述を実装設計にする。
   - 未指定(conversation mode): 会話中の設計や計画を、contractと実装設計に分けて書き起こす。素材が無ければ中止する。
   - `gh`が失敗したら中止してエラーを報告する。
2. reviewerによるレビュー。fresh contextのSubAgentを1体起動し、読み取り(Read / Glob / Grep)だけを許可する。reviewerは、設計が既存のコードについて述べることを、コードを読んで確かめる。メイン会話は各指摘の根拠の行を読み、引用が実在する指摘だけを確定指摘にする。引用が実在する指摘は、書き手の意図を理由に捨てない。
3. 出力。確定指摘だけをチャットへ出力し、ファイルには保存しない。形式の指摘を先に、次にコードの指摘を並べる。応答の最後に、`SOURCE`、`VERDICT`、`FINDINGS`、`HUMAN_DECISION_CONFLICTS`、`SUMMARY`を持つ構造化ブロックを1つだけ置く。`FINDINGS`が0件のときだけ`VERDICT`が`PASS`になり、それ以外は`NEEDS_FIXES`になる。人間の決定がコードの事実と食い違う指摘は、`HUMAN_DECISION_CONFLICTS`にも挙げる。見られなかった範囲は`SUMMARY`に書く。呼び出し元のskillから呼ばれたときは、ブロックを出力した後も呼び出し元の手順へ戻る。

## 依存

- Skill: Skill toolで呼ぶskillは無い。ただし[`mjun-implement`](../mjun-implement/README_ja.md)の`scripts/check_spec_format.sh`(spec modeでspecの形式を検査する)を相対パスで読むので、同じ階層に一緒にinstallする必要がある。
- `git`、zsh。Issue番号やPR番号をsourceにするときは`gh`。`check_spec_format.sh`は`awk`、`grep`、`cut`、`sort`を使う

手順の詳細は[SKILL.md](SKILL.md)を参照。
