# refactoring

## 広範囲の確認

複数moduleにまたがる、または変更ファイルが10を超える見込みの整理も1つのbriefにまとめる。brief作成後、目的・変えない振る舞い・範囲を人間に1回確認する。

## briefに集めること

- **目的**: 変更後に観察できる改善結果(例: 「moduleAがmoduleBをimportしない」)
- **変えない振る舞い**: 公開interface(関数署名・CLI引数と出力・API入出力・エラーの形)
- **範囲**: 触るmoduleと触らない領域
- **完了条件**: 目的が観察できること、公開interfaceが変わらないこと

実装とレビューは`mjun-implement`が[refactoringの観点](../../mjun-implement/templates/kind-refactor.md)に従って行う。
