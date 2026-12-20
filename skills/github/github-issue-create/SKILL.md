---
name: github-issue-create
description: >-
  Todo・メモ・バグ報告を、素材に含まれる主張を裏取りしてからGitHub Issueとして1件起票するSkill。
  ユーザーが「issue作って」「これIssueにしといて」「調べてからissueにして」「バグ報告を起票して」「Todoを起票して」のように依頼したら使うこと。
allowed-tools: Bash(gh:*), Bash(git log:*), Bash(git blame:*), Bash(ls:*), Bash(mktemp:*), Read, Write, Glob, Grep, WebSearch, WebFetch
---

# Create GitHub Issue

受け取った概要と会話の文脈から主張を裏取りし、種別とラベルを判定してGitHub Issueを1件起票するSkill。事実確認だけ行い、解決策は決めない。

## Arguments

- `language`: タイトルと本文の言語(`en` / `ja`。既定: `en`)

## Issue Templates

1. `.github/ISSUE_TEMPLATE/`が存在すればそちらを使う
2. 無ければ同梱テンプレートを使う: 英語([`references/ISSUE_TEMPLATE/`](references/ISSUE_TEMPLATE/)) / 日本語([`references/ISSUE_TEMPLATE_JA/`](references/ISSUE_TEMPLATE_JA/))
   - `bug_report.md` (`bug`) / `feature_request.md` (`enhancement`) / `test.md` (`test`) / `research.md` / `task.md`

## 手順

1. **前提情報の取得**: 次を取得する(`gh auth status`失敗時は中止して認証を案内)
   - repository: `gh repo view --json name,owner --jq '.owner.login + "/" + .name'`
   - 既存ラベル: `gh label list --limit 100 --json name,description --jq '.[] | "\(.name)\t\(.description // "")"'`
   - テンプレート有無: `ls .github/ISSUE_TEMPLATE/ 2>/dev/null || echo "none"`
2. **素材の確保**: 依頼にIssue内容が含まれていればそれをそのまま使い、同一会話で確認済みの事実(コード・出力・エラー・却下案)も加える(依頼と会話が矛盾すれば依頼を優先し、手順9で報告)。内容が全く無い場合だけAskUserQuestionではなく自由テキストで概要を受け取る
3. **関連Issue検索**: 要点から2〜3語で`gh issue list --search "<keywords>" --state all --limit 10 --json number,title,state,url`を実行する
   - 同じ問題のopen Issueがある → 起票せず提示し、新規作成・中止のどちらにするか確認する
   - 同じ症状のclosed Issueがある → `Related to #N`とし、手順9で解決済みの可能性を明示する
   - 関連する別問題 → `Related to #N`とする
4. **裏取り**: 素材から検証可能な主張(ファイル・関数・設定・コマンド・エラー文の存在、因果、外部仕様)を抽出し、真偽を確認して**確認済み / 推測 / 未確認**へ分類する(会話で確認済みの事実や純粋なTodoは不要)
   - repository内: Glob・Grep・Readと必要なら`git log -S` / `git blame`で調べ、`path:line`とcommit hashを控える(行番号は記録用で本文へ書かない)
   - 外部仕様: repositoryで確認できない公式仕様に限りWebSearch / WebFetchで調べ出典URLを控える(検索クエリへrepository固有のコードや識別子を含めない)
   - **上限**: ヒット箇所と呼び出し元・先1段までとし、原因深掘りや解決策比較はしない。1回で確認できなければ未確認とする。再現コマンドは素材・会話にあるものだけ実行する
5. **種別判定とテンプレート読込**: 既存動作の誤り→`bug_report`、テスト追加→`test`、機能・改善提案→`feature_request`、コードを変えない調査→`research`、それ以外・曖昧→`task`。該当テンプレートをReadし、frontmatterの`labels`をデフォルトラベルとして控える
6. **タイトルと本文の生成**:
   - **タイトル**: 要点1行。種別接頭辞は付けない
   - **本文**: テンプレートの見出しへ振り分け、情報不足のセクションはplaceholderを残さず省略する。frontmatterは除去する
   - 並列要素は1行1要素の箇条書きにする(日本語の体言止め・ですます調不可: `- S3取得を共通ライブラリへ切り出し` / 英語の命令形断片: `- Extract S3 fetch into a shared library`)
   - 確認済みの主張にはcommit hashや出典URLを添える。推測・未確認は仮説や調査事項として書き決めつけない(定型の確認状態ラベルも付けない)
   - コード参照はファイルパスと役割(関数名・設定キー・処理名)までに留め、行番号は書かない
   - **公開境界**: public repositoryへ投稿するとき、private(internal含む) repositoryの情報を書かない(公開状態不明ならprivate扱い)。repository名・番号・URL・branch・固有パス・固有名詞を伏せ、確認した事実だけ残す
   - 複数の解決策が考えられる場合は決めず「考慮・調査事項」へ未決事項として列挙する。関連Issue(`Related to #N`)も同じ節(無ければ末尾)へ置く
   - **図・diff**: 構成変更が明示されている場合は[ファイル構成の差分](references/visuals.md#ファイル構成の差分)でtree diffを入れる(未決定なら作らず調査事項にする)。図や画像が必要な場合は[図と画像の規則](references/visuals.md)に従い、裏取り済みの事実だけを描く。画像は一意な一時ディレクトリへ用意してローカル表示確認する(確認手段が無ければ添付しない)
7. **ラベル判定**: テンプレートのデフォルトラベルを起点に既存ラベル一覧から合うものを選び重複排除する(一覧に無いラベルは付けない)
8. **作成前の確認**: タイトル・本文・種別・ラベルと、裏取り内訳・参照web出典・関連Issue扱い・省略セクション・矛盾(あれば)・図画像の内容と配置を提示し、承認を得るまで作成しない。素材が乏しくタイトルすら作れない場合は不足点を質問し、回答後に手順3からやり直す
9. **作成と確認**: 本文をMarkdownファイルへ書き出し作成する(画像は[添付手順](references/visuals.md#添付と確認)に従い`--attach`を付ける)

   ```bash
   gh issue create --title "<title>" --body-file <body.md> [--label <name> ...] [--attach <image> ...]
   ```

   作成後に`gh issue view <url> --json body,url`で本文と画像URL置換・Mermaid保持を確認する。投稿結果が不明なら重複作成せず作成状況を確認して報告する

10. **結果の報告**: Issue URL・タイトル・種別・ラベルを表示する。未決事項を残した場合は実装前に仕様を詰めるよう案内する
