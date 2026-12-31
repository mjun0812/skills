---
name: flowhtml
description: アプリの画面を再現し、画面遷移を矢印でつないだHTMLのキャンバスを作る。
allowed-tools: Read, Write, Edit, Glob, Grep, Bash(python3:*), Bash(date:*), Bash(open:*), Bash(ls:*)
---

# flowhtml

アプリで実際に開ける画面 (確認のダイアログやモーダルも含む) と遷移を調べ、`assets/template.html`をコピーしてプレースホルダーを埋める。画面が無ければ、作らずにそう伝える。

- 保存先は、指定がなければ`/tmp/YYYY-MM-DD-<app-slug>-screen-flow.html`にする。
- `{{TITLE}}`は`<アプリ名> — 画面遷移キャンバス`にする。
- 矢印とラベルが隠れないように、横に並ぶ画面の間は150px以上、上下に並ぶゾーンの間は120px以上空ける。ゾーンの枠は、`node-header`の高さ (約30px) も含めて画面を囲む。
- 上部のボタンで絞り込めるように、`screens`と`edges`の両方に`flows`を書く。
- 画面内の遷移ボタンやメニューには`data-jump="<遷移先の画面ID>"`を付ける。

次の検証scriptが`ok`を返すまで直す。

```bash
python3 "<このskillのdir>/scripts/check_flowhtml.py" <file.html>
```

HTMLを開いて見せ、保存先、画面の構成、キャンバスの操作方法だけを1〜2文ずつで報告する。検証の結果や、調べた経緯は書かない。
