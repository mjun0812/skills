---
name: github-pr-create
description: >-
  Pull Requestを作成するSkill。現在のbranchからpull requestを作成する。言語指定可能。
  ユーザーが「PR作って」「pull request作成して」のように依頼したら使うこと。
allowed-tools: Read, Write, Task, AskUserQuestion, Skill(git-commit), Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(head:*), Bash(tail:*), Bash(mktemp:*)
---

# Create Pull Request

現在のbranchからpull requestを作成するSkill。PRのタイトルと説明文は、変更内容に基づいて自動生成する。

## Arguments

- `language`: PRのタイトルと説明文の言語 (例: "ja", "en")。明示が無い場合は、repositoryのPR templateの言語を使う。templateが無ければ会話の言語に従う
- `spec`: 解決するGitHub Issue番号 (任意。呼び出し元のskillから渡される)。関連Issue (`Closes`) の最優先候補として扱う
- `--draft`: draft PRとして作成する
- `--dry-run`: 生成したPRタイトル・本文・base/head branchと、図・画像があればローカル成果物と本文内の配置を提示する。push、添付のアップロード、`gh pr create` は実行しない

## 0. 事前チェック

1. **branchとcommitの準備**: 現在のbranchがdefault branchの場合は、変更内容を表すbranch名を決めて `git switch -c <branch>` で作成する。未commitの変更がある場合は、Skill toolで `git-commit` を呼んでcommitする。`language` の規則で決めたPRの言語を、`git-commit` の `language` として渡す。branch名はここで決め、commitの分け方は `git-commit` が決める。どちらもユーザーの承認を待たずに進める。ここで止まると、ユーザーは同じ変更を自分でcommitし直してから再度依頼することになるため
2. **base branchの決定**:
   - ユーザーが会話で明示したbase branchを使う。明示が無ければrepositoryのdefault branchを使う
   - `git log --oneline origin/<base>..HEAD` に今回の作業と無関係なcommitが混ざる場合は、open PRのhead branchのうちHEADが直接積み上がっているものをbaseにする。1つに決まらなければ、AskUserQuestionで候補branchを提示してユーザーに確認する
   - 決定後、選定したbaseとその理由、`git log --oneline origin/<base>..HEAD` の一覧を報告する (選定が誤っていればユーザーがここで気付ける)
   - tracking branch (`@{upstream}`) はpush先の判定にだけ使い、PRのbase branchとして扱わない。feature branchのupstreamは通常 `origin/<current-branch>` であり、baseに使うと `origin/<base>..HEAD` が空になるため
3. **既存PRの確認**: 現在のbranchのPRが既に存在する場合は、そのURLと状態を表示して中止する
4. **base branchの最新化**: `git fetch origin <base-branch>` で比較基準を最新化し、以降のcommit確認と差分取得は `origin/<base-branch>` を基準にする
5. **PR templateの確認**: repositoryにGitHubが認識する場所のPR templateがあればそれを使い、見出しと順序をそのまま使う。同梱templateにある見出しが足りなくても補わない。そのrepositoryのreviewerが何を読みたいかは、skillの既定よりrepositoryのtemplateのほうが正確に表すため。無ければ指定言語に応じて同梱のtemplateを使う:
   - English: [`references/pr_template.md`](references/pr_template.md)
   - Japanese: [`references/pr_template_ja.md`](references/pr_template_ja.md)

## 1. リモートへのpush

現在のbranchをpushする。通常のpushが失敗し、履歴書き換えが必要な場合のみ、ユーザーに確認して `--force-with-lease` を使う。`--dry-run` ではpushせず、以降の差分取得はローカルのcommitと `origin/<base-branch>` の比較で行う。

## 2. 変更内容の取得

`origin/<base-branch>..HEAD` のcommit一覧とdiffを取得し、この出力を本文の根拠にする。同じ会話で実装した場合でも省略しない。記憶から書くと、途中で捨てた変更や別branchの作業が本文に混ざり、投稿前のdiffとの照合が空振りするため。lockfileの更新やformatterの一括適用のような機械的な差分は、statだけで済ませてよい。

diffが既存の関数、型、データ形式、設定、コマンドの挙動を変えている場合は、変えたものをdiffの外から使う箇所をrepositoryから検索して読み、影響範囲の根拠にする。追加だけの変更では検索しない。挙動を変えた変更は、diffに現れない呼び出し元の挙動も変えるが、reviewerはdiffの外を見ないためである。

## 3. PRタイトル、関連Issue、Labelの生成

「2. 変更内容の取得」で得た差分とcommitを根拠に、以下を決定する。

- **タイトル**: Conventional Commitsに従い、この変更で実現・解決しようとしている目的を要約した簡潔なタイトルにする。実装の手段ではなく、利用者や開発者から見た結果を書く。commitが1つだけでも、commitメッセージを流用しない。descriptionは `language` で決めた言語で書き、typeとscopeは訳さない
  - GOOD: `fix: セッション切れの後に再ログインできない問題を修正`
  - BAD: `fix: refresh_tokenの失効時にsession cookieを削除`
