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

指定期間のGitHub作業(PR・Issue・レビュー)とClaude Code・Codexの会話ログを集計し、1枚のHTML報告にする。
集計と描画はscriptが行い、agentは分類と各行の文言だけを決める。HTMLは`scripts/render_report.py`で生成し手書きしない(`<skill-dir>`はこのSKILL.mdのディレクトリ)。

## 引数

| 引数         | 既定値                                                                                    |
| ------------ | ----------------------------------------------------------------------------------------- |
| owner        | 必須。依頼かcwdのgit remoteから一意に分かればそれを使い、分からなければユーザーに確認する |
| user         | `gh`で認証中のユーザー                                                                    |
| 期間         | 週次(今日を含む直近7日間)。対応は下表に従う                                               |
| タイムゾーン | 実行環境のローカル。ユーザー指定時や夏時間地域ではIANA名(例: `Asia/Tokyo`)で渡す          |
| 対象名       | タイトル用。既定はowner名。ユーザーがプロジェクト名で呼んでいればそれを使う               |
| 前回の報告   | 任意(URLかファイル)。渡されたら重複除外に使う                                             |

| 依頼の言い方                  | 種類         | 期間                                                                            |
| ----------------------------- | ------------ | ------------------------------------------------------------------------------- |
| 指定なし                      | 週次         | 今日を含む直近7日間                                                             |
| 今日、昨日、日付1つ           | 日次         | その日                                                                          |
| 今週、先週                    | 週次         | 月曜〜日曜(今週は今日まで)                                                      |
| 今月、先月、`YYYY-MM`         | 月次         | 1日〜末日(今月は今日まで)                                                       |
| 今四半期、前四半期、`YYYY Qn` | 四半期       | 暦年四半期(1〜3月がQ1。今四半期は今日まで)                                      |
| 開始日と終了日                | 日数で決める | 指定どおり(1日=日次、7日=週次、暦月=月次、暦年四半期=四半期、それ以外=任意期間) |

週の始まりや年度区切りの指定があれば従う。日付は暗算せず`python3`で計算する(`date`の引数はOS差があるため使わない)。

## 手順

### 1. GitHub作業と会話ログを集計する

```bash
work_dir="$(mktemp -d)"
python3 "<skill-dir>/scripts/collect_activity.py" \
  --owner "<owner>" --since "<YYYY-MM-DD>" --until "<YYYY-MM-DD>" \
  [--user "<login>"] [--tz "<IANA名>"] > "$work_dir/activity.json"

python3 "<skill-dir>/scripts/collect_sessions.py" \
  --since "<YYYY-MM-DD>" --until "<YYYY-MM-DD>" [--tz "<IANA名>"] > "$work_dir/sessions.json"
```

- **activity.json** (`items`, `excluded`, `queries`, `warnings`):
  - 時刻はすべて指定タイムゾーン換算済みのため再換算しない。
  - `state`は期間終了時点、`current_state`と`review_pending`は実行時点の状態。
  - `warnings`に検索上限(1,000件)超過があれば、close検索は期間分割で再実行して合算し、それ以外はfooterと報告に書き残す。
- **sessions.json** (`sessions`, `warnings`):
  - 期間内の対話sessionのみ含まれる(subagent・非対話Codexは除外済み)。
  - session数が多い月次・四半期は、先に`jq`で`agent`・`repo`・`title`・`started_at`・`prompt_count`の一覧を見てまとめ方を決め、何をしたか分からないsessionだけ`path`のログを読む。
  - `warnings` (ユーザー発話読み取り失敗)があれば報告で伝える。

### 2. 前回の報告との重複を除く(渡された場合のみ)

前回すでに載っているmerge・close・起票のitemを除き、footerに明記する。前回から続くレビュー待ちは残す。

### 3. 分類して`report.json`を書く

[`references/report.md`](references/report.md)のスキーマで`$work_dir/report.json`を作成する。言語は会話に合わせて`lang`へ設定し、見出しやラベルもその言語で書く(以下は日本語の例)。各節の行は日付昇順にし、空の節は作らない。

#### 節の分類

