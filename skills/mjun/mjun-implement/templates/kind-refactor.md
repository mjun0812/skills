# refactoringの観点

## 実装

- 整理対象が既存テストで覆われているか先に確認し、薄ければ今の振る舞いを固定するテストを書いて通してから整理を始める
- 公開interface(関数署名・入出力・エラーの形)と既存テストの期待値を変えない。期待値変更を要するなら振る舞いが変わっているため、変えずdebuggerかユーザーへ返す
- 小さな段階ごとに該当チェックを通す
- 整理では`principles/minimize-reader-load.md`・`principles/subtract-before-you-add.md`・`principles/migrate-callers-then-delete-legacy-apis.md`に従う

## レビュー

次に1つでも反していれば`FINDINGS`へ挙げる。

- 既存テストの期待値が変わっていない(追加テストも現行振る舞いの固定になっている)
- 公開interfaceの署名・入出力・エラーの形が変わっていない
- briefの目的が観察できる形で達成されている
