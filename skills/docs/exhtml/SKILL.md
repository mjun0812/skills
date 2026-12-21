---
name: exhtml
description: 概念・仕組み・調査内容を1枚のHTMLで解説するSkill。「HTMLで解説して」「HTMLにまとめて」と依頼されたときや既存のexhtml成果物を更新するときに使う。Markdownでのまとめ、図やスライド単体の作成には使わない。
allowed-tools: Read, Write, Edit, Glob, Grep, Bash(python3:*), Bash(date:*), Bash(open:*), Bash(ls:*), Bash(cat:*)
---

# exhtml

原文を読まなくても理解でき、ブラウザで直接開けるHTMLを1枚作る。

## 併用推奨

文章の規範は `japanese-writing` skillに従う。インストールされていれば、Skill toolで `japanese-writing` を呼んで読み込む。
`japanese-writing` が無いときは、`japanese-tech-writing`、`cognitive-rhythm-writing`、`stop-ai-slop-jp` のうちインストールされているものを、Skill toolでそれぞれ呼んで読み込む。

## 手順

1. 会話、指定ファイル、調査結果から対象を決め、指定がなければ依頼者向けに、背景・本文・関連事項の順で構成する。
2. 新規は`assets/template.html`を`/tmp/YYYY-MM-DD-<内容を表す英語slug>.html`へコピーし、同名なら上書きしてプレースホルダーを埋める。更新時は本文・用語集・`updated`だけを書き換える。
3. 本文に合わせて用語集を作り、未使用の任意ブロックを削除する。
4. 検査scriptを実行し、`ok` になるまで修正する。検査を通していないファイルを成果物として報告しない

   ```bash
   python3 "<skill-dir>/scripts/check_exhtml.py" <file.html>
   ```

   `<skill-dir>` はこのSKILL.mdがあるディレクトリを指す

5. macOSなら `open <file.html>` で開く。
6. 「何を書いたか / 保存先 」を報告し、本文は再掲しない

## テンプレート

`exhtml:template-begin`から`exhtml:template-end`と`exhtml:runtime`は変更しない。ページ固有のstyle・scriptは追加しない。図の配置など最小限の`style`属性だけ許す。

- `{{TITLE}}`は主題を示すh1とtitle、`{{LEDE}}`はリード1〜2文、`{{SUMMARY}}`は要点の`<li>`を1〜3個。
- `{{CREATED}}`と`{{UPDATED}}`は`date +%Y-%m-%d`。新規なら同日。`{{MODEL}}`は執筆モデル名。
- `{{BODY}}`のh2・h3に英語の`id`を付ける。目次は自動生成する。
- `{{GLOSSARY}}`に`<dt id="term-<slug>">用語</dt><dd>定義</dd>`を並べる。

任意ブロックは数式があれば`exhtml:mathjax`、plaintext以外の言語付きコードがあれば`exhtml:shiki`、Mermaid図があれば`exhtml:mermaid`を残す。それ以外は開始・終了コメントごと削除する。

利用可能なUI Component(class名):

| 部品                                                         | 用途                                                                         |
| ------------------------------------------------------------ | ---------------------------------------------------------------------------- |
| `ex-card`, `ex-card-label`, `ex-grid-2`                      | 比較や前提・結果の並置。均一なカードを並べるだけの使い方はしない             |
| `ex-chip`                                                    | 並列の固有名や分類名の列挙にだけ使う。唯一角丸が許される部品                 |
| `ex-note`, `ex-note is-important`                            | 補足と、ページで最重要の注意                                                 |
| `blockquote.ex-quote`, `ex-quote-source`                     | 引用。原文と訳文を同じ文字サイズで上下に並べ、出所を末尾に置く               |
| `ex-rowlabel`                                                | 表の行見出しセル。語中の折り返しを防ぐ                                       |
| `ex-figure`, `ex-figure-frame`, `figcaption`                 | 図の外枠、表示面、図番号と説明                                               |
| `fig-node`, `fig-group`, `fig-edge`, `fig-label`, `fig-wrap` | 手描きSVGの箱、点線グループ、矢印付き線、ラベル、折り返しラベル              |
| `c1`, `c2`, `c3`, `c4`                                       | 図のカテゴリ色。`fig-node` とMermaidのnodeに付ける塗り。両テーマで切り替わる |
| `pre.ex-diff` と `span.ins` / `span.del` / `span.ctx`        | コード差分                                                                   |
| `details` / `summary`                                        | 折りたたみ                                                                   |

