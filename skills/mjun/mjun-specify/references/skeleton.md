# Skeleton

設計をコードで書く。Acceptance Criteriaを失敗するテストとして書き、テストが呼ぶ型・関数の署名・moduleの配置を、中身の無い骨組みとして書く。文章の設計がコードベースに合うかは、読み手が想像するしかない。骨組みとテストなら、build・型検査・テストの実行で確かめられる。テストは実装者にとって完了の定義になり、実装はテストを通す形で進むので、設計と実装がずれない。

## 作るとき

spec modeでは必ず作る。ACのテストがcontractの一部だからである。

repositoryにtest runnerが無ければ、ACをテストで書けない。repositoryの言語で標準のtest runnerを足すことを、推奨付きのHuman-owned decisionにする (SKILL.mdのPhase 2)。足すと決まったら、その設定も骨組みに含める。足さないと決まったら、specを作らずに中止する。

## 作り方

1. base branchから、branch `specify/<slug>-skeleton` のworktreeを作る。場所と `.mjun` のsymlinkは、[prototyping.md](prototyping.md) の最小実装と同じにする
2. ACのテストを、呼び出す側から書く。ACごとに、利用者や呼び出し元がする操作 (CLIの実行、公開関数の呼び出し、endpointへのrequest) を書き、観察できる結果をassertする。repositoryの既存のテストの書き方 (fixture、helper、置き場の規約) に合わせる。テストを書くと、引数、戻り値、エラー、出力の形を細部まで決めることになる。決められない点は、論点として分類し直す (SKILL.mdのPhase 3)
   - ACのテストは、新しいテストファイルにだけ置き、既存のテストファイルには足さない。mjun-implementは実装の間このファイルのハッシュを保護し、実装者がテストを書き換えて通すことを防ぐからである
   - ファイル名とテスト名は、確かめる振る舞いで付ける。spec内部の識別子 (slug、AC番号、task ID) は入れない。repositoryに残るからである
   - 1つのテストで1つのACを確かめる。ACに添える `<パス>::<テスト名>` は、そのrunnerでテストを1つだけ選んで実行するときの名前にする
3. テストが呼ぶものが無ければ、骨組みを足す。足す型と関数の形は、手順2のテストでの使い方から決める。中身は、その言語で未実装を表す標準の書き方 (例外を投げる、未実装を表すmacroを呼ぶ) にし、そのmessageかcommentに `skeleton: not implemented` を入れる。実装の後に、埋め残しをscriptで数えるためである
4. 既存のテストが通るままにする。既存の関数に足してよいのは、新しい引数、flag、型、サブコマンドのように、今の呼び方の結果を変えないものだけである。今の呼び方が新しい未実装を通るようになる変更 (既存の処理を新しい関数の呼び出しに置き換えるなど) は入れない。既存の公開interfaceの署名を変えるなら、呼び出し側も合わせる
5. repositoryのbuild、型検査、lintと、全テストを実行する。次の3つがそろうまで直す
   - build、型検査、lintが通る
   - 既存のテストが通る
   - ACのテストがすべて失敗し、その原因が骨組みの未実装かassertの不一致である。importの失敗、構文の誤り、fixtureの不足のように、テスト自体の誤りで落ちるなら、テストを直す。新しい振る舞いのテストが今のコードで通るなら、ACが変更の差分を捉えていないので、書き直す。回帰を防ぐためのACと、完了済みtaskの意味を保つACは、通ってよい

   直すには設計を変えるしかないなら、設計がコードベースに合っていないので、該当するdecisionを直す

6. `git add -A` と `git rm -r --cached -q --ignore-unmatch .mjun` の後に `git diff --cached --binary > .mjun/specs/<slug>/skeleton.patch` で保存し、worktreeとbranchを、prototyping.mdの規則どおり削除する。`.mjun` のsymlinkは、ignoreの書き方によっては `git add -A` に入るので、indexから外す

骨組みの後でdecisionやACが変わったら、patchを作り直して手順5を確かめ直す。

## spec.mdとdesign.mdへの書き方

- `spec.md` のAcceptance Criteriaには、各ACにそのテストの `<パス>::<テスト名>` を添える
- `design.md` のChange Outlineには、patchが触るパスをすべて含める
- 型と引数はpatchが正しく、文章に写すと食い違うので、spec.mdとdesign.mdには写さない

## 実装での扱い

mjun-implementが、最初のtaskの前に `git apply --3way` でworktreeへ当て、ACのテストだけが失敗することを確かめる。ACのテストのファイルは、実装の間ハッシュで保護して変えさせない。実装者は骨組みの中身を埋めて、ACのテストを通す。
