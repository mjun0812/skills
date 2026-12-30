---
name: screen-flow-canvas
description: >-
  アプリの画面UIを再現し、画面遷移をFigmaやMiro風のインタラクティブな無限キャンバスHTMLとして作成するSkill。
  ユーザーが「画面遷移をFigmaやMiroみたいなcanvasで作って」「アプリの画面遷移図をHTMLで作って」「画面を再現して矢印で繋いだグリッドを作って」のように依頼したら使うこと。
  文章主体のHTML解説(exhtml)や、画面再現を伴わない単純なMermaid図の作成には使わない。
allowed-tools: Read, Write, Edit, Glob, Grep, Bash(python3:*), Bash(date:*), Bash(open:*), Bash(ls:*)
---

# screen-flow-canvas

対象アプリの実際の画面UIと画面遷移を、パン・ズーム・ノード移動・自動矢印ルーティングを備えた1枚の自己完結HTML(ビルド不要)にまとめる。キャンバスの見た目と矢印・ラベル衝突回避エンジンは同梱のtemplateで固定し、agentは画面の再現と遷移データだけを書く。

## 手順

1. **アプリの画面と遷移を調査する**: ルーター、View/Component、モーダル・シート、拡張機能、既存スクリーンショットなどを読み、画面一覧・状態分岐・遷移トリガーを洗い出す。
2. **ゾーンと座標グリッドを設計する**: 画面を役割ごとのゾーン(例: エントリー、メイン画面、シート/モーダル)へ分け、重ならない座標に並べる。
   - ゾーン間の縦余白は`120px`以上取り、上下を結ぶ矢印ラベルが収まるレーンを確保する
   - 同一行の画面同士は横間隔`60〜70px`を空ける
   - 各ゾーンの`.section-box`は配下の全ノードを余裕を持って囲むサイズとし(`top`上部にラベル分`34px`出るため)、ノードの`top`はセクションの`top + 45〜55px`程度に設定する
3. **テンプレートからHTMLを作成する**: `assets/template.html`をコピーしてプレースホルダーを埋める。保存先は指定がなければ`/tmp/YYYY-MM-DD-<app-slug>-screen-flow.html`とする。
4. **検証scriptが`ok`を返すまで修正する** (`<skill-dir>`はこの`SKILL.md`があるディレクトリ)。通していないファイルは成果物として報告しない:

   ```bash
   python3 "<skill-dir>/scripts/check_canvas.py" <file.html>
   ```

5. 作成したHTMLをユーザーに開いて見せる(環境ルールがあればそれに従い、無ければmacOSでは`open <file.html>`)。収録した画面構成・操作方法・保存先だけを簡潔に報告する。

## テンプレート

`assets/template.html`のプレースホルダー:

| プレースホルダー   | 内容                                                                                                                                                                |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `{{TITLE}}`        | `<title>` (例: `AppName — 画面遷移キャンバス`)                                                                                                                      |
| `{{BRAND_ICON}}`   | 左上ブランドバッジ内のアイコン文字またはインラインSVG                                                                                                               |
| `{{BRAND_NAME}}`   | 左上タイトル(例: `AppName 画面遷移`)                                                                                                                                |
| `{{FLOW_BUTTONS}}` | 上部バーのフロー絞り込みボタン群。先頭に`<button class="hud-btn active" data-flow="all">すべて</button>`を必ず含める                                                |
| `{{LEGEND_ITEMS}}` | 下部凡例の`<span class="leg-item"><span class="leg-line" style="background:..."></span>意味</span>`の並び                                                           |
| `{{APP_STYLES}}`   | 対象アプリの画面UIを再現するためのCSS (ウィンドウ、カード、フォーム、モバイル枠など)                                                                                |
| `{{SECTIONS}}`     | セクション枠`<div class="section-box" data-zone="<id>" style="left:...;top:...;width:...;height:...;--zone-color:#...;"><div class="section-label">...</div></div>` |
| `{{NODES}}`        | 各画面アートボード`<div class="node" id="node-<id>" data-id="<id>" data-zone="<zone>" style="left:...;top:...;width:...;">`                                         |
| `{{DATA_JSON}}`    | `screens` / `edges` / `zones`を持つJSON                                                                                                                             |
| `{{APP_SCRIPT}}`   | 画面内タブ切替やステップ切替などの任意JS (不要なら空コメントのみ)                                                                                                   |

### 書き換え禁止

- 先頭行`<!-- screen-flow-canvas template v1 -->`
- `<!-- screen-flow-canvas:core-style -->` 〜 `<!-- /screen-flow-canvas:core-style -->`
- `<!-- screen-flow-canvas:core-runtime -->` 〜 `<!-- /screen-flow-canvas:core-runtime -->`
- 外部CDNや外部画像(`http://`, `https://`)の読み込み(完全オフラインで開ける自己完結HTMLにする)

### ノードHTMLの書き方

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

- `node-badge`の色バリエーション: デフォルト(青)、`entry`(緑)、`sheet`(オレンジ)、`aux`(紫)
- 画面内のボタンやメニュー項目に`data-jump="<target-id>"`を付けると、クリックで遷移先画面へズーム移動する
- 画面内のタブ切替・選択トグルなど、クリックしてもノード選択と干渉させたくない要素には`data-interactive`を付け、高さが変わる操作の後に`window.ScreenFlowCanvas.renderEdges()`を呼ぶ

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

- `edges[].color`は`blue` / `green` / `orange` / `purple` / `slate`の5色から選ぶ
- 矢印のポート分散・同一行の長距離アーチ・ラベル衝突回避・ミニマップ・全体フィットは`core-runtime`が自動処理する
