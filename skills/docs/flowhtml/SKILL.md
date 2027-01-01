---
name: flowhtml
description: アプリの画面を再現し、画面遷移を矢印でつないだHTMLのキャンバスを作る。
allowed-tools: Read, Write, Edit, Glob, Grep, Bash(python3:*), Bash(date:*), Bash(open:*), Bash(ls:*)
---

# flowhtml

アプリで実際に開ける画面 (確認のダイアログやモーダルも含む) と遷移を調べ、`assets/template.html`をコピーしてプレースホルダーを埋める。画面が無ければ、作らずにそう伝える。

- 保存先は、指定がなければ`/tmp/YYYY-MM-DD-<app-slug>-screen-flow.html`にする。
- 既存のHTMLを更新するときも`core-style`と`core-runtime`は変更しない。操作部品の表示は固定部分の外のCSSで調整する。
- HTMLはオフラインで開けるようにする。手元にない外部素材は、画像なら同じ寸法の代替表示、アイコンならインラインSVG、フォントならシステムフォントで再現する。
- `{{TITLE}}`は`<アプリ名> — 画面遷移キャンバス`にする。
- 横の画面間隔は150px以上とし、長いラベルには幅に加えて矢印用に40px以上空ける。上下のゾーン間は120px以上空ける。ゾーンの下端はヘッダーを含む各`.node`の下端より外に置く。
- 上部のボタンで絞り込めるように、`screens`と`edges`の両方に`flows`を書く。
- 別画面への遷移には`data-jump="<遷移先の画面ID>"`を付ける。画面内のタブはクリックで表示内容を切り替える。`button`などの標準部品以外で操作を受ける要素には`data-interactive`を付ける。

次の検証scriptが`ok`を返すまで直す。

```bash
python3 "<このskillのdir>/scripts/check_flowhtml.py" <file.html>
```

HTMLを開いて見せ、保存先、画面の構成、キャンバスの操作方法を1〜2文ずつで報告する。素材を置き換えた場合は実物との違いも添える。検証の結果や、調べた経緯は書かない。
