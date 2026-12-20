# 型で不正な状態を表せなくする (`type-system-discipline.md`)

ありえない状態・primitiveの取り違え・未処理のvariantを、実行時handlerではなく型checkerで防ぐ。

## 基準

- 意味の違う値は同じprimitiveでも別の型にし、生成時に1回だけ検証して以後は型を信じる
- 外部データ(API応答・JSON・CLI引数・設定・環境変数・DB行)は境界でparseし、型付きmodelへ変換する([境界に検証を集める](boundary-discipline.md))
- variantは網羅的に扱い、未処理が型checkerで見つかる書き方にする
- API schema・DB migration・生成元定義など権威ある定義があれば型はそこから導き、手で二重定義しない

## 例外

repositoryの言語や規約が型を使わない場合は、その規約に従う。
