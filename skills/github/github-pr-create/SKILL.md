---
name: github-pr-create
description: 現在のbranchからPull Requestを作成する。
allowed-tools: Read, Write, AskUserQuestion, Skill(git-commit), Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(head:*), Bash(tail:*), Bash(mktemp:*)
---

# Create Pull Request

現在のbranchをpushし、Pull Requestを作る。

## Arguments

- `language`: タイトルと本文の言語 (`ja`か`en`)。省略時はrepositoryのPR templateの言語、templateが無ければ会話の言語
- `spec`: 解決するIssueの番号
- `--draft`: draftで作る
- `--dry-run`: pushもPR作成もせず、タイトル・本文・base・headを示す

## 準備

1. 現在のbranchのPRがすでにあれば、commitもpushもせず、URLと状態を示して終える。default branchにいれば、commitやpushの前に作業用のbranchを作って切り替える。
2. 未commitの変更は、Skill toolで`git-commit`を呼び、`language`を渡してcommitする。
3. baseは指定されたbranchか、指定がなければdefault branchにする。ほかのopen PRに積まれていれば、そのPRのhead branchを使う。tracking branch (`@{upstream}`)はpush先判定にだけ使い、baseにしない。
4. `git fetch origin <base-branch>`を実行し、以降のcommit一覧とdiffの比較基準を`origin/<base-branch>..HEAD`とする。
5. pushに履歴の書き換えが要るときは、ユーザーに確認してから行う。

## タイトルとメタデータ

- タイトルはConventional Commits形式にし、commitの文を流用せず、利用者から見た結果を書く (例: `fix: セッション切れの後に再ログインできない問題を修正`)。
- 関連Issueは、open issueの本文まで読んで探す。
- assigneeは`@me`にし、labelは既存のものから合うものを付ける。

## 本文

repositoryにPR templateがあれば、その見出しと順序を保ち、該当しない欄には「N/A」か「該当なし」と書く。無ければ本文の言語に合わせて[日本語のテンプレート](references/pr_template_ja.md)か[英語のテンプレート](references/pr_template.md)を読み、該当する節だけを順に置く。

- ファイル構成、状態遷移、複数の関数にまたがる処理の流れが変わるときや画像を添付するときは、[図と画像の規則](references/visuals.md)を読む。
- 既存の関数・設定・コマンドの挙動を変えたときは、diffの外の呼び出し元を読み、壊れるものがあれば書く。
- repositoryのCI設定を確認し、CIが実行するコマンド(テスト・lint・format・型チェック・build)の結果は手元で実行済みでも検証欄へ書かない。
- 変更したファイルや、コードを読めば分かる変更点を列挙しない。
- public repositoryのPRには、private repositoryの情報 (名前、番号、URL、固有の名称) を書かない。

## PR作成と報告

本文をMarkdownファイルへ書き出し、`gh pr create --body-file <file> --base <base-branch> --assignee @me` (label・添付画像・`--draft`指定があればそれぞれ`--label`・`--attach`・`--draft`を添える)でPRを作成する。

最後の発話に、PRのURL、`base → head`とそのbaseを選んだ理由、関連Issue、変更の規模を書く。
