# spec.md Template

人間が承認し、実装者とreviewerが従うcontract。Phase 5では、このファイルと `design.md` の `## Decisions` から判断シートを作って見せる ([approval-sheet.md](approval-sheet.md))。だから、ここには人間の判断が要る内容だけを書く。型、署名、処理の流れは `skeleton.patch` のコードとテストが持ち、文章に写さない。文章に写すと、コードと食い違ったときにどちらが正しいか分からなくなる。

frontmatterにはライフサイクル状態 (`status: active | done`) とcontract承認状態 (`approval: pending | approved`) を持つ。見出しはscriptが読むので、このtemplateの英語のまま使い、本文はsourceの言語で書く。`Source:` 行は投影先のGitHub Issueがある場合だけ書く。Dependencies、Live Checks、Open Risksは、該当が無ければ節ごと省く。Goal、Scope、Existing Data、Acceptance Criteriaは省かない。

```markdown
---
status: active
approval: pending
---

# <Title>

Source: #<N>

## Goal

<何がどう変わるか。変更前の挙動と、変える理由を含めて1〜3文>

## Scope

- Includes: <この変更が持つ振る舞いや責務>
- Excludes: <やらないこと。誤解されやすいもの、別のspecに回すもの>

## Dependencies

- spec: <slug> (<依存する成果>)

## Existing Data

なし

## Acceptance Criteria

- [ ] <操作や入力> → <観察できる結果> (`<テストファイルのパス>::<テスト名>`)

## Live Checks

- <実物のアプリで行う操作> → <期待する見え方>

## Open Risks

- <残る不確実性、このspecの前提が崩れる条件>
```

## 節の書き方

- **Scope**: `Includes:` と `Excludes:` の行を、それぞれ1つ以上書く。`Excludes:` には、作業中にagentが足したくなりそうなものを書く。人間がいない間の範囲の広がりを止める基準になる
- **Dependencies**: 進行中の他specの成果に依存するとき、`spec: <slug>` の行で書く。そのspecが `status: active` のあいだ、mjun-implementは実装を始めない
- **Existing Data**: 永続化するデータの形式 (DBのschema、保存ファイルの形式) を変えないなら、`なし` とだけ書く。変えるなら、`なし` の代わりに `- Existing: <既存のデータを読み替えるか、移行するか>`、`- On failure: <変更の途中で失敗したときに、データがどの状態で残るか>`、`- On rerun: <再実行したとき、同じ結果になるか>` の3行を書く。実装後に気付いても、データは元に戻せないからである
- **Acceptance Criteria**: 1件につき1つの振る舞いを、操作と観察できる結果で書き、それを確かめる `skeleton.patch` のテストを `<パス>::<テスト名>` で添える。テストは承認前に失敗し、実装で通る ([skeleton.md](skeleton.md))。checkboxは実装側が使わないので、常に `- [ ]` で書く
- **Live Checks**: テストでは確かめられず、実物のアプリを操作して確かめることを書く。mjun-implementのverifierが実行する。見た目や操作感の良し悪しのように人間が判定するものには `(目視)` を付け、試作で選んだ案があれば、その画像のパスを見本として添える
- **Open Risks**: 試作や最小実装で見つかった問題と、前提が崩れたらspecを見直す条件を書く
