# Task計画

contractを、implementerがtaskごとにfresh contextで着手し、単独で検証してcommitできる単位へ分け、会話内のキューにする手順。Phase 1の手順4と、実装中にtaskを作り直すとき(taskの分割・順序・依存の修正、debuggerの `RETURN_TO_TASKS`)に使う。

分解はAgent-ownedの作業なので承認は取らず、レビューも挟まない。taskの切り方の誤りは、コードの無い分解を読み比べても確かめようがなく、実装中にBLOCKEDとして現れたときに直せるからである。

## 分解規則

目的は、各taskを「1つのfresh contextの実装者がそのtaskだけを読んで実装し、親のチェックとレビューを通して1つのcommitにできる」単位にすることである。taskはmjun-implementの実装・レビュー・commitの単位になり、1つ増えるごとに、implementer、チェックの実行、reviewer、commitの固定コストが1回ずつ増える。分けたtaskをつなぐ準備のtaskが増えると、依存の連鎖も伸びる。だから、1つのcontextに収まるかぎり分けない。分けるのは、収まらないときだけである。1つの機能は1人の担当が持ち、検証できる単位でcommitを重ねる、というpstackの進め方に合わせている。

- **vertical slice**: 各taskは、DB・API・UIのようなlayer別ではなく、単独で検証・デモできるend-to-end behaviorにする。layer別に切ると、どのtaskも単独では振る舞いを示せず、検証が最後のtaskまで先送りになる
- **大きさ**: 1 taskの上限は、Acceptance Criteriaが24件である。この上限は、implementerが1つのcontextで扱える量として決めてある。上限に収まるなら、contractの範囲がいくつのmoduleにまたがっても、独立に検証できる成果が複数あっても、1 taskにする。contract全体が上限に収まれば、contract全体を1 taskにする
- **分けるとき**: 上限を超える見込みのときだけ分け、分ける数は、上限に収まる範囲で最も少なくする。切れ目は、前のtaskが単独で検証でき、そこまでをcommitしてもビルドとテストが通るところへ置く。後のtaskは前のtaskの成果の上に積む
- **順序**: 依存順に1 taskずつ完了させたとき、どの時点でもビルドと型チェックが通るようにする。実装者は自分のtaskしか見ないので、途中でビルドが通らない状態を残すと、後続taskの検証が濁る。具体的には次のとおり
  - 型・設定・配線・整形(prefactoring)は、それを使う最初のtaskに含める。準備だけのtaskは作らない。準備だけでは振る舞いを検証できず、依存の連鎖も伸びる
  - 公開interfaceのシグネチャや型を変えるtaskには、既存の呼び出し側の追従を含める
  - 共有のlayout、既定値、設定のように他taskのテストやチェックの前提を変えるtaskは、その前提に依存するtaskより先に置く
  - Blocked byのグラフにcycleを作らない。cycleが出たら切り方を見直す
- **記述**: taskのタイトル、Boundary、Done whenには、ファイルパス、関数名、コード断片を書かず、振る舞いで書く。実装が進むと腐るためである
- **Acceptance Criteria**: contractの完了条件 (briefでは `完了条件`、設計docでは本文の受け入れ基準) を、文を変えずに写し、各taskへ割り振る。contractの1件は、どれか1つのtaskにちょうど1回だけ置く。reviewerとverifierが同じ文で充足を確かめるためである。contractに無い項目は足さず、足りなければcontractの欠落として報告する
- **wide refactorの例外**: 1つの機械的変更のblast radiusがコードベース全体へ及ぶ場合だけ、vertical slice以外の分割を許す。旧形と新形を併存させる互換レイヤーや段階移行は作らない。独立に検証できる単位へ分けられなければ、変更全体を1 taskにする。既存データを守る必要があるDB変更だけは、repositoryの規約に従って安全なmigrationへ分けてよい

## Task形式

```markdown
## T-001: <単独で検証可能な振る舞いを表すタイトル>

- Status: ready
- Boundary: <責務名>
- Blocked by: none | T-NNN
- Done when: <完了時に観察できること>

### Acceptance Criteria

- [ ] <contractの完了条件の写し>
```

- Status: `ready | in-progress | blocked | done`。新規taskは `ready`。`blocked` のtaskには `Blocked reason` と `Resume when` を足す
- Boundary: contractの範囲のうち、そのtaskが実現する責務。複数なら `Boundary: <責務A>, <責務B>` とカンマで区切る
- Blocked by: 先に完了が必要なtask
- Done when: 完了時に観察できることを1行で
- Acceptance Criteria: contractの完了条件を写したcheckbox
