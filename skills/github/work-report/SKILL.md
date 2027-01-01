---
name: work-report
description: 指定した期間のGitHubの活動とagentとの会話から、作業報告のHTMLを作る。名前で指定されたときだけ使う。
allowed-tools: Read, Write, Bash(gh:*), Bash(python3:*), Bash(jq:*), Bash(mktemp:*)
disable-model-invocation: true
---

# Work Report

指定した期間のユーザーの作業を、1枚のHTMLの報告にする。

期間の指定が無ければ、前回の報告の期間にかかわらず、今日を含む直近7日間とする。ownerが依頼とgit remoteから1つに決まらなければ、ユーザーに聞く。

## 集計

```bash
work_dir="$(mktemp -d)"
python3 "<skill-dir>/scripts/collect_activity.py" --owner <owner> --since <YYYY-MM-DD> --until <YYYY-MM-DD> \
  [--user <login>] [--tz <IANA名>] > "$work_dir/activity.json"
python3 "<skill-dir>/scripts/collect_sessions.py" --since <YYYY-MM-DD> --until <YYYY-MM-DD> \
  [--tz <IANA名>] > "$work_dir/sessions.json"
```

`activity.json`の`state`は期間の終了時点、`current_state`と`review_pending`は実行時点の状態である。

## 報告の作成

[report.jsonの形式と集計規則](references/report.md)を読み、集計した活動と会話から`$work_dir/report.json`を作る。

## 描画

```bash
python3 "<skill-dir>/scripts/render_report.py" "$work_dir/report.json" --out "$work_dir/work-report-<since>-<until>.html"
```

HTMLを公開できるtoolがあれば、新しいページとして公開する。最後に、HTMLの場所、主な件数、分類や除外で迷った判断だけを伝える。
