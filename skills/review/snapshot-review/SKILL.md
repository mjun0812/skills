---
name: snapshot-review
description: >-
  呼び出し元のskillが用意したsnapshotを敵対的にコードレビューし、検証を通過した指摘だけを呼び出し元へ返すSkill。
  `github-pr-review` や `self-review` のように、snapshotとレビュー入力を用意したskillの手順から呼ばれたときに使うこと。
  ユーザーからレビューを依頼された場合は使わない。PRのレビューには `github-pr-review` を、自分の変更のレビューには `self-review` を使う。
---

# Snapshot Review

呼び出し元が用意したsnapshotに対し、重点の異なるFinder SubAgent 2体と(必要に応じ) Claim SubAgentで指摘候補を探し、候補ごとに独立したVerifier SubAgentで反証を試みる。
snapshotの作成・削除と結果の出力・投稿は呼び出し元が行い、このskillは確定指摘を保持して戻る。

## 入力

呼び出し元から次を受け取る(未指定の値は`なし`)。

| placeholder                | 内容                                       |
| -------------------------- | ------------------------------------------ |
| `<target-kind>`            | 対象種別                                   |
| `<change-description>`     | 変更目的・説明                             |
| `<review-scope>`           | レビュー対象の範囲についての補足           |
| `<spec-file>`              | 完了条件を書いた仕様のファイルパス         |
| `<changed-files-file>`     | 変更ファイル一覧のファイルパス             |
| `<diff-file>`              | diffのファイルパス                         |
| `<change-history>`         | 変更履歴                                   |
| `<snapshot-path>`          | snapshotの絶対パス                         |
| `<baseline-id>`            | baseline識別子                             |
| `<head-id>`                | snapshot識別子                             |
| `<additional-evidence>`    | 失敗したCIなどの検証結果                   |
| `<prior-findings-file>`    | 以前の指摘と対応を書いたファイルのパス     |
| `<open-findings-file>`     | 直ったかを確かめる以前の指摘のファイルパス |
| `<open-findings-baseline>` | 以前の指摘を検証するときのbaseline識別子   |
| Claimを起動するかどうか    | 呼び出し元が決める                         |

## Task

`<skill-dir>`はこのSKILL.mdのディレクトリの絶対パス。

### Phase 1: 変更の意図の言い直し

`<change-description>`・`<spec-file>`・`<change-history>`・`<diff-file>`から、この変更が実現することと変えないことを自分の言葉で2〜3文にまとめ`<intent>`とする。説明が無くdiffからも目的を1つに決められない場合は推測せず`AskUserQuestion`でユーザーに確認する。

### Phase 2: FinderとClaimの実行

Finder 2体を並列にSubAgentとして起動する。呼び出し元がClaim起動を指定した場合または`<spec-file>`がある場合はClaimも並列起動する。Finder・Claimにはテストや再現コードの実行を許可する。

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
- 対象の範囲: <review-scope>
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

| SubAgent | `<role-file>` | `<focus>`                                                                                                                   |
| -------- | ------------- | --------------------------------------------------------------------------------------------------------------------------- |
| Finder 1 | `finder.md`   | 契約ごとに呼び出し元から結果の利用先まで追い、別の入口、状態の再利用、diff外の依存先でも契約が守られるか確かめる            |
| Finder 2 | `finder.md`   | 判定を左右する条件を1つずつ変え、結果が変わるべき境界と、入力の表現や実行順が違っても結果が変わらないはずのケースを比較する |
| Claim    | `claim.md`    | 変更の説明が述べる検証の結果、範囲、影響範囲と、実際の変更との食い違い                                                      |

- `<spec-file>`がある場合はClaimの「対象変更」に`- 仕様: <spec-file>`を足す。
- 起動できない・結果を返さないSubAgentがある場合は、自分でdiffを読んで代わりにレビューしない。確定指摘を持たず呼び出し元へ戻り、失敗と原因を伝える(Phase 4のVerifierも同じ)。

### Phase 3: 候補の選別

- SubAgentが出力した指摘をすべて候補とし、作者の意図や発生確率を理由にVerifier前で破棄しない。
- 同じ根本原因の候補は異なる発生条件・証拠・再現手順を残して1件にまとめる(同じ行でも原因が違えば別件にする)。
- `<prior-findings-file>`がある場合、同じ根本原因の以前の見送り・却下候補は「その判断の前提が対象変更で崩れたこと」を`file:line`で示していない限り破棄する。修正済みの指摘と同じ根本原因なら「修正が不十分」とみなしてVerifierへ渡し、該当する以前の指摘および返信を`<related-thread>`へ渡す。
- `<open-findings-file>`がある場合、そこに載る指摘を、resolve済みかどうかに関わらず1件ずつ候補に加え、位置を今のsnapshotの行へ直す。見送り・却下された指摘は、上と同じ基準で破棄する。Finder・Claimが同じ根本原因の候補を出していれば1件にまとめる。
- Claim出力の`一致`と`未確認`は候補にしない。

### Phase 4: 候補の検証

候補が0件なら起動しない。候補1件ごとに独立したVerifierをSubAgentとして起動する。先にFinder由来を並列検証し、Claim由来は確定したFinder指摘と同じ根本原因のものを除いてから並列検証する。候補の再現コマンドと最小テストの実行を許可する。

```text
最初に <skill-dir>/references/verifier.md を全文読み、そこに書かれた役割、手順、出力形式に従って、次のコードレビュー候補1件を、支持せずに反証を優先して独立検証する。
候補種別: <candidate-type>
検証対象の指摘:
<candidate>

対象変更:
- 対象種別: <target-kind>
- 変更目的・説明: <change-description>
- 対象の範囲: <review-scope>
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

- `<candidate-type>`には`Finder`か`Claim`、`<candidate>`には候補1件の全文、`<related-thread>`にはPhase 3で見つけた以前の指摘と返信(無ければ`なし`)を入れる。Claim候補で`<spec-file>`がある場合は「対象変更」に`- 仕様: <spec-file>`を足す。
- `<open-findings-file>`から加えた候補(まとめたものを含む)では、「対象変更」のbaseline識別子を`<open-findings-baseline>`に、変更ファイル一覧とdiffを「snapshotで`git diff <open-findings-baseline> <head-id>`を実行して読む」に、対象の範囲を`なし`に替える。以前の指摘は今回のdiffより前の変更が原因なので、今回の範囲のままでは「対象外」「対象変更が導入していない」と誤って反証されるためである。
- `confirmed`だけを確定指摘とし、`refuted`と`uncertain`は破棄する。

### Phase 5: 呼び出し元へ戻る

ユーザー報告・ファイル書き出し・外部投稿は行わず、確定指摘ごとに次のレコードを保持して呼び出し元の手順へ戻る: 由来(`Finder` / `Claim`)、`path` / `line` / `side`、`要約`、`問題`、`完了条件` (Verifierの「完了条件の評価」を反映し、実装方法を指定しない)、Finderの`証拠`またはClaimの`根拠`、Verifierの`証明`・`根拠`・`実行結果`、`<open-findings-file>`から加えた指摘(まとめたものを含む)なら元の指摘の`url`(threadが無ければreviewの`url`)
