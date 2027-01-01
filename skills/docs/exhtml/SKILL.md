---
name: exhtml
description: 概念や調査結果を、用語集や図の付いた1枚のHTMLで解説する。作った解説の更新にも使う。
allowed-tools: Skill(japanese-writing), Read, Write, Edit, Glob, Grep, Bash(python3:*), Bash(date:*), Bash(open:*), Bash(ls:*), Bash(cat:*)
---

# exhtml

1. `japanese-writing`がインストールされていれば、Skill toolで`japanese-writing`を呼ぶ。
2. 新規のときは`assets/template.html`を`/tmp/YYYY-MM-DD-<英語slug>.html`にコピーし(同名があれば上書き)、`{{...}}`を埋める。`{{MODEL}}`には実行中のモデルの正式名を使う。更新のときは元のファイルで変更に関わる本文、リード、要約、用語集をそろえ、関係のない節は原文を保つ。メタ行は`updated`だけを変える。
3. `python3 "<skill-dir>/scripts/check_exhtml.py" <file.html>`が`ok`を返すまで直す。更新のときは、以前からあった違反も、尋ねずに直す。
4. macOSなら`open`で開く。報告は、何を書いたかの1〜2文、保存先、ユーザーの判断が要る点だけにする。

## 書き方

- 「背景 → 本文 → 関連事項」の順に書く。
- 本文を仕上げてから用語集を作る。想定読者にとっての既知語と本文で説明した語を除き、読み進めるのに定義が必要な語だけを載せる。
- 図の外はtemplateのクラスだけで組み、`style`属性は付けない。表の行見出しには`ex-rowlabel`を付ける。
- 構成や変更の前後は手描きSVGで描く。処理の流れは構成図と分ける。登場人物の往復はMermaidの`sequenceDiagram`、失敗時などの分岐は別の`flowchart TD`、状態遷移は`stateDiagram-v2`、テーブルの関係は`erDiagram`で描く。
- 図は、ラベルに使う語を本文で説明した後に置く。塗り色の意味は`figcaption`に書く。
- 原典にある図は描き直さず、出所を書いてリンクする。
- 引用は`blockquote.ex-quote`に、原文、訳文、出所の順に置く。
- 実装を解説するときは、動作の鍵になるコードを`<pre><code class="language-言語名">`で示す。
- ファイル構成やコードの一部の変更は、元の構成で困っていたことを説明してから`pre.ex-diff`で示す。大半を書き直したファイルは新しいコードを全文載せる。
- 数式があればtemplateのMathJaxを残し、文中の数式は`$...- 、独立した数式は`$$...$$`で囲む。ベクトルと行列には`\boldsymbol`を使う。
