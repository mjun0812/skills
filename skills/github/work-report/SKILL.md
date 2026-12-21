---
name: work-report
description: >-
  指定した期間 (日・週・月・四半期、既定は週) に、ユーザーがGitHubのowner (orgまたはuser) 配下で行ったPR・Issue・レビューの作業と、Claude Code・Codexとの会話で行った作業を集計し、repoとテーマごとに整理した1枚のHTMLの作業報告にするSkill。
  ユーザーがこのSkillを名前で指定したときだけ使うこと。
  1つのPRやIssueの説明、commit履歴の要約、チーム全体の統計には使わない。
allowed-tools: Read, Write, Bash(gh:*), Bash(python3:*), Bash(jq:*), Bash(mktemp:*)
disable-model-invocation: true
---

# Work Report

GitHubと会話ログをPython 3.11以上で集計し、分類と文言を決める。HTMLは手書きせず同梱scriptで描画する。`<skill-dir>`はこのSKILL.mdのディレクトリ。

## 引数

- ownerは必須。依頼やcwdのgit remoteから一意に決まらなければ聞く。userはghの認証ユーザー、タイトルの対象名はプロジェクト名かowner名。
- タイムゾーンはローカル。指定がある場合や夏時間のある地域ではIANA名(`Asia/Tokyo`など)を渡す。
- 前回の報告(URLかファイル)があれば重複の除外に使う。

| 依頼の言い方                  | 種類         | 期間                                                                                           |
| ----------------------------- | ------------ | ---------------------------------------------------------------------------------------------- |
| 指定なし                      | 週次         | 今日を含む直近7日間                                                                            |
| 今日、昨日、日付1つ           | 日次         | その日                                                                                         |
| 今週、先週                    | 週次         | 月曜から日曜まで。今週は今日まで                                                               |
| 今月、先月、`YYYY-MM`         | 月次         | 1日から末日まで。今月は今日まで                                                                |
| 今四半期、前四半期、`YYYY Qn` | 四半期       | 暦年の四半期 (1〜3月がQ1)。今四半期は今日まで                                                  |
| 開始日と終了日                | 日数で決める | 指定どおり。1日なら日次、7日なら週次、暦月なら月次、暦年の四半期なら四半期、それ以外は任意期間 |

週の始まりや年度の区切りをユーザーが指定したら、それに従う。
日付は`python3`で計算し、暗算しない。`date`の引数はmacOSとLinuxで異なるため使わない。

## 手順

### 1. GitHubの作業を集計する

```bash
work_dir="$(mktemp -d)"
python3 "<skill-dir>/scripts/collect_activity.py" \
  --owner "<owner>" --since "<YYYY-MM-DD>" --until "<YYYY-MM-DD>" \
  [--user "<login>"] [--tz "<IANA名>"] > "$work_dir/activity.json"
```

- `items`は期間内の操作(`actions`)があるPR・Issueと現在のレビュー待ち。`excluded`は関与したが期間内に操作のない項目。時刻は換算済み。`state`は期末、`current_state`と`review_pending`は実行時点。
- `warnings`に検索上限超過があれば、close検索は期間を分けて再集計・統合し、その他は未取得分がある旨をfooterと報告に書く。

### 2. 会話ログを集計する

```bash
python3 "<skill-dir>/scripts/collect_sessions.py" \
  --since "<YYYY-MM-DD>" --until "<YYYY-MM-DD>" [--tz "<IANA名>"] > "$work_dir/sessions.json"
```

`sessions`は期間内にユーザーが発話した会話。件数が多ければ`jq`で`agent`・`repo`・`title`・`started_at`・`prompt_count`を先に一覧にする。`prompts`と`last_reply`は抜粋なので、内容が分からない場合だけ`path`の該当箇所を読む。`warnings`にある発話を読めなかったログは報告する。

### 3. 前回の報告との重複を除く

前回の報告が渡された場合だけ行う。
前回すでに載っているmerge・close・起票のitemは今回から除き、footerに除いたことを書く。
前回から続くレビュー待ちは今回も載せる。

### 4. 分類して文言を書く

`references/report.md`の形式で`$work_dir/report.json`を書く。
ページの言語は会話の言語に合わせ、`lang`に設定する。この節の見出しやラベルの例は日本語の場合の書き方で、他の言語では同じ意味の語を使う。

| 節                   | 入れるもの                                                                                                     |
| -------------------- | -------------------------------------------------------------------------------------------------------------- |
| Pull Request         | userが作成したPR、userがmerge・closeしたPR                                                                     |
| Issue                | userが起票・close・担当設定などをしたIssue                                                                     |
| レビュー             | 他人のPRへのuserのレビューと、レビュー待ちのPR。BotのPRへのapproveは含めず、Pull Request節のBotのgroupに入れる |
| エージェントとの作業 | `sessions.json`のsession                                                                                       |

