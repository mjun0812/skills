---
name: mjun-specify
description: >-
  アイデア、GitHub Issue、Markdownを、実装者が追加調査なしで着手できる仕様 (失敗するAcceptance Criteriaのテストと骨組みを含む) にするSkill。
  ユーザーが「specを作って」「仕様を作成して」のように依頼したときや、mjun-startからspecの要る新規機能を渡されたときに使うこと。
allowed-tools: Task, Read, Write, Edit, Glob, Grep, AskUserQuestion, Bash(gh:*), Bash(git:*), Bash(mkdir:*), Bash(rm:*), Bash(cd:*), Bash(ls:*), Bash(cat:*), Bash(mktemp:*), Bash(open:*), Bash(zsh:*), WebSearch, WebFetch, Skill(exhtml), Skill(mjun-grilling), Skill(mjun-spec-review), Skill(mjun-start), Skill(github-issue-create), Skill(mjun-implement)
---

# mjun-specify

ゴールは、実装者(`mjun-implement` がfresh contextで起動するSubAgent)が追加調査なしで着手できるcontractを、人間の承認つきで用意することである。contractは3つでできている。失敗するAcceptance Criteriaのテストと型・署名の骨組みを持つ `skeleton.patch`、目的・範囲・ACを書いた `spec.md`、判断と変更範囲を書いた `design.md` である。

設計はコードで行い、文章は最後に書く。文章だけの設計は、コードベースに合うかを読み比べて推測するしかない。骨組みとテストなら、build・型検査・テストの実行で確かめられ、実装もそのテストを通す形で進む。人間の時間は、人間にしか決められない論点と、1画面の判断シートでの承認だけに使う。

specの実体は常に `.mjun/specs/<slug>/` のLocal specで、GitHub Issueは取り込みと投影にだけ使う。作業中にIssueを読み書きすると、承認したcontractとIssueのどちらが最新か分からなくなるためである。配置、状態、Issueとの対応は [references/source-resolution.md](references/source-resolution.md) にまとめてある。

## Arguments

- `source` (任意): GitHub Issue番号 (`#123` / `123`)、GitHub URL、`.mjun/specs/<slug>`、またはMarkdownパス。未指定なら会話内容を下書きとして新規specを作る
- `--grill` (任意): Human-firstモード。Agent-ownedを含むすべてのdecisionを人間と決める (factsの調査はAgentが行う)。未指定時はAgent-firstで、Agent-ownedはAgentが決め、Human-ownedと判断に迷うものだけを人間と決める

## 共通の前提

