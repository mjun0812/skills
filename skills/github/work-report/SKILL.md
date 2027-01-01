---
name: work-report
description: 指定した期間のGitHubの活動とagentとの会話から、作業報告のHTMLを作る。名前で指定されたときだけ使う。
allowed-tools: Read, Write, Bash(gh:*), Bash(python3:*), Bash(jq:*), Bash(mktemp:*)
disable-model-invocation: true
---

# Work Report

指定した期間のユーザーの作業を、1枚のHTMLの報告にする。

期間の指定が無ければ、前回の報告の期間にかかわらず、今日を含む直近7日間とする。週は月曜始まり、四半期は暦年(1〜3月がQ1)とし、依頼で別指定があればそれに従う。日付は暗算せず`python3`で計算する。ownerが依頼とgit remoteから1つに決まらなければ、ユーザーに聞く。

## 集計

```bash
work_dir="$(mktemp -d)"
python3 "<skill-dir>/scripts/collect_activity.py" --owner <owner> --since <YYYY-MM-DD> --until <YYYY-MM-DD> \
  [--user <login>] [--tz <IANA名>] > "$work_dir/activity.json"
python3 "<skill-dir>/scripts/collect_sessions.py" --since <YYYY-MM-DD> --until <YYYY-MM-DD> \
  [--tz <IANA名>] > "$work_dir/sessions.json"
```

- `activity.json`の`state`は期間の終了時点、`current_state`と`review_pending`は実行時点の状態である。`warnings`に検索上限(1,000件)超過があれば、close検索は期間を分割して再実行し合算する。それ以外の検索上限超過は`footer`と最後の報告に残す。
- `sessions.json`の`warnings` (ユーザー発話の読み取り失敗など)があれば、最後の報告で伝える。

## 報告の作成

[report.jsonの形式と集計規則](references/report.md)を読み、集計した活動と会話から`$work_dir/report.json`を作る。`collect_activity.py`の出力にはPR・Issueの本文が含まれないため、タイトルだけで分からない背景・効果・数値やmergeせずcloseした理由は、`gh pr view`や`gh issue view --json body`で本文を確認して1文で`note`に書く(タイトルで足りる行には付けない)。

## 描画

```bash
python3 "<skill-dir>/scripts/render_report.py" "$work_dir/report.json" --out "$work_dir/work-report-<since>-<until>.html"
```

exit codeが2なら、stderrの違反内容を直して再実行する。HTMLを公開できるtoolがあれば、新しいページとして公開する。最後に、HTMLの場所、主な件数、分類や除外で迷った判断、`warnings`の内容だけを伝える。
