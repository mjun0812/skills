---
name: wezterm-control
description: WezTermのpane・tab・windowを操作し、表示の読み取りやコマンド実行を行うSkill。「WezTermのpaneを分割して」のように操作先を明示された場合や、AGENTS.mdやCLAUDE.mdが省略時の操作先にWezTermを指定した場合に使う。ほかの端末、操作先が不明な依頼、設定変更には使わない。
allowed-tools: Bash(wezterm:*), Bash(sleep:*)
---

# wezterm-control

依頼された操作だけを、[確認済みのコマンド](references/cli_reference.md#サブコマンド一覧)で行う。

## 手順

0. `wezterm cli list --format json` を実行し、失敗する場合 (`wezterm` コマンドが無い、weztermが起動していない、mux serverに接続できない) は操作を続けず、その旨をユーザーに報告して終了する。あわせて `$WEZTERM_PANE` の有無を確認する。未設定なら自分はwezterm管理外で動いており、自分のpaneを基準とした相対指定は解決できないため、対象はlistの結果とユーザーへの確認だけで特定する。
1. 手順0で取得した構成から対象のIDを決める。「隣のpane」「右のpane」のような自分のpaneからの相対指定は `get-pane-direction <方向>` で解決する。それ以外はユーザーの指示 (「2番目のtab」など) とtitle、cwd、位置情報を突き合わせる。曖昧なら候補を提示して確認する。
2. `--pane-id`や`--tab-id`を必ず明示する。省略すると自分のpaneを操作してしまう。`split-pane`と`spawn`が返す新しいpane-idを保持する。
   - 削除・強制終了・push・デプロイなどの破壊的コマンドの送信や、このセッションで自分が作成していないpaneの`kill-pane`は、事前にユーザーに確認する。
3. レイアウトは`list`で、コマンド送信結果は待ってから`get-text`で確認する。
4. `split-pane`や`spawn`で移ったフォーカスは、移動の依頼がなければ`activate-pane`で開始時のpaneに戻す。操作内容、作成・操作したpane-id/tab-id、検証結果を報告する。

## Key Patterns

### paneでコマンドを実行する

`send-text` はペースト相当であり、改行を送らないとコマンドは実行されない。
また、bracketed paste modeが有効なpaneでは改行もペースト扱いになり実行されないため、必ず `--no-paste` を付けて末尾に改行を含める。

```bash
wezterm cli send-text --pane-id <ID> --no-paste $'ls -la\n'
```

### 実行結果を読み取る

`get-text` は指定しなければ現在の画面表示のみを返す。過去の出力が必要な場合は負の行番号でscrollbackを遡る。

```bash
wezterm cli get-text --pane-id <ID> --start-line -1000
```

TUIアプリやcoding agentが動くpaneはalternate screenを使うことが多く、そこから消えた行はscrollbackに残らないため、`--start-line` を増やしても回収できない。必要な出力が取れない場合は、対象paneのプログラムに結果をファイルへ書かせて、そのファイルを直接読む。

### 長時間コマンドの完了を検知する

コマンド末尾にmarkerを付けて送信し、`get-text` の出力にmarkerが現れるまで数秒間隔でpollingする。

```bash
wezterm cli send-text --pane-id <ID> --no-paste $'make build; echo __WEZTERM_DONE_$?__\n'
```

marker (`__WEZTERM_DONE_0__` など) から終了コードも判定できる。
