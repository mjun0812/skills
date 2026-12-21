---
name: exhtml
description: >-
  概念・仕組み・調査内容を、用語集・目次・図・コードを備えたHTMLで解説するSkill。
  同梱のtemplateを埋めて作成し、既存のexhtml成果物は本文だけを更新する。
  ユーザーが「HTMLで解説して」「HTMLにまとめて」のように依頼したら使うこと。
  Markdownでのまとめや、図やスライド単体の作成には使わない。
allowed-tools: Read, Write, Edit, Glob, Grep, Bash(python3:*), Bash(date:*), Bash(open:*), Bash(ls:*), Bash(cat:*)
---

# exhtml

概念・仕組み・調査内容を、原文を読まなくても理解できる1枚のHTML (ビルド不要)にまとめる。見た目はtemplateで固定し、内容だけを書く。

## 文章規範の併用

文章の規範は`japanese-writing` skillに従う。インストールされていれば、Skill toolで`japanese-writing`を呼ぶ。
無ければ、`japanese-tech-writing`・`cognitive-rhythm-writing`・`stop-ai-slop-jp`のうちインストールされているものをSkill toolで呼ぶ。

## 手順

1. 対象と想定読者を確定する(読者が不明なら依頼したユーザー本人とする)。構成は「背景 → 本文 → 関連事項」を基本とする。
2. 保存先は`/tmp/YYYY-MM-DD-<英語slug>.html` (同名があれば上書き)。
   - 新規: `assets/template.html`をコピーしてプレースホルダーを埋める
   - 更新: 本文・用語集・`updated`だけ書き換える
3. 本文をもとに用語集を作成し、使わない任意ブロック(mathjax / shiki / mermaid)を削除する。
4. 検証scriptが`ok`を返すまで修正する(`<skill-dir>`はこのSKILL.mdがあるディレクトリ)。通していないファイルは成果物として報告しない:

   ```bash
   python3 "<skill-dir>/scripts/check_exhtml.py" <file.html>
   ```

5. macOSなら`open <file.html>`で開き、「何を書いたか / 保存先」だけを報告する(本文は再掲しない)。

## テンプレート

`assets/template.html`のプレースホルダー:

| プレースホルダー | 内容                                                                    |
| ---------------- | ----------------------------------------------------------------------- |
| `{{TITLE}}`      | h1と`<title>`                                                           |
| `{{CREATED}}`    | 作成日`YYYY-MM-DD` (`date +%Y-%m-%d`)                                   |
| `{{UPDATED}}`    | 更新日`YYYY-MM-DD` (新規時は作成日と同じ)                               |
| `{{MODEL}}`      | 書いたモデル名                                                          |
| `{{LEDE}}`       | h1直下のリード文(1〜2文)                                                |
| `{{SUMMARY}}`    | 冒頭要約の`<li>`を1〜3個(要約だけで主題を掴める内容)                    |
| `{{BODY}}`       | 本文。h2/h3に必ず英語`id`を付ける(目次はJSが自動生成するため手書き禁止) |
| `{{GLOSSARY}}`   | 用語集。`<dt id="term-<slug>">用語</dt><dd>定義</dd>`の並び             |

書き換え禁止:

- `exhtml:template-begin`〜`exhtml:template-end` (`<style>`)と`exhtml:runtime`ブロック
- ページ固有の`<style>` / `<script>`は追加しない(図の配置調整など最小限の`style`属性のみ可)

任意ブロックは開始コメントから終了コメントまで丸ごと削除する:

| ブロック         | 残す条件                                                            |
| ---------------- | ------------------------------------------------------------------- |
| `exhtml:mathjax` | 本文に `$...$` か `$$...$$` の数式がある                            |
| `exhtml:shiki`   | `language-plaintext` 以外の `<pre><code class="language-*">` がある |
| `exhtml:mermaid` | `<pre class="mermaid">` がある                                      |

UIコンポーネント(class名):

