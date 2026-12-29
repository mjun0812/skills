# mjun-start

[English](README.md)

開発作業の依頼を、小さな変更・バグ修正・refactoring・性能改善・新規機能のどれかに振り分け、種類に合った重さの流れで進める。作業の種類ごとに重視すべき点が違うため、すべてを同じ流れに通さず、軽い作業は速く進め、種類に固有の確かめ方が要る作業にはその確かめ方を通す。書き終えたbriefを実装するだけなら[`mjun-implement`](../mjun-implement/README_ja.md)を使う。

## 使い方

- 「これを直して」
- 「この不具合を修正して」
- 「ここを整理して」
- 「遅いので速くして」
- 「この機能を足して」

[`mjun-implement`](../mjun-implement/README_ja.md)から、前提に合わない依頼を渡されたときにも使う。

```text
/mjun-start #123
/mjun-start ログイン時に500エラーが返るのを直して
```

## 動作

- 依頼を次の5種類に振り分ける。判断に要る範囲だけコードを読み、選んだ種類と理由を1行で伝えて、確認を取らずに進む。種類の判断に迷うときだけ、理由を添えて質問する。

  | 種類        | 重視すること                                                           | 進め方                                                                                  |
  | ----------- | ---------------------------------------------------------------------- | --------------------------------------------------------------------------------------- |
  | 小さな変更  | 速さと、既存を壊さないこと                                             | このskillの中で、SubAgentを使わずに直す                                                 |
  | バグ修正    | 原因の特定、再現、再発防止                                             | briefを書き、`mjun-implement`のdoc modeへ渡す                                           |
  | refactoring | 振る舞いを変えないこと                                                 | briefを書き、`mjun-implement`のdoc modeへ渡す                                           |
  | 性能改善    | 計測で確かめること                                                     | 目標値と計測方法を決めて変更前の値を測り、briefを書いて`mjun-implement`のdoc modeへ渡す |
  | 新規機能    | 人間が決めるべきことを決め、完了条件を失敗するテストとして先に書くこと | `kind: feature`のbriefを書き、`mjun-implement`のdoc modeへ渡す                          |

- 判断を誤りやすい境界は次のとおりである。
  - 動作の誤りを直すものは、修正が1行でもバグ修正にする。再現テストを残すことが、バグ修正の品質を支えるからである。
  - 「正しい動作」が文書・コード・テストのどれでも決まっていない不具合は、仕様の判断なので新規機能にする。
  - 小さな変更は、変えるmoduleが1つで、永続化するデータの形式と既存の公開された振る舞いを変えず、人間が決めるべき分岐が残らないときだけにする。1つでも外れたら合う種類にする。永続化するデータの形式を変える変更は、規模が小さくても新規機能にする。
  - 大きな作業(完了条件が24件を超える見込みのもの、1つのmoduleに収まらないrefactoring)も、1つのbriefに書く。`mjun-implement`は、briefを分けずに1つのbranchで実装する。範囲を誤ったときの手戻りが大きいので、briefを書いたら、人間が決める分岐が無くても、完了条件と範囲を見せて1回確かめる。
  - 複数の種類を含む依頼は、分けられるなら分けて順に進め、分けられなければ重いほうの種類で扱う。
- 依頼がIssue番号なら、`gh issue view`で取得し、closedなら中止する。`.mjun/briefs/`に`Source: #N`を持つactiveなbriefがあれば、そのbriefの作業の続きとして`mjun-implement`へ渡す。
- 実装後の操作(PRを作るか、commitで止めるかなど)は、依頼が指定していればそれを使い、指定が無いときだけ最初に1回聞く。小さな変更では「PRを作る / commitで止める」から、それ以外では`mjun-implement`の`--pr` / `--no-pr` / `--merge`から選ぶ。GitHub remoteが無ければPRの選択肢を出さない。
- 小さな変更以外では、同じ画面で、レビューを実装の中で済ませるか、別のagentと指摘がなくなるまで繰り返すか([`mjun-review-loop`](../mjun-review-loop/README_ja.md))も聞く。HerdrかRexの中では、PATHにあるagent(`codex`、`claude`、`opencode`、`agy`など)のうち、自分と違う種類が、全体で4択に収まる数だけ選択肢に並び、選んだagentを隣のpaneに起動する。それ以外のagentとmodelは、`codex:<model>`の形で自由入力から指定できる。選んだagentは`mjun-implement`の`--external-review`と一緒に渡す。直近のPRをレビューbot(CodexかcubicのGitHub App)がレビューしているrepositoryでは、PRを作った後にそのbotへ任せる選択肢も並び、`--pr-review`として渡す。依頼で指定済みのときと、`mjun-orchestrate`のworkerとして動くときは聞かず、依頼に従う。
- 小さな変更は、SubAgentを使わずに次の順で直す。
  1. 現在のcommitから専用worktreeを作る。この依頼用のcleanなlinked worktreeがbase branch以外なら再利用する。対象ファイルに未commit変更があれば先に確認する。作業後はworktreeを残し、パスとbranch名を報告する。
  2. 依頼が決めていない点は、コードと文書を根拠に決めて控える。新しい振る舞いを足すときは、直す前に公開interfaceから確かめるテストを書き、失敗することを確かめる。文言や設定値だけの変更ではテストを書かない。
  3. 依頼の範囲を直し、手順2のテストを通す。触るファイルにrepositoryの規約への既存の違反があれば、振る舞いを変えずに直せる範囲で直す。READMEなど利用者向けの文書にも書き足す。
  4. 変更に関係するlint、型チェック、テストを、repositoryの自動化(CI設定、タスクランナー、manifest)から選んで実行する。`.mjun/lint/`があれば、localのlintも加える。
  5. 新しい振る舞いを足したときは、アプリを1回動かして、依頼の例どおりに観察する。
  6. repositoryに`.mjun/`のパスが残っていないかを検査し、差分を読み直す。
  7. `git-commit`でcommitする。依頼が別のagentのレビューを求めていれば`mjun-review-loop`を呼ぶ。PRを作る場合は、続けて`github-pr-create`を呼ぶ。
  8. 決めたことを1行ずつ報告に並べる。
