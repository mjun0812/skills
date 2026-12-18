# SubAgentに渡す原則

コードの書き方と作業の進め方の原則は、[mjun-principles](../../mjun-principles/SKILL.md)に1原則1ファイルで置いてある。implementerには、原則の索引を手順のファイルの末尾につなげて渡す(SKILL.mdの「受け渡しファイル」)。implementerが書くコードにどの原則が当てはまるかは作業ごとに違い、全部の本文をつなげても実装の結果は変わらなかったからである。ほかのroleには、roleごとに次の原則の本文だけをつなげて渡す。roleの仕事に関係しない原則まで読ませると、判断の材料が増えるだけで、そのroleの作業は良くならないからである。判断に効いた原則は、SubAgentが報告に挙げる。reviewerには、動作の誤りを見つけるのに使う原則だけを渡す。構造や書き方の原則を渡すと、動作に関わらない指摘が増えるからである。

| 原則                                          | reviewer | verifier | debugger |
| --------------------------------------------- | -------- | -------- | -------- |
| `redesign-from-first-principles.md`           |          |          | ○        |
| `boundary-discipline.md`                      | ○        |          |          |
| `make-operations-idempotent.md`               | ○        |          |          |
| `separate-before-serializing-shared-state.md` | ○        |          |          |
| `test-behavior-not-implementation.md`         | ○        |          |          |
| `fix-root-causes.md`                          | ○        |          | ○        |
| `attack-the-premise.md`                       |          |          | ○        |
| `prove-it-works.md`                           |          | ○        |          |
| `explain-the-number.md`                       | ○        |          |          |

`explain-the-number.md`は、種類の観点`kind-perf.md`を置いた作業でだけ渡す。計測値を扱わない作業には関係しないからである。