| class                                                        | 用途                                                            |
| ------------------------------------------------------------ | --------------------------------------------------------------- |
| `ex-card`, `ex-card-label`, `ex-grid-2`                      | 比較や前提・結果の並置(同じ形のカードを敷き詰める使い方は禁止)  |
| `ex-chip`                                                    | 並列の固有名や分類名の列挙(唯一角丸が許される要素)              |
| `ex-note`, `ex-note is-important`                            | 補足と、ページで最重要の注意                                    |
| `blockquote.ex-quote`, `ex-quote-source`                     | 引用。原文と訳文を同じ文字サイズで上下に並べ、出所を末尾に置く  |
| `ex-rowlabel`                                                | 表の行見出しセル(語中折り返し防止)                              |
| `ex-figure`, `ex-figure-frame`, `figcaption`                 | 図の外枠、表示面、図番号と説明                                  |
| `fig-node`, `fig-group`, `fig-edge`, `fig-label`, `fig-wrap` | 手描きSVGの箱、点線グループ、矢印付き線、ラベル、折り返しラベル |
| `c1`, `c2`, `c3`, `c4`                                       | 図のカテゴリ・状態を表す塗り色(両テーマ対応)                    |
| `pre.ex-diff`と`span.ins` / `span.del` / `span.ctx`          | コードや構造の差分                                              |
| `details` / `summary`                                        | 折りたたみ                                                      |

## 構成とデザイン規則

- **用語集**: 想定読者が知らない語だけを1〜2文で定義し、本文の初出順に20項目以内で並べる(超えるなら一度しか使わない語を本文説明にするかページを分ける)。初出箇所は`<a class="ex-term" href="#term-<slug>">用語</a>`でリンクし、未リンクの語は置かない。
- **色**: templateのtokenのみ使う。本文の有彩色は強調(`em`)のみで1ページ数箇所まで。リンクは下線。差分色とシンタックスハイライトは例外。図の塗り色は`c1`〜`c4`をカテゴリ・状態の区別だけに使い、意味を`figcaption`か凡例に示す(線と文字は色にしない)。
- **角丸と図記号**: 角丸は`.ex-chip`のみ(`border-radius`を書かない)。必要な図記号はインラインSVGで描く。
- **禁止**: 絵文字、記号文字(チェックや星)、矢印文字、グラデーション、影、外部画像、装飾目的の色。

## 図・コード・数式

### 図の選び方

| 内容                                                          | 手段                        |
| ------------------------------------------------------------- | --------------------------- |
| 構成要素と関係 (ノード10個程度まで)、層構造、before/after     | 手描きSVG                   |
| 既存の形に対する小さな変更 (file tree、call tree、擬似コード) | `pre.ex-diff` の差分        |
| 直線的な手順                                                  | 番号付きの説明 (図にしない) |
| 分岐のある処理                                                | Mermaid `flowchart TD`      |
| 複数の登場人物の往復                                          | Mermaid `sequenceDiagram`   |
| テーブル間の関係                                              | Mermaid `erDiagram`         |
| 状態遷移(行き来自体が主題のもの)                              | Mermaid `stateDiagram-v2`   |

図のラベルには本文で説明済みの語だけを使う。原典に重要な図がある場合は出所を明記してリンクで参照し、模倣図を作らない。

- **手描きSVG**: `.ex-figure` > `.ex-figure-frame` > `<svg viewBox="...">` + `figcaption`。線幅と色は`fig-*` classに任せ、`fill="#..."`や`style`で色を書かない(`<rect class="fig-node c1">`のように`c1`〜`c4`を使用)。箱幅は「半角8px・全角16px + 左右余白16pxずつ」、長いラベルは`<foreignObject><div class="fig-wrap">`。viewBoxは外側に16px余白を取り、ノードが多い場合は縦方向に並べて矢印の交差を避ける。
- **Mermaid**: `<pre class="mermaid">`を`.ex-figure-frame`内に置く。ノードは角形`id[ラベル]`のみ(角丸禁止)、ラベルに`<br/>`やタグを書かない(説明は`figcaption`に書く)。塗りは`class A,B c1`で`c1`〜`c4`を使う(flowchartとstateDiagramに限定。`classDef`・`style`・`linkStyle`・`%%{init}`禁止)。ノードが15個を超えるなら図を分ける。

### コードと差分

- `<pre><code class="language-xxx">` (ハイライト不要なら`language-plaintext`)を使う。
- 差分は`pre.ex-diff`に`span.ctx` / `span.del` / `span.ins`で書き、変更理由を散文で先に説明する。大半が新規ならブロック全体を示す。

```html
<pre class="ex-diff"><span class="ctx">src/</span>
<span class="ctx">├── api/</span>
<span class="del">└── config.ts</span>
<span class="ins">└── config/</span>
<span class="ins">    ├── load.ts</span>
<span class="ins">    └── schema.ts</span></pre>
```

### 数式

- インライン`$...$`、ディスプレイ`$$...$$`。ベクトル・行列に`\boldsymbol{...}`を使う(スカラー・添字・集合名は装飾しない)。
- `window.MathJax`を再定義しない(`<pre>`と`<code>`の中は数式として処理されない)。
