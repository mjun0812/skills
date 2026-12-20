# ドメインを構造で表す (`model-the-domain.md`)

散らばった条件分岐で表しているドメインの規則を、不正な状態を表せないデータ構造へ置き換える。

## 手段

- 散らばったboolean・段階・ライフサイクルのcheck → state machine
- 緩い引数や複数箇所で繰り返す形の前提 → 型付きのmodel
- ファイルをまたぐ分岐 → map・registry・lookup table・判別できるunion型
- その場しのぎの状態書き換え → reducer・command / event
- 読まれ方に合わないデータ構造 → index・queue・正規化したcollection
- 処理の順(読む・検証・変換・保存)で分けたmodule → ドメイン知識ごとのmodule

## 例外

今の形が明快で局所的であり、増える見込みが無いとき。分岐や重複を減らさない抽象は足さない。
