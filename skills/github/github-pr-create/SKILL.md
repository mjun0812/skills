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
3. baseは指定されたbranchか、指定がなければdefault branchにする。ほかのopen PRに積まれていれば、そのPRのhead branchを使う。
4. pushに履歴の書き換えが要るときは、ユーザーに確認してから行う。

## タイトルとメタデータ

- タイトルはConventional Commits形式にし、commitの文を流用せず、利用者から見た結果を書く (例: `fix: セッション切れの後に再ログインできない問題を修正`)。
- 関連Issueは、open issueの本文まで読んで探す。
- assigneeは`@me`にし、labelは既存のものから合うものを付ける。

## 本文

repositoryにPR templateがあれば、その見出しと順序を保ち、該当しない欄には「N/A」か「該当なし」と書く。無ければ、次の節から該当するものだけを、見出しを付けてこの順で置く。

- `## 概要` (英語では`## Overview`): 何がなぜ変わるかを、判断の理由や制約も含めて1〜3文で書く。「使い方」「破壊的変更」「検証」のどれも置かないPRでは、概要の見出しを省き、説明の1〜3文は関連Issueより前に残す
- `## 関連Issue` (`## Related Issues`): `Closes #N`か`Related to #N`を1行ずつ書く
- `## 使い方` (`## Usage`): 概要だけでは新しい操作や設定の方法が分からないときに、最短の例を1つ示す
- `## 破壊的変更` (`## Breaking Changes`): 利用者に必要な対応を書き、移行の前後を`diff`で示す
- `## 検証` (`## Validation`): レビューの判断材料になる結果を書く。CIが実行するコマンドの結果は書かない

どちらの場合も、次に従う。

- ファイルの追加・削除・移動・改名があれば、概要の直後にtree形式の`diff`で示す。

  ```diff
   src/
   ├── legacy/
  -│   └── auth.ts
   └── auth/
  +    └── auth.ts
  ```

- 状態遷移や、複数の関数にまたがる処理の流れが変わるときは、概要の直後に図 (Mermaidか疑似コード) で示す。
- 手元の画像は`gh`の`--attach`で添付し、できなければユーザーに伝える。
- 既存の関数・設定・コマンドの挙動を変えたときは、diffの外の呼び出し元を読み、壊れるものがあれば書く。
- 変更したファイルや、コードを読めば分かる変更点を列挙しない。
- public repositoryのPRには、private repositoryの情報 (名前、番号、URL、固有の名称) を書かない。

## 報告

最後の発話に、PRのURL、`base → head`とそのbaseを選んだ理由、関連Issue、変更の規模を書く。
