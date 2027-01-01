---
name: exhtml
description: 概念や調査結果を、用語集や図の付いた1枚のHTMLで解説する。作った解説の更新にも使う。Markdownのまとめや図・スライド単体の作成には使わない。
allowed-tools: Skill(japanese-writing), Read, Write, Edit, Glob, Grep, Bash(python3:*), Bash(date:*), Bash(open:*), Bash(ls:*), Bash(cat:*)
---

# exhtml

## 手順

1. `japanese-writing`がインストールされていれば、Skill toolで`japanese-writing`を呼ぶ。
2. 新規のときは`assets/template.html`を`/tmp/YYYY-MM-DD-<英語slug>.html`にコピーし(同名があれば上書き)、`{{...}}`を埋める。更新のときは元のファイルで変更に関わる本文、リード、要約、用語集をそろえ、関係のない節は原文を保つ。メタ行は`updated`だけを変える。
3. 本文を仕上げてから用語集を作り、使わない任意ブロック(`mathjax` / `shiki` / `mermaid`)を削除する。
4. `python3 "<skill-dir>/scripts/check_exhtml.py" <file.html>`が`ok`を返すまで直す。更新のときは、以前からあった違反も尋ねずに直す。通していないファイルは成果物として報告しない。
5. macOSなら`open <file.html>`で開く。何を書いたかの1〜2文、保存先、ユーザーの判断が要る点だけを報告する。

## テンプレート契約

`assets/template.html`のプレースホルダー:

| プレースホルダー | 内容                                                                        |
| ---------------- | --------------------------------------------------------------------------- |
| `{{TITLE}}`      | h1と`<title>`                                                               |
| `{{CREATED}}`    | 作成日`YYYY-MM-DD` (`date +%Y-%m-%d`)                                       |
| `{{UPDATED}}`    | 更新日`YYYY-MM-DD` (新規時は作成日と同じ)                                   |
| `{{MODEL}}`      | 実行中のモデルの正式名                                                      |
| `{{LEDE}}`       | h1直下のリード文(1〜2文)                                                    |
| `{{SUMMARY}}`    | 冒頭要約の`<li>`を1〜3個(要約だけで主題を掴める内容)                        |
| `{{BODY}}`       | 本文。`h2`/`h3`に必ず英語`id`を付ける(目次はJSが自動生成するため自作は禁止) |
| `{{GLOSSARY}}`   | 用語集。`<dt id="term-<slug>">用語</dt><dd>定義</dd>`の並び                 |

書き換え禁止:

- `exhtml:template-begin`〜`exhtml:template-end` (`<style>`)と`exhtml:runtime`ブロック。
- ページ固有の`<style>` / `<script>`は追加しない。図の外はtemplateのクラスだけで組み、`style`属性は付けない。

任意ブロックは開始コメントから終了コメントまで丸ごと削除する:

| ブロック         | 残す条件                                                                              |
| ---------------- | ------------------------------------------------------------------------------------- |
| `exhtml:mathjax` | 本文に`$...$`か`$$...$$`の数式がある(`window.MathJax`を再定義しない)                  |
| `exhtml:shiki`   | `language-plaintext`以外の`<pre><code class="language-*">`がある(plaintextのみは削除) |
| `exhtml:mermaid` | `<pre class="mermaid">`がある                                                         |

利用可能なUIクラス:

| class                                                        | 用途                                                            |
| ------------------------------------------------------------ | --------------------------------------------------------------- |
| `ex-card`, `ex-card-label`, `ex-grid-2`                      | 比較や前提・結果の並置(同形カードを敷き詰める使い方は禁止)      |
| `ex-chip`                                                    | 並列の固有名や分類名の列挙(唯一角丸が許される要素)              |
| `ex-note`, `ex-note is-important`                            | 補足と、ページで最重要の注意                                    |
| `ex-rowlabel`                                                | 表の行見出しセル(語中折り返し防止)                              |
| `blockquote.ex-quote`, `ex-quote-source`                     | 引用。原文、訳文、出所の順に置く                                |
| `pre.ex-diff`, `span.ins` / `span.del` / `span.ctx`          | コードや構造の差分                                              |
| `ex-figure`, `ex-figure-frame`, `figcaption`                 | 図の外枠、表示面、図番号と説明                                  |
| `fig-node`, `fig-group`, `fig-edge`, `fig-label`, `fig-wrap` | 手描きSVGの箱、点線グループ、矢印付き線、ラベル、折り返しラベル |
| `c1`, `c2`, `c3`, `c4`                                       | 図のカテゴリー・状態を表す塗り色(両テーマ対応)                  |
| `details` / `summary`                                        | 折りたたみ                                                      |

## 構成とデザイン規則

- 「背景 → 本文 → 関連事項」の順に書く。
- 用語集には想定読者にとっての既知語と本文で説明した語を除き、読み進めるのに定義が必要な語だけを1〜2文で定義する。本文の初出順に20項目以内で並べ、初出箇所を`<a class="ex-term" href="#term-<slug>">用語</a>`でリンクする(未リンクの語は置かない)。
- 色はtemplateのtokenのみ使う。本文の有彩色は強調(`em`)のみで1ページ数箇所まで(乱用禁止)。図の塗り色は`c1`〜`c4`をカテゴリー・状態の区別だけに使い、意味を`figcaption`か凡例に示す(線と文字は色にしない)。
- グラデーション、影、絵文字、記号文字(チェックや星)、矢印文字、外部画像、装飾目的の色、`.ex-chip`以外の角丸(`border-radius`)は禁止する。

## 図・コード・数式

- 構成や変更の前後は手描きSVGで描く。処理の流れは構成図と分ける。登場人物の往復はMermaidの`sequenceDiagram`、分岐処理は`flowchart TD`、状態遷移は`stateDiagram-v2`、テーブルの関係は`erDiagram`で描く。直線的な手順は図にせず番号付きの説明にする。
- 図のラベルに使う語は本文で説明してから図を置く。原典にある図は描き直さず、出所を書いてリンクする。
- 手描きSVGは`.ex-figure` > `.ex-figure-frame` > `<svg viewBox="...">` + `figcaption`で構成する。生色指定(`fill="#..."`や`style`の色指定)は禁止し、`fig-*`と`c1`〜`c4`を使う。長いラベルは`<foreignObject><div class="fig-wrap">`に入れ、viewBoxは外側に16px余白を取って矢印の交差を避ける。
- Mermaidは`<pre class="mermaid">`を`.ex-figure-frame`内に置く。角形ノード`id[ラベル]`限定(角丸禁止)、ラベルに`<br/>`やHTMLタグ禁止。塗りは`class A,B c1`で`c1`〜`c4`を使う(`classDef`・`style`・`linkStyle`・`%%{init}`禁止)。ノードは15個上限とし、超えるなら図を分ける。
- 動作の鍵になるコードは`<pre><code class="language-言語名">`(ハイライト不要なら`language-plaintext`)で示す。一部の変更は、元の構成で困っていたことを説明してから`pre.ex-diff`で示す。大半を書き直したファイルは新しいコードを全文載せる。
- 文中の数式は`$...$`、独立した数式は`$$...$$`で囲む。ベクトルと行列には`\boldsymbol`を使う(スカラー・添字・集合名は装飾しない)。`window.MathJax`を再定義しない。
