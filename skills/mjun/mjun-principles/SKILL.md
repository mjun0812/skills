---
name: mjun-principles
description: >-
  mjun-*のskillが共有する、コードの書き方と作業の進め方の原則と、その索引を持つSkill。
  mjun-startとmjun-implementの手順から読まれる。ユーザーが「mjun-principlesで」のように名前で指定したときだけ使うこと。
disable-model-invocation: true
---

# mjun-principles

mjun-*のskillが共有する原則の索引。本体は`principles/`に1原則1ファイルで置く。

## 使い方

- 作業前に索引を読み、当てはまる原則は使う前に本体を全文読む(索引の1行だけで判断しない)
- 手順が名指しする原則は必ず読む
- 判断に使った原則は、変えた選択と一緒に報告へ挙げる(例: 「`model-the-domain`: 状態の組み合わせを1つのenumで表した」)。本体を読んでいない原則は挙げない
- repositoryの規約や周囲のコードと食い違う場合は、規約・周囲のコードを優先する

## 索引

### 進め方

- **最小の差分にする** ([laziness-protocol.md](principles/laziness-protocol.md)): 差分の大きさを決めるとき、抽象・層・引数の受け渡しを足したくなったとき
- **先にデータの形を決める** ([foundational-thinking.md](principles/foundational-thinking.md)): logicを書く前。中心の型・データ構造、骨組みの順序、並行処理の共有を決めるとき
- **前提から設計し直す** ([redesign-from-first-principles.md](principles/redesign-from-first-principles.md)): 新しい要求を既存の設計に組み込むとき
- **修正の前に前提を確かめる** ([attack-the-premise.md](principles/attack-the-premise.md)): 同じ前提に立つ修正が同じ検証で2回以上失敗したとき
- **足す前に引く** ([subtract-before-you-add.md](principles/subtract-before-you-add.md)): 機能の追加、整理、書き直しの順序を決めるとき
- **読み手の負担を減らす** ([minimize-reader-load.md](principles/minimize-reader-load.md)): 辿りにくいコードを書く、整理する、レビューするとき
- **手作業の代わりにツールを作る** ([build-the-lever.md](principles/build-the-lever.md)): 一括の編集、移行、調査、確認のように同じ操作を繰り返す作業
- **教訓を構造で表す** ([encode-lessons-in-structure.md](principles/encode-lessons-in-structure.md)): 同じ注意を2回書いている、または同じ誤りを繰り返し直していると気づいたとき

### 設計

- **ドメインを構造で表す** ([model-the-domain.md](principles/model-the-domain.md)): 状態を持つlogic、分岐が多い処理、同じ形の前提が複数ファイルに散らばっているとき
- **境界に検証を集める** ([boundary-discipline.md](principles/boundary-discipline.md)): 検証、エラー処理、frameworkとのつなぎを書くとき
- **型で不正な状態を表せなくする** ([type-system-discipline.md](principles/type-system-discipline.md)): 型のある言語で型や関数の署名を設計するとき
- **何度実行しても同じ結果にする** ([make-operations-idempotent.md](principles/make-operations-idempotent.md)): 状態を変えるコマンド、途中失敗・再実行が起こる処理を設計するとき
- **呼び出し元を移してから古いAPIを消す** ([migrate-callers-then-delete-legacy-apis.md](principles/migrate-callers-then-delete-legacy-apis.md)): 古い呼び出し元が残る状態で新しい内部APIを入れるとき
- **共有をやめてから直列化を考える** ([separate-before-serializing-shared-state.md](principles/separate-before-serializing-shared-state.md)): 並行処理が同じファイル・branch・key・objectを書き換えうるとき

### 検証

- **実物で確かめる** ([prove-it-works.md](principles/prove-it-works.md)): 作業を終えて完了を報告する前
- **根本原因を直す** ([fix-root-causes.md](principles/fix-root-causes.md)): 不具合を調べて直すとき
- **実装ではなく振る舞いをテストする** ([test-behavior-not-implementation.md](principles/test-behavior-not-implementation.md)): テストを書く、変える、残すかを決めるとき
- **数値を説明する** ([explain-the-number.md](principles/explain-the-number.md)): 計測する前と、計測値を報告する前

### 書き方

- **コメントは理由だけを書く** ([comments-explain-why.md](principles/comments-explain-why.md)): コメントを書く、または残すかを決めるとき
