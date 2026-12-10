---
name: mjun-spec-review
description: >-
  spec (`.mjun/specs/<slug>`、GitHub Issue / PR番号、設計Markdown、または会話中の設計) が前提にする既存コードの事実を、fresh contextのreviewerがコードを読んで確かめ、コードの行を根拠に持つ食い違いだけをチャットへ返すSkill。ファイルは編集しない。
  ユーザーが「このspecをレビューして」「#Nの仕様を検査して」「specがコードと食い違っていないか見て」と依頼したときや、呼び出し元skillから承認前のspec reviewを渡されたときに使うこと。
  人間との対話で仕様の分岐を決める用途や、コード差分のレビュー (PR番号を渡されてもコードは見ない) には使わない。
allowed-tools: Task, Read, Glob, Grep, AskUserQuestion, Bash(git rev-parse:*), Bash(gh issue view:*), Bash(gh pr view:*), Bash(zsh:*)
---

# mjun-spec-review

specが前提にする既存コードの事実を、それを書いた会話とは別のfresh contextで確かめるSkill。書き手は自分の調査を信じているので、思い込みとコードの食い違いに自分では気付けない。reviewerは、設計が既存のコードについて述べることをコードを読んで確かめ、`file:line` とその行の引用を根拠に持つ食い違いだけを返す。

見るのは、既存のコードとの整合だけである。文書どうしを読み比べる観点と、コードで確かめられない懸念 (起こると決まっていない失敗、将来に備えるだけの構造) は扱わない。文書だけから論じると、起こりもしない懸念が増え、その対応に承認前の時間を使うことになるからである。それらは次のものが受け持つ。

- specの形式、ACのテストが骨組みにあるか、他のactiveなspecとのChange Outlineの重なり、既存データの扱いの記載: `check_spec_format.sh` (Phase 1で実行する)
- sourceの要求との乖離と、人間の決定と本文の食い違い: 判断シートを読んで承認する人間
- 設計が成り立つかどうかの不安: mjun-specifyの骨組みとACのテスト (buildとテストの実行で確かめる)、試作、最小実装
- 実装の構造とtask分解: 実装のreviewerと、実装中の再分解

ファイルは読むだけで、spec・design・コードを変更しない。指摘をどう反映するかは呼び出し元 (人間、または承認前のspec reviewとしてこのskillを呼んだ側) が決めるからである。

## Arguments

- `source` (任意): `.mjun/specs/<slug>` (配下のファイルパスでも可)、GitHub Issue番号 (`#123` / `123`)、PR番号 (`pr#45` / PRのURL)、または設計を書いたMarkdownのパス。未指定なら会話中の設計・計画を対象にする

## Task

### Phase 1: sourceの解決と材料の収集

reviewerはこの会話を読めないので、レビューに要る材料をここで揃える。材料は、contract (要求・制約・スコープ)、実装設計、Human-owned decisionの一覧である。出力言語はsourceの言語に合わせる。

repository rootは `git rev-parse --show-toplevel` で決める。Git repositoryでなければ現在のディレクトリを使う。SubAgentの作業ディレクトリが親と同じとは限らないので、パスはrepository rootからの絶対パスで渡す。

sourceの形ごとに、材料を次のように取る。

