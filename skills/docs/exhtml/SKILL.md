---
name: exhtml
description: 概念や調査結果を、用語集や図の付いた1枚のHTMLで解説する。作った解説の更新にも使う。
allowed-tools: Skill(japanese-writing), Read, Write, Edit, Glob, Grep, Bash(python3:*), Bash(date:*), Bash(open:*), Bash(ls:*), Bash(cat:*)
---

# exhtml

1. `japanese-writing`がインストールされていれば、Skill toolで`japanese-writing`を呼ぶ。
2. 新規のときは`assets/template.html`を`/tmp/YYYY-MM-DD-<英語slug>.html`にコピーし (同名があれば上書き)、`{{...}}`を埋める。更新のときは元のファイルを直し、メタ行は`updated`だけを変える。
3. `python3 "<skill-dir>/scripts/check_exhtml.py" <file.html>`が`ok`を返すまで直す。更新のときは、以前からあった違反も、尋ねずに直す。
4. macOSなら`open`で開く。報告は、何を書いたかの1〜2文、保存先、ユーザーの判断が要る点だけにする。

## 書き方

- 「背景 → 本文 → 関連事項」の順に書く。
- 用語集には、想定読者が知らない語だけを置く。
- 構成要素と関係、層構造、変更の前後は手描きSVGで、分岐、状態遷移、複数の登場人物の往復、テーブルの間の関係はMermaidで描く。
- 図は、ラベルに使う語を本文で説明した後に置く。塗り色の意味は`figcaption`に書く。
- 原典にある図は描き直さず、出所を書いてリンクする。
- 引用は`blockquote.ex-quote`に、原文、訳文、出所の順に置く。
- コードには`language-<言語名>`を付ける。
- ファイル構成やコードの一部の変更は、理由を書いてから`pre.ex-diff`で示す。大半が新しいコードは、差分にせず全体を示す。
- 文中の数式は`$...$`、独立した数式は`$$...$$`で囲む。ベクトルと行列には`\boldsymbol`を使う。