## 構成

- 読者が知らない語だけを本文の初出順に1〜2文で定義する。20項目を超えるなら一度しか使わない語を本文で説明するか、主題を分ける。
- 本文の初出箇所は `<a class="ex-term" href="#term-<slug>">用語</a>` で用語集へリンクする。本文からリンクしない語は用語集に置かない

## デザイン規則

- 色はtemplateのtokenだけを使う。本文の有彩色は強調(`em`)だけで、1ページに数箇所までにする。リンクは下線で示す。差分色とシンタックスハイライトは機能色として例外
- 図の中では、カテゴリや状態を表す塗りにだけ `c1` から `c4` の4色を使える。装飾には使わず、色の意味を `figcaption` に書く。線と文字は色にしない
- 角丸は `.ex-chip` だけ。他で `border-radius` を書かない
- 必要な図記号はインラインSVGで描く
- 禁止項目: 絵文字、記号文字 (チェックや星)、矢印文字、グラデーション、影、外部画像、装飾目的の色、同じ形のカードを敷き詰めるだけの構成

## 図

| 内容                                                          | 手段                        |
| ------------------------------------------------------------- | --------------------------- |
| 構成要素と関係 (ノード10個程度まで)、層構造、before/after     | 手描きSVG                   |
| 既存の形に対する小さな変更 (file tree、call tree、擬似コード) | `pre.ex-diff` の差分        |
| 直線的な手順                                                  | 番号付きの説明 (図にしない) |
| 分岐のある処理                                                | Mermaid `flowchart TD`      |
| 複数の登場人物の往復                                          | Mermaid `sequenceDiagram`   |
| テーブル間の関係                                              | Mermaid `erDiagram`         |
| 状態遷移                                                      | Mermaid `stateDiagram-v2`   |

図のノードのラベルには本文で説明済みの語だけを使い、図の中で新しい用語を出さない。
原典に重要な図がある場合は出所を明記してリンクで参照し、模倣図を作らない。

手描きSVGの規則:

- `.ex-figure` > `.ex-figure-frame` > `<svg viewBox="...">` に置き、`figcaption` を付ける
- 線幅と色を自分で指定せず、`fig-*` のclassに任せる。線と文字の色はテーマに追従する
- カテゴリを塗りで区別するときは `<rect class="fig-node c1">` のように `c1` から `c4` を付ける。`fill="#..."` や `style` 属性で色を書かない。凡例は同じclassの小さな `rect` で図の中に置くか、`figcaption` に書く
- 箱の幅はラベルから決める。半角1文字8px、全角1文字16px、左右に16pxずつの余白
- 長いラベルは `<foreignObject>` の中に `<div class="fig-wrap">` を置いて折り返す
- viewBoxは内容の外側に16pxの余白を取る
- ノードが多い場合は縦方向に並べる。矢印が交差する構成を避ける

Mermaidの規則:

- `<pre class="mermaid">` を `.ex-figure-frame` の中に置く
- ノードは `id[ラベル]` の角形だけを使う。`id(ラベル)` の角丸は使わない
- ラベルに `<br/>` やタグを書かない。改行が要らない長さまで短くし、説明は `figcaption` に書く
- ノードを塗りで区別するときは `class A,B c1` のように `c1` から `c4` を付ける (flowchartとstateDiagramのみ)。`classDef`、`style`、`linkStyle`、`%%{init}` で色を書かない
- ノードが15個を超えるなら主題ごとに図を分ける

## コード

- `<pre><code class="language-xxx">` に書く。ハイライトしないなら `language-plaintext`
- `<` と `&` はHTMLエスケープする
- 既存の形への小さな変更は、理由を先に説明し、`pre.ex-diff`で1行ごとに`span`を付ける。大半が新規ならブロック全体を示す。

  ```html
  <pre class="ex-diff"><span class="ctx">src/</span>
  <span class="ctx">├── api/</span>
  <span class="del">└── config.ts</span>
  <span class="ins">└── config/</span>
  <span class="ins">    ├── load.ts</span>
  <span class="ins">    └── schema.ts</span></pre>
  ```

## 数式

- インライン数式は `$...$`、ディスプレイ数式は `$$...$$`
- ベクトルと行列は `\boldsymbol{...}`。スカラー、添字、集合名は装飾しない
- `window.MathJax` を再定義しない。`<pre>` と `<code>` の中は数式として処理されない