- 小さな変更を除くどの種類でも、依頼から集めた事実を`.mjun/briefs/<slug>.md`に書き、`mjun-implement`へ渡す。briefの`完了条件`が成功の定義、`範囲`が変更してよい範囲になる。種類ごとに集める内容は次のとおりである。briefは作業を終えた後も残り、`mjun-implement`がRun Logを追記する。
  - briefを書く前に、外れたら方針が変わる技術的な前提(APIやlibraryの挙動、既存の処理の出力、保存されたデータの形)だけを、最小の実行で確かめ、コマンドと結果をbriefの背景に書く。
  - 完了条件には、作業に固有の結果だけを書く。既存のテスト、lint、buildが通ることは、`mjun-implement`が正規の検証コマンドで毎回確かめるので書かない。
  - バグ修正: 再現手順、期待する動作とその根拠、実際の動作、原因の見当。
  - refactoring: 目的、変えない振る舞い。
  - 性能改善: 計測方法、変更前の値、目標値。目標値が依頼に無ければ、変更前の値を示して人間に聞く。
  - 新規機能: 目的、決めたこと、完了条件。briefを書く前に、設計の原則を3つ([`mjun-principles`](../mjun-principles/README_ja.md)の`redesign-from-first-principles`、`foundational-thinking`、`model-the-domain`)読み、既存の構造に継ぎ足すか、組み替えるかをbriefで決める。完了条件は1件ずつ、変更前に失敗し、実装後に通るテストで確かめる形にする。人間が決めるべき分岐が残るときだけ、完了条件の一覧と判断を見せて確かめる。選択肢の違いが見た目や操作感に出るときは、聞く前に各案を使い捨てのコードで試作し、同じ実際のデータでの出力かスクリーンショットを選択肢に添える。永続化するデータの形式を変えるときは、既存のデータの扱いが依頼で決まっていなければ、旧版が今までどおり使える案を推奨にして人間に聞く。
- 作業中に選んだ種類の前提が崩れたら、より重い種類へ自動で切り替え、切り替えたことと理由を1行で伝えて続ける。
  - 小さな変更のつもりが既存の振る舞いの誤りを直していると分かった場合は、バグ修正にする。
  - 既存の振る舞いを変える必要がある、バグの「正しい動作」が決まっていない、小さな変更の条件を外れる、`mjun-implement`がcontractと現実の矛盾やbriefの不足で止まった場合は、新規機能にする。
- 結果の報告には、選んだ種類と理由、種類を切り替えた場合はその経緯、成果(PRのURLやcommit)、briefのパスを含める。

## 依存

- Skill: [`mjun-implement`](../mjun-implement/README_ja.md)、[`mjun-review-loop`](../mjun-review-loop/README_ja.md)、[`git-commit`](../../git/git-commit/README_ja.md)、[`github-pr-create`](../../github/github-pr-create/README_ja.md)
- `mjun-implement`の`templates/kind-*.md`、`scripts/run_checks.sh`、`scripts/check_internal_ids.sh`と、[`mjun-rule-lint`](../mjun-rule-lint/README_ja.md)の`scripts/run_local_lint.sh`、`mjun-principles`の`principles/`を相対パスで読むため、`mjun-implement`、`mjun-rule-lint`、`mjun-principles`も一緒にinstallする必要がある
- `git`、`zsh`、`mktemp`、`gh`(Issueの取得とGitHub remoteの有無の確認)

手順の詳細は[SKILL.md](SKILL.md)を参照。