内容が無い節は作らない。
レビュー待ちは、期間の終了日が今日のときだけ載せる。
Pull Request・Issue・レビューの節はGitHubの情報だけで書き、会話の内容を足さない。

GitHubの節のgroupは次のように分ける。

- Pull Request節はrepoごとにgroupを作り、`label`にrepo名、`theme`に作業のテーマを書く。1つのrepoに無関係なテーマが並ぶならgroupを分ける
- 同じ変更を複数のrepoに入れたPRは、1つのgroupの1行にまとめ、各repoのPRを`links`に並べる。`label`は「全 repo 共通」のように範囲を表す語にする
- BotのPR (`author_is_bot`) は、Pull Request節の最後のgroupへまとめ、1つのrepoを1行で出す。`title`には更新したpackageとversionを並べ、`state`は付けない
- Issue節とレビュー節は、操作の種類でgroupを分ける (例: 起票 (open)、Close したもの、担当に設定、変更を要求、レビュー待ち)
- groupは作業の重さの順に並べる。機能追加・修正、複数repoの共通作業、Botの依存更新の順にする

GitHubの節の各行は次のように書く。

- `title`: PR・Issueのタイトルをそのまま使う。ページが日本語なら、和文と英数字の間に半角スペースを入れる。複数のrepoのitemを含むgroupでは、先頭に「<repo名>: 」を付ける
- `note`: タイトルだけでは分からない背景や効果を、本文から1文で書く。件数・時間・versionなどの数値があれば使う。タイトルで足りる行には付けない。本文は`gh pr view <number> -R <owner>/<repo> --json body`か`gh issue view`で読む
- mergeせずにcloseしたPRには、closeした理由を`note`に書く
- `date`: 期間内の`actions`のうち、行の内容に対応する日付を`MM/DD`で書く。期間内にmergeしたならmerge日、closeしたならclose日、起票と作成なら作成日、レビューならレビュー日を使う
- `state`: PRとIssueは`state`の値 (`merged`、`open`、`closed`。draftなら`draft`)、レビューの行はuserのレビュー結果 (`approved`、`changes_requested`) にする。`current_state`が`state`と違うitemは、その後の状態を`note`に書いてよい

エージェントとの作業の節は次のように書く。

- 1つのsessionを1行にする。月次や四半期で行が多くなる場合は、同じrepoで同じテーマのsessionを1行にまとめ、`note`にsession数を書く
- repoごとにgroupを作り、`label`に`repo`を書く。repoの外のsessionは「repo 外」のgroupにまとめる
- `tag`: `Claude Code`か`Codex`
- `title`: sessionで行ったことを、発話と最後の返答から1文で要約する。`title`フィールドの題名は参考にとどめる
- `note`: 結果や決めたことが分かれば1文で書く
- `links`: `github_refs`のうち、そのsessionで作成・更新したPR・Issue
- `date`: 期間内の日付。複数日にわたるなら`MM/DD–MM/DD`
- 他のsessionから動作確認のために起動された短いsession (作業ディレクトリが一時ディレクトリで発話が1件など) と、この報告を作るだけのsessionは除き、除いた件数をfooterに書く
- 発話や返答を引用せず、要約して書く。secret・token・認証情報と、メールアドレスなどの個人情報は書かない。作業ディレクトリのパスも書かない

各節の行は日付の昇順に並べる。ページ全体の項目は次のように書く。

- `title`は対象名に続けて「日次作業 M/D」「週次作業 M/D–M/D」「月次作業 YYYY-MM」「四半期作業 YYYY Qn」「作業報告 M/D–M/D」のいずれか。年をまたぐ日付には年を付ける。`heading`は期間を`(<user>)`に置き換える。
- `meta`は`対象期間: YYYY-MM-DD (曜) 〜 YYYY-MM-DD (曜) / <owner> の repo とエージェントとの session`。
- `stats`は掲載した操作別の件数とsession数。Botの内数を添え、0件は省く。
- `footer`には集計方法(`queries`の要約、読んだログ、期間、タイムゾーン)、`excluded`の項目と理由、除外したsession数、前回と重複した項目を書く。

### 5. 描画する

```bash
python3 "<skill-dir>/scripts/render_report.py" "$work_dir/report.json" \
  --out "$work_dir/work-report-<since>-<until>.html"
```

`render_report.py`の出力をそのまま成果物にする。レイアウトとフォントは固定で、描画後のHTMLは編集しない。終了コード2ならstderrに従って`report.json`を直し、再描画する。

### 6. 公開する

HTMLをWebページとして公開できるtool (Claude CodeのArtifact toolなど) があれば、描画したHTMLを新しいページとして公開する。前回の報告のページは上書きしない。
無ければHTMLのパスを成果物とする。

### 7. 報告する

- ページのURL、またはHTMLのパス
- 主な件数と主な作業を数行
- 判断したこと: 除外したitemやsessionとその理由、分類に迷ったitem

ページの行をチャットに再掲しない。
