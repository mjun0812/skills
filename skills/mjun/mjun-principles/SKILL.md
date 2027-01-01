---
name: mjun-principles
description: mjun-*のskillが共有する、コードの書き方と作業の進め方の原則。名前で指定されたときだけ使う。
disable-model-invocation: true
---

# mjun-principles

作業前に索引から当てはまる原則を選び、手順で指定された原則と合わせてリンク先の全文を読む(索引の1行だけで判断しない)。repositoryの規約や周囲のコードを優先する。

仕上げに差分を関数単位で開き、各関数を先頭から読み、命名やコメントの規約と照らす。短い関数や補助関数も、1行でも変更したら全体を確認する。

適用した原則の報告事項を最終回答に含める。原則で選択を変えたら、原則の名前と変えた選択も伝える。本体を読んでいない原則は挙げない。

## 索引

| 原則                                                                                         | いつ読むか                                                                |
| -------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------- |
| [差分を依頼に絞る](principles/laziness-protocol.md)                                          | 変更の範囲や、変更後も保つ振る舞いを決めるとき                            |
| [先にデータの形を決める](principles/foundational-thinking.md)                                | 機能を追加するときにデータ構造や型を決める前                              |
| [前提から設計し直す](principles/redesign-from-first-principles.md)                           | 新しい要求を既存の設計に組み込むとき                                      |
| [修正の前に前提を確かめる](principles/attack-the-premise.md)                                 | 同じ前提で試した修正が同じ検証で2回以上失敗したとき                       |
| [足す前に引く](principles/subtract-before-you-add.md)                                        | 機能の追加や整理に取りかかるとき                                          |
| [読み手の負担を減らす](principles/minimize-reader-load.md)                                   | APIの置き換えや呼び出し経路の変更、辿りにくいコードの整理・レビューのとき |
| [手作業の代わりにツールを作る](principles/build-the-lever.md)                                | 一括編集や移行、調査で同じ操作を繰り返すとき                              |
| [誤りを構造で防ぐ](principles/encode-lessons-in-structure.md)                                | 同じ処理や注意書きが複数の箇所にあるとき                                  |
| [ドメインを構造で表す](principles/model-the-domain.md)                                       | 状態を持つlogicや分岐が多い処理、複数の条件で状態を判定するとき           |
| [境界に検証を集める](principles/boundary-discipline.md)                                      | 外部入力の検証やエラー処理を書くとき                                      |
| [型で不正な状態を表せなくする](principles/type-system-discipline.md)                         | 型や関数の引数を設計するとき                                              |
| [何度実行しても同じ結果にする](principles/make-operations-idempotent.md)                     | 状態を変える操作を再実行したり、途中から再開したりするとき                |
| [呼び出し元を移してから古いAPIを消す](principles/migrate-callers-then-delete-legacy-apis.md) | 内部APIを置き換えるとき                                                   |
| [共有をやめてから直列化を考える](principles/separate-before-serializing-shared-state.md)     | 複数の処理が同じファイルやkeyに書き込むとき                               |
| [実物で確かめる](principles/prove-it-works.md)                                               | 作業の完了を報告する前                                                    |
| [根本原因を直す](principles/fix-root-causes.md)                                              | 不具合を調べるとき、修正結果を報告するとき                                |
| [振る舞いをテストする](principles/test-behavior-not-implementation.md)                       | テストを書くときや、変更した処理の既存テストを見直すとき                  |
| [数値を説明する](principles/explain-the-number.md)                                           | 高速化に取りかかる前や、計測結果を報告するとき                            |
| [コメントの要否を決める](principles/comments-explain-why.md)                                 | 関数やテストを追加・変更したとき                                          |
