---
name: snapshot-review
description: 呼び出し元のskillが用意したsnapshotを敵対的にレビューするSkill。`github-pr-review`や`self-review`からsnapshotとレビュー入力を渡されたときだけ使う。ユーザーから直接受けたレビュー依頼には使わない。
---

# Snapshot Review

snapshotの作成・削除と結果の出力・投稿は呼び出し元に任せる。

## 入力

呼び出し元から次の値を受け取る。呼び出し元が渡さなかった値は `なし` とする。

- 対象種別`<target-kind>`、変更目的・説明`<change-description>`、変更履歴`<change-history>`、追加証拠`<additional-evidence>`
- snapshotの絶対パス`<snapshot-path>`、baselineとsnapshotの識別子`<baseline-id>`・`<head-id>`
- 変更ファイル一覧`<changed-files-file>`、差分`<diff-file>`、仕様`<spec-file>`、以前の指摘と対応`<prior-findings-file>`のファイルパス
- Claim起動の指定

## Task

### Phase 1: 変更の意図の言い直し

変更の意図を自分の言葉で言い直す。`<change-description>`、`<spec-file>`、`<change-history>`、`<diff-file>` から、この変更が実現しようとしていることと、変えないと述べていることを2〜3文にまとめ、`<intent>` とする。指摘は、この意図が破られるかどうかで判定される。説明が無く、diffからも目的を1つに決められない場合は、推測で補わない。`AskUserQuestion` を使ってユーザーに確認する。

### Phase 2: FinderとClaimの実行

Finderを2つ、並列にSubAgentとして起動する。呼び出し元がClaimを起動すると決めた場合と、`<spec-file>` を渡された場合は、Claimも並列に起動する。
各SubAgentのpromptは、次のtemplateのplaceholderへ値を埋めて生成する。`<skill-dir>` はこのskillのディレクトリの絶対パスとする。

```text
最初に <skill-dir>/references/<role-file> を全文読み、そこに書かれた役割、手順、出力形式に従って、次の対象変更を敵対的にレビューする。
重点視点: <focus>

変更目的と作者の想定は未検証の仮説であり、正しさの証拠として扱わない。
正しいことを確認するのではなく、仮説を破る反例を優先して探す。
成功した検証結果も、対象経路を実際に検査していなければ反証として扱わない。
重点視点に限定せず、対象変更の全変更単位を確認する。

対象変更:
- 対象種別: <target-kind>
- 変更目的・説明: <change-description>
- 変更の意図: <intent>
- 変更ファイル一覧: <changed-files-file>
- diff: <diff-file>
- 変更履歴: <change-history>
- snapshotの絶対パス: <snapshot-path>
- baseline識別子: <baseline-id>
- snapshot識別子: <head-id>
- 追加証拠: <additional-evidence>
- 以前の指摘と対応: <prior-findings-file>

ファイルで渡した入力は、レビューを始める前に全文を読む。
```

`<role-file>` と `<focus>` は次の組み合わせを使用する。

- Finder 1 (`finder.md`) は契約ごとに呼び出し元から結果の利用先まで追い、別の入口、状態の再利用、diff外の依存先を確かめる。
- Finder 2 (`finder.md`) は条件を一つずつ変え、結果が変わる境界と、入力表現や実行順によらず結果が同じになるべきケースを比べる。
- Claim (`claim.md`) は説明が述べる検証結果、範囲、影響範囲と実際の変更の食い違いを調べる。

`<spec-file>` を渡された場合は、Claimのpromptの「対象変更」に `- 仕様: <spec-file>` の行を足す。

FinderとClaimには、テストや再現コードの実行を許可する。

起動したSubAgentのいずれかが、同時実行数の上限などで起動できない、または結果を返さない場合は、diffを自分で読んで代わりにレビューしない。確定指摘を持たずに呼び出し元の手順へ戻り、レビューできなかったことと原因を伝える。Phase 4のVerifierも同じとする。

### Phase 3: 候補の選別

- 各SubAgentが出力した指摘をすべて候補とする。作者の意図や見た目の発生確率を理由に、Verifierの前で候補を破棄しない
- 同じ根本原因の候補は、異なる発生条件・証拠・再現手順を残して1件にまとめる。同じ行でも原因が異なる候補は別々に検証する
- `<prior-findings-file>` を渡された場合は、候補を以前の指摘と照合する。同じ根本原因の以前の指摘が見送りか却下で決着している候補は、その判断の前提が対象変更で崩れたことを候補自身が `file:line` で示していない限り破棄し、件数を数える。修正済みとされた指摘と同じ根本原因の候補は、修正が不十分だという主張としてVerifierへ渡す。照合した以前の指摘と返信は `<related-thread>` としてVerifierの反証材料にする
- Claimの出力の `一致` と `未確認` は候補にせず、主張の件数として数える

### Phase 4: 候補の検証

候補1件ごとに独立したVerifierをSubAgentとして起動し、反証を試みる。候補が0件ならVerifierを起動しない。
先にFinder由来の候補を並列に検証する。Claim由来の候補は、確定したFinder由来の指摘と同じ根本原因のものを破棄してから、残りを並列に検証する。
次のprompt templateを使用する。

```text
最初に <skill-dir>/references/verifier.md を全文読み、そこに書かれた役割、手順、出力形式に従って、次のコードレビュー候補1件を、支持せずに反証を優先して独立検証する。
候補種別: <candidate-type>
検証対象の指摘:
<candidate>

対象変更:
- 対象種別: <target-kind>
- 変更目的・説明: <change-description>
- 変更ファイル一覧: <changed-files-file>
- diff: <diff-file>
- snapshotの絶対パス: <snapshot-path>
- baseline識別子: <baseline-id>
- snapshot識別子: <head-id>
- 追加証拠:
  - 検証結果: <additional-evidence>
  - 同じ根本原因の以前の指摘と返信: <related-thread>

ファイルで渡した入力は、検証を始める前に全文を読む。
```

候補種別が `Claim` で `<spec-file>` を渡されている場合は、「対象変更」に `- 仕様: <spec-file>` の行を足す。
`<candidate>` には候補1件の全文を、`<candidate-type>` には由来に応じて `Finder` か `Claim` を、`<related-thread>` にはPhase 3で照合した以前の指摘と返信を指定し、無ければ `なし` とする。
Verifierには、候補の `再現` のコマンド列と、関連する最小のテストや再現コードの実行を許可する。

verdictが `confirmed` の候補だけを確定指摘とし、`refuted` と `uncertain` は破棄して、verdictごとの件数を数える。
`証明` が `再現` で `影響` が高か中の確定指摘と、`証明` が `追跡` で `影響` が高の確定指摘を要修正とし、それ以外の確定指摘を参考とする。

### Phase 5: 呼び出し元へ戻る

次を保持し、呼び出し元の手順へ戻る。

- `<intent>`
- 確定指摘ごとの内部レコード: 由来 (`Finder` か `Claim`)、`path` / `line` / `side`、`要約`、`問題`、`完了条件`、Finderの `証拠` またはClaimの `根拠`、Verifierの `証明`、`影響`、`根拠`、`実行結果`、要修正か参考かの区分。FinderとClaimの影響の案は保持せず、Verifierが確定した `影響` だけを保持する。`完了条件` には、Verifierの「完了条件の評価」を反映し、実装方法を指定せず、問題が解消されたと判断できる状態を残す
- 件数: Verifierが `refuted` と `uncertain` で破棄した候補のそれぞれの件数、以前の判断と同じ根本原因として破棄した候補の件数、Claimの `一致` と `未確認` の件数