| 節                   | 対象                                                                                               |
| -------------------- | -------------------------------------------------------------------------------------------------- |
| Pull Request         | userが作成・merge・closeしたPR、およびBot PRへのapprove                                            |
| Issue                | userが起票・close・担当設定などをしたIssue                                                         |
| レビュー             | 他人PRへのuserのレビュー、およびレビュー待ちPR (期間終了日が今日のときのみ。Bot PRのapproveは除く) |
| エージェントとの作業 | `sessions.json`のsession                                                                           |

GitHubの3節にはGitHubの情報だけを使い、会話ログの内容を足さない。

#### GitHubの節(groupと行)

- **group分け**:
  - Pull Request節: repoごとに`label` (repo名)と`theme`で分ける(1 repoに無関係なテーマがあれば分割)。複数repoの共通変更は1行にまとめて`links`へ並べ、`label`は「全repo共通」のようにする。Bot PR (`author_is_bot`)は最後のgroupへまとめ、1 repo 1行で更新packageとversionを`title`に並べ`state`は付けない。
  - Issue節・レビュー節: 操作種別で分ける(例: 起票(open)、Closeしたもの、担当に設定、変更を要求、レビュー待ち)。
  - 並び順: 機能追加・修正 → 複数repo共通作業 → Bot依存更新の順。
- **各行**:
  - `title`: PR・Issueのタイトルをそのまま使う(日本語ページでは和文と英数字の間に半角スペース)。複数repoを含むgroupでは先頭に`<repo名>: `を付ける。
  - `note`: タイトルで分からない背景・効果・数値、またはmergeせずcloseした理由を本文(`gh pr view` / `gh issue view --json body`)から1文で書く。タイトルで足りる行には付けない。
  - `date`: 行に対応する期間内`actions`の日付(`MM/DD`)。
  - `state`: PR・Issueは`state` (`merged` / `open` / `closed` / `draft`)、レビューには`approved` / `changes_requested`を設定する。`current_state`が異なる場合は後の状態を`note`に書いてよい。

#### エージェントとの作業

- repoごとにgroupを作り`label`に`repo`を書く(repo外は「repo外」)。1 session 1行を基本とし、月次・四半期で行が多い場合は同repo・同テーマを1行にまとめて`note`にsession数を書く。
- 各項目の設定:
  - `tag`: `Claude Code`か`Codex`
  - `title`: 発話と最後の返答からの1文要約(`title`フィールドは参考どまり)
  - `note`: 結果・決定事項(1文)
  - `links`: そのsessionで作成・更新した`github_refs`
  - `date`: `MM/DD` (複数日は`MM/DD–MM/DD`)
- 動作確認用の一時ディレクトリ単発sessionや本報告作成だけのsessionは除外し、除外件数をfooterに書く。
- 発話や返答の直接引用、secret・token・認証情報、個人情報、作業ディレクトリパスは書かない。

#### ページ全体の項目

| 項目      | 書き方                                                                                                                                                                                      |
| --------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `title`   | 日次`<対象名> 日次作業 M/D`、週次`週次作業 M/D–M/D`、月次`月次作業 YYYY-MM`、四半期`四半期作業 YYYY Qn`、任意`作業報告 M/D–M/D` (年またぎは年付き。英語は`<subject> weekly work M/D–M/D`等) |
| `heading` | `title`の期間部分を`(<user>)`に置換                                                                                                                                                         |
| `meta`    | `対象期間: YYYY-MM-DD (曜) 〜 YYYY-MM-DD (曜) / <owner> の repo とエージェントとの session`                                                                                                 |
| `stats`   | 載せた件数(0件の項目は省く。例: 「PRをmerge (うちBot 9)」「レビュー待ち」)                                                                                                                  |
| `footer`  | 集計方法(`queries`要約、読んだsessionログ、期間、タイムゾーン)、`excluded`と理由、除外session件数、前回報告との重複除外                                                                     |

### 4. 描画・公開・報告

```bash
python3 "<skill-dir>/scripts/render_report.py" "$work_dir/report.json" \
  --out "$work_dir/work-report-<since>-<until>.html"
```

1. exit codeが2ならstderrの違反を直して再実行する。
2. HTMLをWebページ公開できるtool (Artifact tool等)があれば新規ページとして公開する(前回ページは上書きしない)。無ければHTMLパスを成果物とする。
3. チャットには「URLまたはHTMLパス」「主な件数と主な作業を数行」「除外や分類で迷った判断」だけを報告し、ページの行は再掲しない。
