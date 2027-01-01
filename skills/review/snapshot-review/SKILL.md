---
name: snapshot-review
description: ほかのskillが用意したsnapshotをレビューする。その手順から呼ばれたときだけ使う。
---

# Snapshot Review

呼び出し元が用意したsnapshotをSubAgentに敵対的にレビューさせ、独立した検証を通った指摘だけを返す。snapshotの作成と削除、結果の出力と投稿は、呼び出し元が行う。

## 入力

呼び出し元から次を受け取る(未指定は`なし`)。

`<target-kind>` (対象種別)、`<change-description>` (変更目的・説明)、`<review-scope>` (対象の範囲の補足)、`<spec-file>` (完了条件を書いた仕様のパス)、`<changed-files-file>` (変更ファイル一覧のパス)、`<diff-file>` (diffのパス)、`<change-history>` (変更履歴)、`<snapshot-path>` (snapshotの絶対パス)、`<baseline-id>` (baseline識別子)、`<head-id>` (snapshot識別子)、`<additional-evidence>` (失敗CIログなどの追加証拠)、`<prior-findings-file>` (以前の指摘と対応のパス)、`<open-findings-file>` (直ったかを確かめる以前の指摘のパス)、`<open-findings-baseline>` (以前の指摘を検証するときのbaseline識別子)、Claim起動の有無。

変更の説明、仕様、commit messageのどこにも目的が書かれておらず、diffが2つ以上の振る舞いを変えていれば、SubAgentを起動する前に`AskUserQuestion`で目的を尋ね、答えを変更の説明として使う。

各SubAgentに共通の条件、担当する役割と重点、必要な入力を渡す。役割ごとの指示書(`<skill-dir>/references/<role-file>`)の絶対パスを指定し、最初に全文を読ませる。ファイルで渡した入力も開始前に全文を読ませる。SubAgentを起動できないか、結果が返らなければ、自分で代わりにレビューせず、レビューできなかったことと原因だけを呼び出し元へ返して終える。

## 全員に渡す共通の条件

- 変更目的と作者の想定は未検証の仮説であり、正しさの証拠にしない。対象経路を実際に検査していない成功結果やテストは反証にしない。
- 調査・検証の前に、snapshot内で対象ファイルに適用される`AGENTS.md`・`CLAUDE.md`・関連ドキュメントを確認する。
- 指摘は対象の変更が持ち込んだか表に出した問題で、現実的な入力から具体的な実害が起こるものに限る。変更前からある問題、既存の検査やエラー処理で止まる失敗、改善の提案は含めない。見送りか却下で決着した以前の指摘は、その前提が今回の変更で崩れたことを`file:line`で示せる場合だけ、もう一度出す。
- snapshotと元の作業ツリーは読み取り専用にする。両方の外に`dir=$(mktemp -d)`で作業場所を作り、`git -C <snapshot-path> checkout-index --all --prefix="$dir/"`でコピーを書き出す。実行はその中に限り、検証後に自分のコピーを片付ける。
- コードを実行する前に、データの保存先を読んで確かめ一時ディレクトリーに替える。portはOS割り当ての空きportを使い、自分が起動したprocessだけをPID指定で止める(`pkill`・`killall`禁止)。deployや外部への書き込みはしない。

## 1. 候補を探す

次のSubAgentを並列に起動する。全員に対象変更の入力(`<target-kind>`・`<change-description>`・`<review-scope>`・`<changed-files-file>`・`<diff-file>`・`<change-history>`・`<snapshot-path>`・`<baseline-id>`・`<head-id>`・`<additional-evidence>`・`<prior-findings-file>`)を渡し、`<spec-file>`はClaimにも渡す。

| 役割                           | 重点                                                                                   |
| ------------------------------ | -------------------------------------------------------------------------------------- |
| [Finder](references/finder.md) | 変更した処理を、diffの外も含めて、呼び出し元から結果の利用先まで追う                   |
| [Finder](references/finder.md) | 結果を左右する条件を1つずつ変え、境界と、入力の表現や実行順の違いで結果を比べる        |
| [Claim](references/claim.md)   | 説明と実際の変更の食い違い (呼び出し元が起動を指定したか、`<spec-file>`がある場合だけ) |

## 2. 候補を検証する

- SubAgentが出した候補を、作者の意図や発生確率を理由にVerifier前で破棄しない。Claim出力の`一致`と`未確認`は候補にしない。
- `<prior-findings-file>`がある場合、見送り・却下で決着した指摘と同原因の候補は「その前提が対象変更で崩れたこと」を`file:line`で示していない限り破棄する。「修正済み」と同原因の候補はVerifierへ渡し、該当する以前の指摘と返信を`<related-thread>`として渡す。
- `<open-findings-file>`があれば、そこに載る指摘(`last-review.json`のインライン指摘と`body`の未インライン指摘を含む)をresolve済みかにかかわらず1件ずつ候補に加え、位置を今のsnapshotの行へ直す。見送り・却下済みの指摘は上と同じ基準で破棄する。
- 同じ根本原因の候補は、異なる発生条件・証拠・再現手順を残して1件にまとめる。先にFinder由来(`<open-findings-file>`から加えた候補を含む)を候補1件ごとに別の[Verifier](references/verifier.md)で並列検証し、Claim由来は確定したFinder指摘と同じ根本原因のものを除いてから並列検証する。
- 各Verifierには`候補種別` (`Finder`か`Claim`)、候補全文、対象変更の入力(`<additional-evidence>`と`<related-thread>`を含む)を渡す。Claim候補で`<spec-file>`があればそれも渡す。
- `<open-findings-file>`から加えた候補(まとめたものを含む)のVerifierには、対象の範囲を`なし`、baselineを`<open-findings-baseline>`に替える。diffと変更ファイル一覧はsnapshotを汚さず、snapshot内で`git diff <open-findings-baseline> <head-id>`を実行して読むか、一時ディレクトリーに書いて検証後に片付ける。
- `confirmed`だけを確定指摘とし、`refuted`と`uncertain`は破棄する。

## 3. 呼び出し元へ返す

確定指摘ごとに次を持って、呼び出し元の手順へ戻る。

- 由来(`Finder`か`Claim`)、元のソースファイルの`path`、`line`、`side` (追加行は変更後の行番号と`RIGHT`、削除行は変更前の行番号と`LEFT`)、要約
- 問題、完了条件(Verifierの評価を反映し実装方法を指定しない)、証拠(Claimは根拠)
- Verifierの証明(`再現`か`追跡`)、Verifierの根拠(`追跡`時は再現できなかった理由を含む)、実行したコマンドと出力
- `<open-findings-file>`から加えた指摘(まとめたものを含む)なら、元の指摘の`url` (threadが無ければreviewの`url`)
