---
name: flowhtml
description: アプリの画面を再現し、画面遷移を矢印でつないだHTMLキャンバスを作る。文章主体の解説(exhtml)や単純なMermaid図には使わない。
allowed-tools: Read, Write, Edit, Glob, Grep, Bash(python3:*), Bash(date:*), Bash(open:*), Bash(ls:*)
---

# flowhtml

アプリで実際に開ける画面(確認のダイアログやモーダルも含む)と遷移を調べ、`assets/template.html`をコピーしてプレースホルダーを埋める。画面が無ければ、作らずにそう伝える。

## 手順と配置ルール

- 保存先は、指定がなければ`/tmp/YYYY-MM-DD-<app-slug>-screen-flow.html`にする。
- HTMLはオフラインで開けるようにする。外部CDNや外部画像(`http://`, `https://`)は読み込まず、手元にない外部素材は、画像なら同じ寸法の代替表示、アイコンならインラインSVG、フォントならシステムフォントで再現する。
- 横の画面間隔は150px以上とし、長いラベルには幅に加えて矢印用に40px以上空ける。上下のゾーン間は120px以上空ける。
- `.section-box`は`top`上部にラベル分`34px`出るため、ノードの`top`はセクションの`top + 45〜55px`程度にし、ゾーンの下端はヘッダーを含む各`.node`の下端より外に置く。
- 上部のボタンで絞り込めるように、`screens`と`edges`の両方に`flows`を書く。
- 別画面への遷移には`data-jump="<遷移先の画面ID>"`を付ける。画面内のタブはクリックで表示内容を切り替える。`button`などの標準部品以外で操作を受ける要素には`data-interactive`を付け、高さが変わる操作の後に`window.ScreenFlowCanvas.renderEdges()`を呼ぶ。
- 次の検証scriptが`ok`を返すまで直す。通していないファイルは成果物として報告しない。

```bash
python3 "<このskillのdir>/scripts/check_flowhtml.py" <file.html>
```

HTMLを開いて見せ、保存先、画面の構成、キャンバスの操作方法を1〜2文ずつで報告する。素材を置き換えた場合は実物との違いも添える。検証の結果や、調べた経緯は書かない。

## テンプレート契約

`assets/template.html`のプレースホルダー:

| プレースホルダー   | 内容                                                                                                                                                                |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `{{TITLE}}`        | `<title>` (`<アプリ名> — 画面遷移キャンバス`)                                                                                                                       |
| `{{BRAND_ICON}}`   | 左上ブランドバッジ内のアイコン文字またはインラインSVG                                                                                                               |
| `{{BRAND_NAME}}`   | 左上タイトル(例: `AppName 画面遷移`)                                                                                                                                |
| `{{FLOW_BUTTONS}}` | 上部バーのフロー絞り込みボタン群。先頭に`<button class="hud-btn active" data-flow="all">すべて</button>`を必ず含める                                                |
| `{{LEGEND_ITEMS}}` | 下部凡例の`<span class="leg-item"><span class="leg-line" style="background:..."></span>意味</span>`の並び                                                           |
| `{{APP_STYLES}}`   | 対象アプリの画面UIを再現するためのCSS (操作部品の表示調整もここで行う)                                                                                              |
| `{{SECTIONS}}`     | セクション枠`<div class="section-box" data-zone="<id>" style="left:...;top:...;width:...;height:...;--zone-color:#...;"><div class="section-label">...</div></div>` |
| `{{NODES}}`        | 各画面アートボード`<div class="node" id="node-<id>" data-id="<id>" data-zone="<zone>" style="left:...;top:...;width:...;">`                                         |
| `{{DATA_JSON}}`    | `screens` / `edges` / `zones`を持つJSON                                                                                                                             |
| `{{APP_SCRIPT}}`   | 画面内タブ切替やステップ切替などの任意JS (不要なら空コメントのみ)                                                                                                   |

書き換え禁止(既存のHTMLを更新するときも同じ):

- 先頭行`<!-- flowhtml template v1 -->`
- `<!-- flowhtml:core-style -->` 〜 `<!-- /flowhtml:core-style -->`
- `<!-- flowhtml:core-runtime -->` 〜 `<!-- /flowhtml:core-runtime -->`

### 必須DOM構造(ノード)

```html
<div
  class="node"
  id="node-home"
  data-id="home"
  data-zone="main"
  style="left:80px;top:100px;width:600px;"
>
  <div class="node-header">
    <div class="node-title-wrap">
      <span class="node-badge">Main</span>
      <span class="node-title">ホーム</span>
    </div>
    <span class="node-sub">HomeView</span>
  </div>
  <div class="artboard">
    <!-- 実画面のUIを再現。遷移トリガーには data-jump="<target-id>" を付ける -->
  </div>
</div>
```

- `node-badge`の色バリエーション: デフォルト(青)、`entry`(緑)、`sheet`(オレンジ)、`aux`(紫)。

### `{{DATA_JSON}}`のスキーマ

```json
{
  "zones": {
    "entry": { "label": "01 エントリー", "color": "#10b981" },
    "main": { "label": "02 メイン画面", "color": "#0d99ff" }
  },
  "screens": [
    {
      "id": "home",
      "title": "ホーム",
      "zone": "main",
      "file": "src/views/HomeView.tsx",
      "desc": "画面の役割を1〜2文で書く。",
      "flows": ["all", "main"]
    }
  ],
  "edges": [
    {
      "from": "home",
      "to": "detail",
      "label": "詳細を見る",
      "color": "blue",
      "dashed": false,
      "flows": ["all", "main"]
    }
  ]
}
```

- `edges[].color`は`blue` / `green` / `orange` / `purple` / `slate`の5色から選ぶ。