- **spec mode** (`.mjun/specs/<slug>`): `spec.md` がcontract、`design.md` と `skeleton.patch` (ACのテストと骨組み) が実装設計、`design.md` の `## Decisions` のうち `Owner: human` のdecisionの見出しがHuman-owned decisionの一覧になる。あわせて `zsh <skill-dir>/../mjun-implement/scripts/check_spec_format.sh <spec-dir>` を実行し、出力の各行を形式の指摘としてPhase 3へ回す
- **Issue番号**: 取り込み済みのIssueは作業中のLocal specが正しいので、`spec.md` に `Source: #N` を持つ `status: active` のspecを探し、見つかればspec modeで扱う (複数あれば一覧から選んでもらう。`status: done` のspecは作業を終えた使い捨ての文書なので探さない)。無ければ **issue mode** とし、`gh issue view N --json title,body,comments` で読む。投影された判断シートとAcceptance Criteriaは、本文の区切り行 `<!-- projected-spec -->` より下か、先頭行が区切り行のコメント (投影コメント。作成者が他人のIssueへの投影) にある。どちらかがあれば、判断シートの目的・やること・やらないこと・動作の例とACをcontract、「agentが決めたこと」を実装設計、「人間が決めたこと」の見出しをHuman-owned decisionの一覧にする。どちらも無ければ、本文の要求・制約・スコープの記述をcontract、実装方針の記述を実装設計にし、Human-owned decisionの一覧は無い
- **PR番号**: `gh pr view N --json body` の `Closes #N` / `Fixes #N` / `Resolves #N` からIssue番号を取り出し、Issue番号として解決する (複数あれば一覧から選んでもらう)。無ければレビュー対象のspecを特定できないと報告して中止する。PRのコード差分は読まない
- **doc mode** (`.mjun/specs/` 外のMarkdown): 要求・制約・スコープの記述がcontract、実装方針の記述が実装設計になる
- **conversation mode** (source未指定): 会話中の設計・計画を、contractと実装設計に分けて書き起こす。素材が無ければ中止する

`gh` が失敗したら中止してエラーを報告する。

### Phase 2: reviewerによるレビュー

[templates/reviewer-prompt.md](templates/reviewer-prompt.md) にPhase 1の材料を合成し、fresh contextのSubAgentを1体起動する。reviewerには読み取り (Read / Glob / Grep) だけを許可する。

`## Findings` のうち、テンプレートの全フィールドを持つものだけを扱う。親は、各指摘の根拠の `file:line` をReadし、引用がその行に実在する指摘を確定指摘にする。実在しない行や引用を根拠にした指摘は、呼び出し元の修正を誤らせるので捨てる。

引用が実在する指摘は、書き手の意図や見た目の確からしさを理由に捨てない。承認前のspec reviewでは親が書き手と同じcontextを持つので、親の判断で捨てるとfresh contextでレビューする意味がなくなる。

### Phase 3: 出力

結果をチャットへ出力し、ファイルには保存しない。確定指摘は、形式の指摘を先に、次にコードの指摘を並べる。捨てた指摘は出力しない。

応答の最後に、次の構造化ブロックを1つだけ出力する。呼び出し元skillは合否を `- VERDICT:` で、修正対象を `FINDINGS` で、人間への再確認が必要なdecisionを `HUMAN_DECISION_CONFLICTS` で読み取る。パースできるように、見出しと値の語彙は変えず、補足は各フィールドの中に書く。ユーザーから直接呼ばれたときは、ブロックの後に何も書かない。

```
## Spec Review
- SOURCE: <mode と対象 (パス、Issue番号、PR番号)。conversation modeでは「会話中の設計」>
- VERDICT: PASS | NEEDS_FIXES
- FINDINGS:
  1. [形式] <scriptの出力の1行 (<file>:<line>: <内容>)>
  2. [コード] <contract | 実装設計> の <セクション名> — 引用: "<該当箇所>" — 問題: <何が問題か> — 根拠: `<file:line>` "<その行の引用>" — 満たすべき状態: <修正方針ではなく、満たすべき状態>
- HUMAN_DECISION_CONFLICTS: <decisionの見出しと、食い違うコードの事実。無ければ none>
- SUMMARY: <1文の要約>
```

FINDINGSが0件のときだけPASSとする。HUMAN_DECISION_CONFLICTSに挙げた食い違いはFINDINGSにも含める。見られなかった範囲はSUMMARYに書く (spec mode以外で形式を確かめていないこと、Git repositoryでないためにコードと照らし合わせられなかったこと)。PASSを「問題が無い」と読み違えないようにするためである。

呼び出し元のskillから呼ばれたときは、ブロックを出力した同じ応答の中で、続けて呼び出し元の手順の次の作業 (tool呼び出し) へ進む。ブロックは呼び出し元への返り値で、ユーザーへの最終回答ではないからである。ブロックを出して応答を終えると、呼び出し元の手順が途中で止まる。
