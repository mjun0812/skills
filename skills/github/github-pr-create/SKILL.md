---
name: github-pr-create
description: >-
  Pull Requestを作成するSkill。現在のbranchからpull requestを作成する。言語指定可能。
  ユーザーが「PR作って」「pull request作成して」のように依頼したら使うこと。
allowed-tools: Read, Write, Task, AskUserQuestion, Skill(git-commit), Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(head:*), Bash(tail:*), Bash(mktemp:*)
---

# Create Pull Request

現在のbranchからPull Requestを作成し、変更内容からタイトルと説明文を生成するSkill。

## Arguments

- `language`: PRタイトル・本文の言語(`ja` / `en`)。未指定ならrepositoryのPR templateの言語、templateが無ければ会話の言語
- `spec`: 解決するGitHub Issue番号(任意。`Closes`の最優先候補)
- `--draft`: draft PRとして作成する
- `--dry-run`: PRタイトル・本文・base/head branch・図画像(あれば)を提示するだけとし、push・添付アップロード・`gh pr create`は実行しない

## 手順

### 1. 事前チェック

1. **branchとcommitの準備**: 現在branchがdefault branchなら変更内容を表すbranchを`git switch -c <branch>`で作る。未commit変更があれば確認を取らずSkill toolで`git-commit`を呼び、`language`を渡してcommitする
2. **base branchの決定**
   - 会話で明示されたbase、無ければdefault branchを使う
   - `git log --oneline origin/<base>..HEAD`へ今回の作業と無関係なcommitが入るなら、HEADが直接積まれているopen PRのhead branchをbaseとする(1つへ決まらなければAskUserQuestionで確認)
   - tracking branch(`@{upstream}`)はpush先判定にだけ使い、baseにしない
   - 選定したbase・理由・`git log --oneline origin/<base>..HEAD`一覧を報告する
3. **既存PRの確認**: 現在branchのPRが既にあればURLと状態を示して中止する
4. **baseの最新化**: `git fetch origin <base-branch>`を実行し、以降の比較基準を`origin/<base-branch>`とする
5. **PR templateの確認**: repositoryにGitHub認識のPR templateがあればそのまま使う(同梱templateの見出しで補わない)。無ければ言語に応じて同梱templateを使う: [EN](references/pr_template.md) / [JA](references/pr_template_ja.md)

### 2. pushと変更内容の取得

1. 現在branchをpushする(通常push不可で履歴書き換えが要る場合のみ、ユーザー確認後に`--force-with-lease`)。`--dry-run`時はpushしない
2. `origin/<base-branch>..HEAD`のcommit一覧とdiffを取得して本文の根拠にする(同一会話で実装済みでも省略しない。lockfileやformatter一括適用はstatだけで可)
3. 既存の関数・型・データ形式・設定・コマンドの挙動を変えている場合だけ、diff外の呼び出し元を検索して読み影響範囲の根拠にする(追加のみの変更では検索しない)

### 3. タイトル・関連Issue・Labelの決定

- **タイトル**: Conventional Commits形式(descriptionは`language`、typeとscopeは訳さない)。実装手段ではなく利用者・開発者から見た結果を要約し、1 commitでもcommitメッセージをそのまま流用しない
  - GOOD: `fix: セッション切れの後に再ログインできない問題を修正`
  - BAD: `fix: refresh_tokenの失効時にsession cookieを削除`
- **関連Issue**: `spec`を最優先候補とし、次にbranch名・commit・open issueの本文(タイトルだけで判断しない)から探す。open issueが大量ならSubAgentへ委譲可
- **Label**: 既存labelから合うものを選ぶ(無ければ付与しない)

### 4. 説明文の生成

選んだtemplateを読み、先に本文の形を決める。

- **repository template**: 同梱templateは読まず、元の見出し・順序・言語を保ち各欄を埋める(該当無しは`N/A`または「該当なし」)
- **同梱template**: コメント条件に合う節だけを元の順で使う。使い方・破壊的変更・検証がすべて不要なら見出し無しの冒頭段落から始める(関連Issueの有無は判定に含めない)

記述ルール:

- **ファイル構成の差分**: diffの追加・削除・移動・改名(付随する設計記録の追加を除く)が残れば、概要の直後へ[ファイル構成の差分](references/visuals.md#ファイル構成の差分)をtree形式の`diff`ブロックで必ず入れる(対象無しなら置かない)
- **破壊的変更**: 影響範囲と必要な対応を明示し、移行が要るなら変更前後の最小例を`diff`で示す
- **動機と判断を優先**: diffから読めない動機・判断・影響を書き、同じ事実は1度だけ書く。コードから分かる変更点・実装手順・変更ファイル一覧・付随テスト更新・調査した呼び出し元を列挙しない
- **CIとの重複禁止**: repositoryのCI設定を読み、CIが実行するコマンド(テスト・lint・format・型チェック・build)の結果は手元実行済みでも検証欄へ書かない
- **事実のみ**: diff・commit・関連Issue・会話・影響検索・実検証から確認できない事実を推測で補わない(理解に必須の情報が欠けるならユーザーへ確認)
- **公開境界**: public repositoryへ投稿するとき、private(internal含む) repositoryの情報を書かない(不明ならprivate扱い)。repository名・番号・URL・branch・固有パス・固有名詞を伏せ、確認した事実だけ残す
- **図・画像**: 差分だけで構造が掴みにくい場合や検証画像がある場合は[図と画像の規則](references/visuals.md)に従う
- **投稿前確認**: 言語・根拠・重複・コメント・placeholder・公開境界を点検し、見出し一覧がtemplate規則と一致することを確かめる

### 5. PR作成と結果表示

1. 本文をMarkdownファイルへ書き出し、`gh pr create --body-file <file> --base <base-branch> --assignee @me`へlabel・`--attach`(画像あり時)・`--draft`(指定時)を付けて実行する。添付があれば[添付手順](references/visuals.md#添付と確認)に従って投稿後を確認する
2. 作成したPR URL・タイトル・`base → head`(推定時は理由)・関連Issue・assignee・label・変更概要(ファイル数・増減行数)を表示する