- **関連Issue**: `spec` で渡されたIssue番号を解決するIssue (`Closes`) の最優先候補にする。次にbranch名、commitメッセージ、open issueの一覧から関連するIssueを探し、タイトルだけで判断せず本文を読んで問題、背景、受け入れ条件を確認する。open issueが大量にある場合は、この突き合わせをSubAgentに委譲してよい
- **Label**: repositoryの既存labelから合うものを選ぶ。合うものが無ければ付与しない

## 4. 説明文の生成

### 本文に含める情報を選ぶ

目的と背景が1〜3文に収まり、関連Issue以外に補足する内容がない小さなPRでは、playbookを読まずに「共通ルール」へ進む。使い方、原因、複数の処理の関係、測定結果などを別途説明する必要があれば、変更行数にかかわらず次の表を使う。

PRの主目的に合うplaybookを1つだけ読む。複数に当てはまるときは、利用者や開発者にとっての成果で選ぶ。たとえば高速化のために構造を変えたなら性能改善を選ぶ。文書やCIの更新など、該当するものがなければ共通ルールだけを使う。

| 主目的                       | playbook                                  |
| ---------------------------- | ----------------------------------------- |
| 新しい機能を提供する         | [機能追加](playbooks/feature.md)          |
| 意図しない挙動を直す         | [不具合修正](playbooks/bugfix.md)         |
| 挙動を保って内部構造を変える | [リファクタリング](playbooks/refactor.md) |
| 処理時間や資源消費を減らす   | [性能改善](playbooks/performance.md)      |

### 共通ルール

- repositoryのPR templateがある場合は、小さなPRでもすべての見出しと順序、元の言語を保つ。playbookの内容も既存の欄に収める。各欄の指示に従い、該当する内容がない欄には指定言語で該当なし(英語は `N/A`)と書く
- repositoryのPR templateがない場合は、同梱templateのコメントに従い、概要の見出しを省くか、どの節を置くかを決める。playbookの補足は既存の節で伝えきれないときだけ、本文の言語で見出しを追加する
- 破壊的変更は主目的にかかわらず明示し、影響を受ける利用者と必要な対応を書く。設定やコードの移行例は `diff` で示す
- diffから読み取りにくい動機、判断、影響を優先し、同じ事実は一度だけ書く。実装手順、変更ファイル、付随するテストや文書の更新、調査した呼び出し元を列挙しない
- repositoryのCI設定を読み、CIが実行するコマンド (テスト、lint、format、型チェック、build) とその結果は、手元で実行していても検証に書かない。reviewerはその結果をPRのchecksで見られるため
- diff、commit、関連Issue、会話、影響範囲の検索結果、実際の検証結果から確認できない事実を推測で補わない。本文の理解に必要な情報が不足する場合はユーザーに確認する
- public repositoryへ投稿するとき、private (internalを含む) repositoryの情報を書かない。参照先の公開状態は書く前に確認し、確認できなければprivateとして扱う。伏せるときはrepository名、Issue/PR番号、URL、branch名、参照先固有のファイルパスや固有名詞を書かず、参照先で確認した事実だけを残す
- 投稿前に、タイトルのdescriptionと本文の言語、選んだ形式と見出し、記述の根拠を確認し、重複、コメント、placeholder、公開できない情報を取り除く

### 表現の選択

条件ごとの挙動や測定値の比較には表を、順序が重要な手順には番号付きリストを使う。小さなコード変更や設定例の変更前後を示すときは `diff` コードブロックを使う。ファイルの追加・削除・移動・改名による配置の変化を示すときは、取得したdiffをもとに[ファイル構成の差分](references/visuals.md#ファイル構成の差分)をtree形式の `diff` コードブロックで示す。

複数ファイルにまたがる処理や構造を文章だけで説明しにくいとき、または検証結果を画像で示すときは、[図と画像の規則](references/visuals.md) を読み、対応する節に置く。

## 5. Pull Requestの作成

本文はMarkdownファイルへ書き出し、`--body-file` で渡す。複数行本文、引用符、バッククォート、絵文字を `--body` の引数へ直接埋め込むとエスケープが崩れるため。
`--base <base-branch>`、`--assignee @me`、決定したlabel、画像があれば画像ごとの `--attach`、`--draft` が指定されていれば `--draft` を付けて `gh pr create` を実行する。添付があれば [添付手順](references/visuals.md#添付と確認) の投稿後確認を行う。

## 6. 結果の表示

以下の情報をまとめて表示する:

- 作成したPRのURL
- タイトル
- base branch → head branch (baseを推定で決めた場合はその理由)
- 関連Issue (検出された場合)
- assignee (`@me`)
- label (自動付与された場合)
- 変更の概要 (ファイル数、追加行数、削除行数)