- 判断は `design.md` の `## Decisions` に書く。specは作業を終えると消える文書なので、後に残す理由は、`mjun-implement` がその判断を実装するcommitのメッセージに書く
- 用語集の置き場所は、[置き場所の決め方](references/glossary.md#置き場所の決め方) で決まる (repo直下の `CONTEXT.md` か `.mjun/CONTEXT.md`)。未決定のまま書く必要が出たら、Phase 3のHuman-ownedの質問とまとめて聞く
- 選択肢のある確認はAskUserQuestionで行い、使えない環境では同じ選択肢をテキストで示す
- `gh repo view` が失敗するrepositoryはGitHub remoteが無いものとして扱い、PRやIssue作成の選択肢を出さない
- 出力言語はsourceまたは依頼の言語に合わせる。ただし `spec.md` と `design.md` の見出しはscriptが読むので、templateの英語のままにする
- Skill toolで呼んだskill(mjun-grilling、mjun-spec-review)が結果のブロックを返したら、ターンを終えずに、このskillの次の手順へ進む。そのブロックはこのskillへの返り値で、ユーザーへの最終回答ではない

## Task

### Phase 0: source解決と振り分け

#### source解決

1. Issue番号またはGitHub URL → `gh auth status` で認証を確かめ (失敗なら停止して認証を案内)、`gh issue view <number> --json number,state,title,body,labels,comments,url` で取得する。`state: CLOSED` なら中止して報告する。`status: active` のspecから `Source:` 行を逆引きし、見つかればそれを対象にする。無ければ振り分けへ進む。`status: done` のspecは作業を終えた使い捨ての文書で、残っていても参照しない
2. `.mjun/specs/<slug>` のパス → 配下の全mdを読み、既存specを対象にする
3. `.mjun/specs/` 外のMarkdownパス → 内容を読み、振り分けへ進む
4. sourceなし → 会話の依頼内容を素材に振り分けへ進む。素材がまったく無いときだけ概要を自由テキストで受け取る

#### 振り分け

既存specを対象にした場合は省く。それ以外は、依頼内容とactiveなspecの一覧 (H1タイトルと `Source:` 行) を比べ、判定に要る範囲だけコードを見て、最初に当てはまるものを選ぶ。

1. **既存specの拡張**: 依頼が既存のactiveなspecの境界内の拡張、修正、または重複である。sourceなしとMarkdownなら、質問せずに依頼内容を素材としてそのspecを磨き直す。Issueは `Source:` を1つしか持てないので新規specとして取り込み、境界の重なりはPhase 2で扱う
2. **specを作らない**: mjun-startの[specを作る条件](../mjun-start/SKILL.md#specを作る条件)のどれにも当たらない。小さな変更、バグ修正、1つのtaskに収まるrefactoringと性能改善、1つのtaskに収まる新規機能がここに入る。条件ごとに、当たるかどうかを根拠付きの1行で示す。そのうえでspecを作らず、判定と依頼内容と調べた範囲 (sourceがIssueならその番号) を `mjun-start` へ渡して、このskillを終える。ユーザーがspecを作るよう頼んでいても、この判定に従う。specは、複数のtaskにまたがる作業、並行する作業、戻せない変更のための文書で、それ以外では手間に見合う効果が無いからである。`mjun-start` からspecを作る条件に当たるとして渡された依頼では、この判定を省く
3. **新規spec**: specを作る条件のどれかに当たる

### Phase 1: Local specの確保

contractを作成・更新する前に、`spec.md` のfrontmatterを `approval: pending` にする。`approved` のまま書き換えると、未承認の内容を `mjun-implement` が承認済みとして受け付けてしまう。

- **新規** (新規specになったIssue、`.mjun/specs/` 外のMarkdown、sourceなし): `.mjun/specs/<slug>/spec.md` に、frontmatter (`status: active` と `approval: pending`)、H1のタイトル、Issue由来ならH1直下の `Source: #<number>` だけを書く。本文は、骨組みとテストで設計を決めた後のPhase 4で書く。それまでは、sourceの原文 (Issueの本文とコメント、Markdown、会話の依頼) を素材にする。slugはタイトルの英語kebab-caseにする。Markdown由来は純Localとし、元ファイルは変更しない
- **実装済みの機能の拡張**: 実装済みの振る舞いを定めるのはコードとテストで、作業を終えたspecではない。既存の機能を拡張するspecも、今のコード・テスト・Issueから新しく作り、増分だけをACとそのテストにする。既存のテストが固定している振る舞いを変える要求は、期待する振る舞いを変えるのでHuman-owned decisionにする。取り込むIssueの本文の区切り行 `<!-- projected-spec -->` より下と、先頭行が区切り行のコメント (投影コメント) は、前回の投影 (実装済みの判断と完了条件) なので、ACへ写さず背景として読む
- **activeなspecの拡張**: `tasks.md` に `done` のtaskがあるactiveなspec (PR作成などの前) を拡張するときは、既存のACとそのテストの意味を変えず、増分を新しいACとテストとして足す。doneのtaskはcommit済みで、その意味を変えると完了済みの作業が誰も気づかないまま無効になるためである。意味を変えて再検証へ戻すかはHuman-owned decisionにする

### Phase 2: 調査と論点整理

目的は、骨組みとACのテストを書くのに足りない点を洗い出し、誰が決める論点かを分けることである。

- 関連コードと用語集を読み、変更箇所、呼び出し元、既存のパターンと既存のテストの書き方を押さえる。specの用語は用語集の定義に揃える。定義を変えたい場合はHuman-owned decisionにする
- 広い範囲のコードの調査や長い資料の読み込みは、SubAgentに任せて、要約と `file:line` だけを受け取る。調査の出力で会話の文脈があふれると、後のPhaseの判断の質が落ちる
- 依頼から、外から観察できる振る舞いを洗い出し、それぞれを「操作や入力 → 観察できる結果」の形にする。これがACの候補になる。この形にできない点 (結果が決まっていない、入力の範囲が決まっていない、既存の振る舞いとの関係が決まっていない) を論点にする。取り込んだIssueコメントの合意事項も反映する
- repositoryにtest runnerが無ければ、ACをテストで書けない。repositoryの言語で標準のtest runnerを足すことを、推奨付きのHuman-owned decisionにする。足さないと決まったら、specを作らずに中止し、その旨を報告する
- 対象以外のactiveなspecとの境界の重なりと依存は、[references/source-resolution.md](references/source-resolution.md) の「spec間の依存と境界」に従って扱う
- スコープ外の問題は本文に混ぜず、`spec.md` のScopeのExcludesへの記載と、別spec化の提案に回す
- ACが24件を超える見込みなら、独立したPRにできる単位への分割をHuman-owned decisionとして提案する。24件は、mjun-implementの1 taskの上限である。1本のspecが大きいと、taskをどう切っても実装が長時間になる。分割したspecどうしはDependenciesの `spec: <slug>` で結ぶ
- 依頼の解釈が複数成り立ち、どれを取るかで論点の大半が変わるなら (既存の仕組みに載せるか、別の単純な処理を足すか)、その方向だけを先にHuman-owned decisionとして決める。方向が決まる前に細部を詰めても捨てることになる
- 論点を、[references/decision-authority.md](references/decision-authority.md) の基準でAgent-owned / Human-owned / Evidence-blockedに分ける。前提が解決済みの論点 (frontier) だけを扱い、依存する論点は前提が決まってから分類し直す
- 調べた結果で、specを作る条件を判定し直す。調べないと分からない条件があるからである。どれにも当たらなくなったら (1つのtaskに収まり、他のspecと重ならず、データの形式も変えないと分かったなど)、作りかけの `.mjun/specs/<slug>/` を消し、判定と調べたことを `mjun-start` へ渡して、このskillを終える

### Phase 3: コードで設計する

論点を、文章で議論せずにコードで決める。frontierを1つ解決し終えるごとに、まとめて `design.md` の `## Decisions` ([references/design-template.md](references/design-template.md) の形式) へ記録する。判断のたびに書き込むと、その間、人間は次の質問を待つことになる。用語が確定したら用語集へ追記する (置き場所は共通の前提に従う)。

1. **Evidence-blocked**: [references/research.md](references/research.md) の一次資料の調査、または [references/prototyping.md](references/prototyping.md) の試作 (UI、状態、ロジックの実物) / 最小実装 (現行コードでの実現可能性) で証拠を集め、分類し直す。試作と最小実装は、実物を見ないと決められない論点があるときだけ作る
2. **Agent-owned**: decision-authority.mdの自己問答で決める。確信度lowは `Status: tentative` として記録し、Phase 4で解消する
3. **骨組みとACのテスト**: [references/skeleton.md](references/skeleton.md) に従って、ACのテストと、テストが呼ぶ型・署名の骨組みを一時worktreeで書き、`skeleton.patch` に保存する。テストを書くと、振る舞いと呼び出し方を細部まで決めることになり、文章では見落とす論点が見つかる。見つかった論点は分類し直し、この手順の1〜2と手順4で解決する。書く前に、`<skill-dir>/../mjun-principles/SKILL.md` の索引を読み、`model-the-domain`、`type-system-discipline`、`boundary-discipline`、`test-behavior-not-implementation` の本体を読む。ほかに当てはまる原則も読む。骨組みの型と署名は、実装者が後から変えにくいcontractになるので、設計の原則はここで当てる。判断に効いた原則は、そのdecisionのRationaleに挙げる
4. **Human-owned**: frontierのHuman-ownedの論点をすべて、論点ごとの選択肢、agentの推奨、調査結果、骨組みや試作で分かったことを付けて、`mjun-grilling` の指定decisionモードへまとめて渡す。互いに依存しない論点を1回の質問にすることで、人間の往復を減らす。答えで振る舞いや呼び出し方が変わったら、ACのテストと骨組みを直して `skeleton.patch` を作り直す

`--grill` 指定時は、手順2のAgent-ownedも手順4で人間と決める。

### Phase 4: 文書化と承認準備

骨組みとテストで決まったことを、承認のための文書にする。文書を最後に書くので、コードで確かめた内容だけを書ける。

承認を求める前に、次の5つをこの順に行う。人間への質問は4-2で終え、4-2を終えたら承認の質問まで入力が要らない旨を1行で伝える。人間がその間に席を外せるようにするためである。4-3以降で人間の判断が必要になった論点 (4-4の他のspecとの重なり、4-5の `HUMAN_DECISION_CONFLICTS` など) はその場で聞かず、承認の質問の直前にまとめて聞く。

#### 4-1. spec.mdとdesign.mdを書く

[references/spec-template.md](references/spec-template.md) の形で `spec.md` の本文を書き、[references/design-template.md](references/design-template.md) の形で `design.md` のChange Outlineを書く。Decisionsは、Phase 3で記録したものである。型、署名、処理の流れは `skeleton.patch` が持つので、文章に写さない。

#### 4-2. tentativeの解消

`## Decisions` の `Status: tentative` を、spec reviewより前に0件とする。人間の決定もレビューで確かめるためである。

1. **証拠による昇格**: 確信度の低さが証拠の不足によるなら、Evidence-blockedと同じ手段で証拠を集めて判定し直す。high / mediumになれば `Status:` 行を消し、Evidenceへ根拠を足す
2. **人間の確認**: 上がらなかったものは、論点ごとの選択肢、agentの採択案 (推奨として)、調査結果をまとめて `mjun-grilling` の指定decisionモードへ渡す。`Status:` 行を消して `Owner: human` にし、agentの採択と異なれば、決定内容と、それに依存する `spec.md`、`design.md`、`skeleton.patch` の箇所を書き直す。patchを作り直したら、skeleton.mdの手順5を確かめ直す

#### 4-3. セルフチェック

spec reviewの指摘を、機械的に見つかる欠けではなく判断の誤りに集中させるため、次を確かめて直す。

1. **AC 1件 = 1つの振る舞い = 1つのテスト**: 複数の観察 (シナリオ、バージョン、dispatch) を束ねたACとテストは分ける。メモリ使用量や処理時間のように測れる量は、閾値を持つテストにする。Live Checksへ回すのは、見た目や操作感の良し悪しと、テストからは実物を操作できないものだけである。見た目のうちテストで判定できる部分 (適用される値、状態の遷移) はACに残す
2. **振る舞い ↔ ACの対応**: GoalとScopeのIncludesにある振る舞いごとに、それを観察するACかLive Checkがあるか (対応表は会話内に持ち、specへは書かない)。件数や回数を問う振る舞いのテストは、存在ではなく件数で確かめる
3. **Evidenceの中身**: `## Decisions` のEvidence (`file:line`、引用、件数) が主張を支えるかを、読み直しか再実行で確かめる (パスと行の実在は4-4のscriptが見る)。contractとdesignと骨組みに書いた外部の固有名 (環境変数名、URL、package名、CLI option) は一次資料で綴りを確かめ、確かめられなければEvidence-blockedとしてPhase 3へ戻す。ここで誤った綴りは、実装者がそのまま写す
4. **既存データ**: 骨組みかChange Outlineが、永続化するデータの形式 (DBのschema、保存ファイルの形式) を変えるのに、`spec.md` の `## Existing Data` が `なし` になっていないか

#### 4-4. 形式の確認

`zsh <skill-dir>/../mjun-implement/scripts/check_spec_format.sh .mjun/specs/<slug>` で形式を確かめ、`spec.md`、`design.md`、`skeleton.patch` への指摘を直す (tentativeの指摘は4-2で解消しきれていないので、4-2へ戻る)。scriptは、各ACのテストが `skeleton.patch` の新しいテストファイルにあるか、`skeleton.patch` が触るパスがChange Outlineにあるかも見る。承認前のspecでは、EvidenceとChange Outlineのパスが実在するか、依存先のspecがあるか、他のactiveなspecとChange Outlineのパスが重ならないかも見る。他のspecとの重なりは、どちらが所有するかを人間が決める論点 (Human-owned) として扱う。taskへの分解は、承認後にmjun-implementが着手するときに行う。

#### 4-5. spec review

specが前提にする既存コードの事実を、書き手と別のcontextで確かめる。書き手と同じcontextでは、自分の調査の思い込みとコードの食い違いに気付けないからである。

次の両方に当たるspecでは、spec reviewを省く。小さく方針が明らかな変更では、食い違いの余地が小さく、レビューにかかる時間と承認までの待ちのほうが大きい。人間の決定は、コードの事実と矛盾していないかを確かめる価値があるので、あれば省かない。

- `design.md` のChange Outlineの項目のうち、テストの置き場を除いたものが1つ
- `Owner: human` のdecisionが無い

省かないときは、`mjun-spec-review` をSkill toolで呼び、`.mjun/specs/<slug>` を渡す。

結果ブロック `## Spec Review` の `- VERDICT:`、`FINDINGS`、`HUMAN_DECISION_CONFLICTS` を読む。構造化値が無い、または曖昧なら1回だけ再要求する。

- `PASS` → Phase 5へ進む
- `NEEDS_FIXES` → 根拠の行を読み、contractの明文とコードの事実に照らして妥当な指摘だけを、`spec.md`、`design.md`、`skeleton.patch` へ反映する。reviewerは書き手の意図を知らないため、指摘がすべて正しいとは限らない
- `HUMAN_DECISION_CONFLICTS` と、反映で新たに生じたHuman-ownedの論点 → `mjun-grilling` の指定decisionモードへまとめて渡して決め直し、`design.md` を更新する

再レビューはしない。反映の結果は判断シートに現れ、人間が承認時に確かめる。レビューを繰り返すと収束しない。

### Phase 5: 判断シートの提示と承認

人間に見せて承認を取るのは、[references/approval-sheet.md](references/approval-sheet.md) の形式で、`spec.md` と `design.md` の `## Decisions` から作る1画面の判断シートである。`spec.md` は人間の判断が要る内容だけを持つので、シートはその要約になる。`design.md` と `skeleton.patch` は、実装者とreviewerが使う記録とコードとして扱う。人間は全文を読まない前提なので、文書の正しさは4-3のセルフチェック、4-4の形式の確認、spec reviewで確かめ、人間の判断が要る内容はすべてシートに出す。シートと文書のパスを示し、「反映する / 修正して再提示 / HTMLで内容を確認する / キャンセル」で承認を取る。

- **反映する**: `approval: approved` へ更新してPhase 6へ進む。`approved` にするのはこの選択を受けたときだけで、中断、tool障害、キャンセルでは `pending` のまま残す
- **修正して再提示**: 指摘を反映し、変わった行に印を付けたシートでこのPhaseをやり直す。agentが決めたことを覆す指摘は、その決定を `Owner: human` にして書き直す
- **HTMLで内容を確認する**: [references/approval-html.md](references/approval-html.md) に従って解説HTMLを作って開き、同じ承認質問に戻る
- **キャンセル**: 以降へ進まず、Local specを削除するか `approval: pending` のまま残すかを確認する

承認の質問と同じ回に、実装をどこまで進めるかも聞く。承認の後に人間の入力を待たずに、実装まで進めるためである。

- 選択肢は「PRを作る / commitまで / base branchへmergeする / 実装は始めない」である。前の3つは、`mjun-implement` の `--pr` / `--no-pr` / `--merge` に対応する。GitHub remoteが無ければ「PRを作る」を出さない
- 使うのは「反映する」が選ばれたときの答えである。一度答えを得たら、再提示の回では聞き直さない
- `spec.md` のDependenciesにある `spec: <slug>` のspecが `status: active` なら、この質問を出さない。`mjun-implement` は、依存先の実装が終わるまで始めないからである

### Phase 6: Issueへの投影

`Source:` の無いspecで投影先Issueを作るかは、ユーザーへ質問せずに決める。作るのは、ユーザーが依頼や会話でIssueを求めたときと、複数人がIssueで作業を追っているrepositoryのときである。後者は、直近のIssueとPRに、認証ユーザーとbotを除いた作成者や担当者がいるかで見分ける。Issueは作業の経緯をほかの人が辿るための場所なので、読む相手のいないrepositoryで作っても使われないからである。どちらでもない場合とGitHub remoteが無い場合は、純LocalのままこのPhaseを終え、作らなかったことをPhase 7で伝える。Issueを作る場合は、起票を `github-issue-create` に任せる。それ以外は [references/issue-projection.md](references/issue-projection.md) に従ってIssueを作成・投影する。作成者が認証ユーザーでないIssueは、本文を書き換えず、投影コメントへ投影する。投影直前の確認でLocal specに無い内容を取り込むなら、承認していない内容になるので `approval: pending` へ戻してPhase 3へ戻る。

### Phase 7: 結果報告

- **Spec**: Local specのパス。`Source:` があればIssue番号とURLも書く。Phase 6でIssueを作らないと決めたなら、その旨と理由を1行添える
- **変更点サマリ**: 追加または変更したセクション
- **Review**: spec reviewのVERDICTと、反映した指摘の件数 (決め直したdecisionがあればその見出し)。省いた場合はその旨と、当てはまった条件
- **Decisions**: 4-2で解消したtentative (見出しと、証拠で昇格 / 人間の決定の別)。無ければ「なし」
- **次の一手**: Phase 8で実装へ進む場合は、続けて `mjun-implement` を実行することと、選ばれた届け方を1行で伝える。進まない場合は、`mjun-implement` の呼び出しを、そのままコピペできる1行の `text` コードブロックで示す(Codexでは `$mjun-implement`、Claude Codeでは `/mjun-implement`、OpenCodeでは `@mjun-implement`)。引数は `Source: #N` があれば実際のIssue番号、無ければ実際のLocal specディレクトリのパスとし、プレースホルダーを残さない。案内文はブロックの外に置く。Phase 5で質問を出さなかった場合は、その理由も添える。単一task規模の増分で `tasks.md` に `Implementation Branch:` が記録済みなら、そのbranchへ直接commitする選択肢も1行添える

### Phase 8: 実装への連結

Phase 5で実装を進めると選ばれていれば、Phase 7の報告に続けて、Skill toolで `mjun-implement <Local specのディレクトリ> <flag>` を呼ぶ。flagは、選ばれた届け方に対応する `--pr` / `--no-pr` / `--merge` である。承認の後に人間が決めることは残っていないので、確認を取らずに呼ぶ。

実装が根拠にするのは、`.mjun/specs/<slug>/` のファイルである。この会話で調べた経緯のうち、ファイルに書いていないものは実装に持ち込まない。人間が承認したのは、判断シートとファイルの内容だけだからである。

「実装は始めない」が選ばれた場合と、Phase 5で質問を出さなかった場合は、呼ばずに終える。
