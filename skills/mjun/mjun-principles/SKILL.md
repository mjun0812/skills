---
name: mjun-principles
description: >-
  mjun-*のskillが共有する、コードの書き方と作業の進め方の原則と、その索引を持つSkill。
  mjun-specifyとmjun-implementの手順から読まれる。ユーザーが「mjun-principlesで」のように名前で指定したときだけ使うこと。
disable-model-invocation: true
---

# mjun-principles

mjun-*のskillが共有する原則の索引である。原則は `principles/` に1原則1ファイルで置き、ここには原則ごとに「いつ当てはまるか」だけを1行で並べる。どの原則を使うかは、作業しているagentが、その場で索引から選ぶ。

## 使い方

- 作業を始める前にこの索引を読む。当てはまる原則があれば、使う前に本体のファイルを全部読む。索引の1行だけで判断しない
- 手順が名指しする原則は、当てはまるかどうかを問わず読む
- 判断に効いた原則は、報告に、変えた選択と一緒に挙げる (例: 「`model-the-domain`: 状態の組み合わせを1つのenumで表した」)。本体を読んでいない原則は挙げない。どの原則が実際に効いたかを、後から確かめられるようにするためである
- 原則は、repositoryの規約と周りのコードが何も決めていないときの判断の基準である。規約や周りのコードと食い違えば、そちらに従う

## 索引

### 進め方

- **最小の差分にする** ([laziness-protocol.md](principles/laziness-protocol.md)): 差分の大きさを決めるとき。抽象、層、引数の受け渡しを足したくなったとき
- **先にデータの形を決める** ([foundational-thinking.md](principles/foundational-thinking.md)): logicを書く前。中心の型とデータ構造、骨組みと機能の順序、並行する処理が何を共有するかを決めるとき
- **前提から設計し直す** ([redesign-from-first-principles.md](principles/redesign-from-first-principles.md)): 新しい要求を既存の設計に組み込むとき
- **修正の前に前提を確かめる** ([attack-the-premise.md](principles/attack-the-premise.md)): 同じ前提に立つ修正が、同じ検証で2回以上失敗したとき
- **足す前に引く** ([subtract-before-you-add.md](principles/subtract-before-you-add.md)): 機能の追加、整理、書き直しの順序を決めるとき
- **読み手の負担を減らす** ([minimize-reader-load.md](principles/minimize-reader-load.md)): 辿りにくいコードを書く、整理する、レビューするとき
- **手作業の代わりにツールを作る** ([build-the-lever.md](principles/build-the-lever.md)): 一括の編集、移行、調査、確認のように、手で進めると同じ操作を繰り返す作業
- **教訓を構造で表す** ([encode-lessons-in-structure.md](principles/encode-lessons-in-structure.md)): 同じ注意を2回書いている、または同じ誤りを繰り返し直していると気づいたとき

### 設計

- **ドメインを構造で表す** ([model-the-domain.md](principles/model-the-domain.md)): 状態を持つlogicを書くとき。分岐が多いとき、同じ形の前提が複数のファイルに散らばっているとき
- **境界に検証を集める** ([boundary-discipline.md](principles/boundary-discipline.md)): 検証、エラー処理、frameworkとのつなぎを書くとき
- **型で不正な状態を表せなくする** ([type-system-discipline.md](principles/type-system-discipline.md)): 型のある言語で、型や関数の署名を設計するとき
- **何度実行しても同じ結果にする** ([make-operations-idempotent.md](principles/make-operations-idempotent.md)): 状態を変えるコマンド、途中で落ちたり再実行されたりする処理や繰り返しを設計するとき
- **呼び出し元を移してから古いAPIを消す** ([migrate-callers-then-delete-legacy-apis.md](principles/migrate-callers-then-delete-legacy-apis.md)): 古い呼び出し元が残る状態で、新しい内部APIを入れるとき
- **共有をやめてから直列化を考える** ([separate-before-serializing-shared-state.md](principles/separate-before-serializing-shared-state.md)): 並行に動く処理が、同じファイル、branch、key、objectを書き換えうるとき

### 検証

- **実物で確かめる** ([prove-it-works.md](principles/prove-it-works.md)): 作業を終えて、完了を報告する前
- **根本原因を直す** ([fix-root-causes.md](principles/fix-root-causes.md)): 不具合を調べて直すとき
- **実装ではなく振る舞いをテストする** ([test-behavior-not-implementation.md](principles/test-behavior-not-implementation.md)): テストを書く、変える、残すかを決めるとき
- **数値を説明する** ([explain-the-number.md](principles/explain-the-number.md)): 計測する前と、計測した数値を信じて報告する前

### 書き方

- **コメントは理由だけを書く** ([comments-explain-why.md](principles/comments-explain-why.md)): コメントを書く、または残すかを決めるとき
